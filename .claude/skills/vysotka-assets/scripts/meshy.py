#!/usr/bin/env python3
"""
Клиент Meshy API для «Высотки». Только стандартная библиотека Python.

Ключ берётся из переменной окружения MESHY_API_KEY. Ключ никогда не печатается
и не пишется в файлы.

Каждая команда создаёт задачу, ждёт её завершения, скачивает результат в --out
и записывает журнал задачи (без ключа) в <out>/_meshy_log.jsonl.
Файлы Meshy хранит ограниченное время, поэтому результат скачивается сразу.

Команды:
  balance                                  остаток кредитов
  t2i   --prompt P --model M [--aspect 3:4] [--pose a-pose] --out DIR
  i2i   --prompt P --model M --ref FILE [--ref FILE ...] [--aspect 1:1] --out DIR
  i23d  --image FILE --polycount N [--pose a-pose] [--no-texture] --out DIR
  rig   --model-task ID --height 1.8 --out DIR
  anim  --rig-task ID --actions 1,2,3 --out DIR
  motion --prompt P --duration 3 [--mode prime] --out DIR     (Text to Motion)
  anim-motion --rig-task ID --motion-task ID --out DIR
  library [--find слово]                   каталог готовых анимаций
  get   --kind image-to-3d --id ID          сырой объект задачи

Добавьте --dry-run, чтобы только напечатать тело запроса и ничего не тратить.
"""
import argparse, base64, json, mimetypes, os, sys, time, urllib.request, urllib.error
from pathlib import Path

API = 'https://api.meshy.ai/openapi/v1'
POLL_SECONDS = 8
TIMEOUT_MINUTES = 30


def key():
    k = os.environ.get('MESHY_API_KEY', '').strip()
    if not k:
        sys.exit('Нет MESHY_API_KEY в окружении. Попросите пользователя задать его в своей оболочке; не просите ключ в чате.')
    return k


def call(method, path, body=None):
    req = urllib.request.Request(API + path, method=method,
                                 data=json.dumps(body).encode() if body is not None else None,
                                 headers={'Authorization': 'Bearer ' + key(), 'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return json.loads(r.read() or b'{}')
    except urllib.error.HTTPError as e:
        msg = e.read().decode('utf-8', 'replace')[:2000]
        hint = {400: 'неверный запрос (проверьте параметры)', 401: 'неверный ключ', 402: 'не хватает кредитов или тариф не позволяет',
                404: 'задача не найдена', 409: 'задача ещё выполняется', 429: 'превышен лимит запросов, подождите'}.get(e.code, '')
        sys.exit(f'Meshy API {e.code} {hint}: {msg}')


def data_uri(path):
    p = Path(path)
    if not p.exists():
        sys.exit(f'Нет файла {p}')
    if p.stat().st_size > 20 * 1024 * 1024:
        sys.exit(f'{p} больше 20 МБ — Meshy не примет')
    mime = mimetypes.guess_type(p.name)[0] or 'image/png'
    return f'data:{mime};base64,' + base64.b64encode(p.read_bytes()).decode()


def log(out, kind, body, task):
    out.mkdir(parents=True, exist_ok=True)
    safe = {k: (v[:60] + '…' if isinstance(v, str) and v.startswith('data:') else v) for k, v in body.items()}
    safe_refs = [r[:60] + '…' if isinstance(r, str) and r.startswith('data:') else r for r in body.get('reference_image_urls', [])]
    if safe_refs:
        safe['reference_image_urls'] = safe_refs
    with open(out / '_meshy_log.jsonl', 'a', encoding='utf-8') as f:
        f.write(json.dumps({'time': time.strftime('%Y-%m-%d %H:%M:%S'), 'kind': kind, 'request': safe,
                            'task_id': task.get('id'), 'status': task.get('status'),
                            'credits': task.get('consumed_credits'), 'error': task.get('task_error')}, ensure_ascii=False) + '\n')


def run(kind, body, out, dry):
    if dry:
        cut = lambda v: v[:60] + '…' if isinstance(v, str) and v.startswith('data:') else v
        shown = {k: ([cut(x) for x in v] if isinstance(v, list) else cut(v)) for k, v in body.items()}
        print(json.dumps({'POST': f'{API}/{kind}', 'body': shown}, ensure_ascii=False, indent=2))
        sys.exit(0)
    tid = call('POST', f'/{kind}', body)['result']
    print(f'Задача {kind} создана: {tid}', flush=True)
    t0 = time.time()
    while True:
        task = call('GET', f'/{kind}/{tid}')
        st = task.get('status')
        if st in ('SUCCEEDED', 'FAILED', 'CANCELED'):
            break
        if time.time() - t0 > TIMEOUT_MINUTES * 60:
            sys.exit(f'Задача {tid} не закончилась за {TIMEOUT_MINUTES} мин; проверьте позже командой get')
        print(f'  {st} {task.get("progress", 0)}%', flush=True)
        time.sleep(POLL_SECONDS)
    log(out, kind, body, task)
    (out / f'{kind}_{tid}.json').write_text(json.dumps(task, ensure_ascii=False, indent=2), encoding='utf-8')
    if st != 'SUCCEEDED':
        sys.exit(f'Задача {tid}: {st}. Ошибка: {task.get("task_error")}. Кредиты за FAILED возвращаются.')
    print(f'Готово: {tid}, списано кредитов: {task.get("consumed_credits")}')
    return task


def download(url, dest):
    dest.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(url, timeout=300) as r, open(dest, 'wb') as f:
        f.write(r.read())
    print(f'  скачано: {dest}')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('cmd')
    ap.add_argument('--prompt'); ap.add_argument('--model'); ap.add_argument('--aspect')
    ap.add_argument('--pose', choices=['a-pose', 't-pose'])
    ap.add_argument('--ref', action='append', default=[])
    ap.add_argument('--image'); ap.add_argument('--polycount', type=int)
    ap.add_argument('--no-texture', action='store_true')
    ap.add_argument('--model-task'); ap.add_argument('--rig-task'); ap.add_argument('--motion-task')
    ap.add_argument('--height', type=float, default=1.8)
    ap.add_argument('--skeleton', default='mixamo', help='шаблон скелета; по умолчанию mixamo')
    ap.add_argument('--fingers', action='store_true', help='кости пальцев (не нужны для кулаков)')
    ap.add_argument('--actions'); ap.add_argument('--duration', type=float); ap.add_argument('--mode', default='prime')
    ap.add_argument('--kind'); ap.add_argument('--id'); ap.add_argument('--find')
    ap.add_argument('--name', default='result', help='имя файлов результата')
    ap.add_argument('--out', default='.')
    ap.add_argument('--dry-run', action='store_true')
    a = ap.parse_args(); out = Path(a.out)

    if a.cmd == 'balance':
        print(json.dumps(call('GET', '/balance'), ensure_ascii=False)); return

    if a.cmd == 'library':
        lib = call('GET', '/animations/library')
        items = lib if isinstance(lib, list) else lib.get('result', lib.get('data', lib))
        if a.find and isinstance(items, list):
            items = [x for x in items if a.find.lower() in json.dumps(x, ensure_ascii=False).lower()]
        print(json.dumps(items, ensure_ascii=False, indent=1)[:20000]); return

    if a.cmd == 'get':
        print(json.dumps(call('GET', f'/{a.kind}/{a.id}'), ensure_ascii=False, indent=2)); return

    if a.cmd in ('t2i', 'i2i'):
        if not (a.prompt and a.model):
            sys.exit('Нужны --prompt и --model')
        body = {'ai_model': a.model, 'prompt': a.prompt}
        if a.aspect: body['aspect_ratio'] = a.aspect
        if a.cmd == 't2i':
            if a.pose: body['pose_mode'] = a.pose
            kind = 'text-to-image'
        else:
            if not 1 <= len(a.ref) <= 5:
                sys.exit('Для i2i нужно от 1 до 5 --ref')
            body['reference_image_urls'] = [data_uri(r) for r in a.ref]
            kind = 'image-to-image'
        task = run(kind, body, out, a.dry_run)
        for i, u in enumerate(task.get('image_urls') or []):
            download(u, out / f'{a.name}_{i + 1}.png')
        return

    if a.cmd == 'i23d':
        if not (a.image and a.polycount):
            sys.exit('Нужны --image и --polycount')
        body = {'image_url': data_uri(a.image), 'model_type': 'smart-topology', 'ai_model': 'meshy-t2.5',
                'target_polycount': a.polycount, 'should_texture': not a.no_texture,
                'target_formats': ['glb'], 'multi_view_thumbnails': True}
        if a.pose: body['pose_mode'] = a.pose
        task = run('image-to-3d', body, out, a.dry_run)
        glb = (task.get('model_urls') or {}).get('glb')
        if glb: download(glb, out / f'{a.name}.glb')
        for side, u in (task.get('thumbnail_urls') or {}).items():
            download(u, out / f'{a.name}_thumb_{side}.png')
        print(f'ID задачи модели (нужен для rig): {task["id"]}')
        return

    if a.cmd == 'rig':
        if not a.model_task:
            sys.exit('Нужен --model-task (ID задачи image-to-3d)')
        body = {'input_task_id': a.model_task, 'animation_type': 'biped', 'height_meters': a.height,
                'skeleton_template': a.skeleton, 'include_fingers': a.fingers}
        task = run('rigging', body, out, a.dry_run)
        res = task.get('result') or {}
        if res.get('rigged_character_glb_url'): download(res['rigged_character_glb_url'], out / f'{a.name}_rigged.glb')
        # The rig comes with free walking and running clips: a GLB with one animation is
        # what fix_meshy_rig.py needs, so no paid `anim` is required for it.
        basic = res.get('basic_animations') or {}
        if basic.get('walking_glb_url'): download(basic['walking_glb_url'], out / f'{a.name}_walk.glb')
        print(f'ID задачи скелета (нужен для anim): {task["id"]}')
        return

    if a.cmd in ('anim', 'anim-motion'):
        if not a.rig_task:
            sys.exit('Нужен --rig-task')
        body = {'rig_task_id': a.rig_task}
        if a.cmd == 'anim':
            ids = [int(x) for x in (a.actions or '').split(',') if x.strip()]
            if not 1 <= len(ids) <= 10:
                sys.exit('--actions: от 1 до 10 номеров через запятую')
            body['action_ids'] = ids
        else:
            if not a.motion_task:
                sys.exit('Нужен --motion-task')
            body['motion_task_id'] = a.motion_task
        task = run('animations', body, out, a.dry_run)
        res = task.get('result') or {}
        if res.get('animation_glb_url'): download(res['animation_glb_url'], out / f'{a.name}_anim.glb')
        return

    if a.cmd == 'motion':
        if not (a.prompt and a.duration):
            sys.exit('Нужны --prompt и --duration (2–10 с)')
        body = {'prompt': a.prompt[:400], 'mode': a.mode, 'duration': a.duration}
        task = run('text-to-motion', body, out, a.dry_run)
        print(f'ID задачи движения (нужен для anim-motion): {task["id"]}')
        return

    sys.exit(f'Неизвестная команда {a.cmd}. Запустите с --help.')


if __name__ == '__main__':
    main()
