"""Sound for «Высотка» (task 11): Freesound search with CC0 only, candidate previews, analysis.

    python tools/sfx/fsound.py search <component> [--n 6]
        searches the component's queries (SPEC below), keeps CC0 only, downloads the previews of
        the best N into <work>/<component>/, analyses them and draws a sheet <work>/<component>.png:
        waveform and spectrogram of each, with its id, name, duration and features.

The key: FREESOUND_API_KEY from the project's .env (gitignored), sent as a header, never printed.
Downloads are previews (originals need a one-time OAuth2 grant): CC0, so free to use; SOURCES.csv
says "preview". Untrusted downloads live in .sfx_work/ (gitignored, inside the project), apart from
the scripts; nothing is written outside the project folder.
"""
import argparse
import json
import math
import os
import sys
import urllib.parse
import urllib.request

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
# Inside the project only (gitignored): the author's rule, nothing is written outside it.
WORK = os.path.join(ROOT, ".sfx_work")
# -I ignores PYTHONIOENCODING; the Russian console code page breaks on names from Freesound.
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
API = "https://freesound.org/apiv2"
SR = 48000

# component -> (queries, duration range s, what it should be)
SPEC = {
    # hero
    "swing": (["swoosh heavy", "whoosh punch", "punch whoosh air"], (0.15, 3.0), "short heavy air swish"),
    "body_impact": (["punch body impact", "body punch hit", "punch impact flesh"], (0.1, 4.0), "dull low thud on a body"),
    "bone_crack": (["bone crack", "bone break crunch"], (0.1, 4.0), "crack, crunch"),
    "metal_dull": (["metal hit dull", "metal thud", "heavy metal impact dull"], (0.1, 4.0), "dull metallic overtone"),
    "pneumatic": (["pneumatic release", "air piston", "air hiss release short"], (0.1, 4.0), "piston exhale"),
    "cloth_whoosh": (["cloth whoosh", "clothes movement fast", "fabric swish"], (0.1, 3.0), "rustle of clothes"),
    "servo": (["servo motor short", "servo motor", "robotic servo"], (0.1, 4.0), "short servo whine"),
    # task 12, the dash as a vanish (rules §8г.14): an electric tear, a glitch, a click of reappearing
    "electric_zap": (["electric zap short", "electric spark zap", "electricity discharge short", "taser zap"], (0.05, 3.0), "short electric tear, no laser"),
    "glitch_digital": (["digital glitch short", "glitch stutter", "data glitch noise"], (0.05, 3.0), "digital stutter crackle"),
    "appear_click": (["electric snap click", "relay click", "spark snap short", "electric switch click"], (0.03, 2.0), "dry electric snap of reappearing"),
    "body_hit": (["body hit", "punch body hit", "body blow"], (0.1, 3.0), "dull hit on the hero"),
    "grunt": (["male grunt pain short", "male grunt pain", "grunt hit male"], (0.1, 3.0), "pressed exhale, no scream"),
    # drum
    "ratchet": (["ratchet click", "revolver cylinder click", "single ratchet click"], (0.05, 3.0), "quiet ratchet click"),
    "hammer_cock": (["revolver hammer cock", "gun cock hammer", "revolver cock"], (0.1, 3.0), "cocking the hammer"),
    "charge_hum": (["electric charge up short", "capacitor charge", "electric hum short"], (0.2, 4.0), "STAND-IN for a generated analog charge hum"),
    "cylinder_mech": (["revolver cylinder mechanism", "revolver cylinder", "gun mechanism metal"], (0.1, 4.0), "drum mechanism"),
    "low_boom": (["impact low boom", "shockwave", "low boom impact"], (0.3, 5.0), "low shock wave"),
    "dry_click": (["dry fire click", "gun empty click", "revolver dry fire"], (0.05, 2.0), "dry empty click, no echo"),
    "cylinder_spin": (["revolver cylinder spin", "ratchet spin", "revolver spin"], (0.2, 4.0), "heavy ratchet full turn"),
    "drone": (["dark drone loop", "ominous drone low", "detuned hum drone"], (2.0, 30.0), "STAND-IN for a generated low distorted drone loop"),
    "distorted_blast": (["distorted explosion glitch", "energy blast distorted", "glitch impact distorted"], (0.3, 5.0), "STAND-IN for a generated warped blast"),
    # enemies
    "spawn_hum": (["electric hum rising", "transformer hum", "electrical buzz", "power up hum", "electric buzz riser"], (0.5, 8.0), "STAND-IN for a generated rising hum under the floor"),
    "bone_crunch": (["bone crunch", "bone break", "crunch gore"], (0.1, 3.0), "crunch"),
    "body_fall": (["body fall floor", "body fall", "body drop"], (0.2, 4.0), "body falls on the floor"),
    "rivet_gun": (["rivet gun", "nail gun burst", "nail gun"], (0.2, 5.0), "pneumatic rivet gun burst"),
    "armor_dull": (["metal armor hit dull", "punch metal plate", "metal plate hit"], (0.1, 3.0), "dull powerless clang"),
    "metal_break": (["metal break crack", "metal snap break", "metal crack"], (0.1, 4.0), "metal cracking"),
    "metal_debris": (["metal debris scatter", "metal pieces drop", "metal debris fall"], (0.2, 5.0), "plates fly off ringing"),
    # Task 35.6 (rules 8ya-p.5): the shooter's fire bottle breaking - its glass, its fire.
    "glass_break": (["glass bottle break", "bottle smash", "glass shatter"], (0.2, 3.0), "a bottle smashing on concrete"),
    "fire_whoosh": (["fire whoosh", "flame whoosh", "fire burst", "fireball"], (0.3, 4.0), "fire catching with a whoosh"),
}

FIELDS = "id,name,tags,description,license,duration,username,avg_rating,num_ratings,num_downloads,previews,ac_analysis,samplerate,channels"


def key() -> str:
    path = os.path.join(ROOT, ".env")
    for line in open(path, encoding="utf-8"):
        if line.startswith("FREESOUND_API_KEY="):
            return line.split("=", 1)[1].strip().strip("\"'")
    sys.exit("FREESOUND_API_KEY is not in .env")


def get(url: str, params: dict | None = None):
    if params:
        url += "?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers={"Authorization": "Token " + key(), "User-Agent": "sfx-tool"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def search(query: str, dur: tuple[float, float], size: int = 15) -> list[dict]:
    flt = 'license:"Creative Commons 0" duration:[%g TO %g]' % dur
    data = get(API + "/search/text/", {"query": query, "filter": flt, "fields": FIELDS, "page_size": size, "sort": "score"})
    return data.get("results", [])


def score(r: dict) -> float:
    rating = r.get("avg_rating") or 0.0
    return rating * min(r.get("num_ratings") or 0, 20) / 20.0 + math.log10(1 + (r.get("num_downloads") or 0))


def download(url: str, path: str) -> None:
    req = urllib.request.Request(url, headers={"User-Agent": "sfx-tool"})
    with urllib.request.urlopen(req, timeout=120) as r, open(path, "wb") as f:
        f.write(r.read())


def load(path: str) -> np.ndarray:
    import soundfile as sf
    data, sr = sf.read(path, always_2d=True)
    mono = data.mean(axis=1)
    if sr != SR:
        from scipy.signal import resample_poly
        g = math.gcd(sr, SR)
        mono = resample_poly(mono, SR // g, sr // g)
    return mono.astype(np.float64)


def features(x: np.ndarray) -> dict:
    """Onset, peak, length of the loud part, and the share of energy below 200 Hz and above 4 kHz."""
    peak = float(np.max(np.abs(x))) or 1e-9
    win = int(0.005 * SR)
    env = np.sqrt(np.convolve(x * x, np.ones(win) / win, mode="same"))
    db = 20 * np.log10(env / peak + 1e-9)
    loud = np.where(db > -30)[0]
    onset = loud[0] / SR if len(loud) else 0.0
    active = (loud[-1] - loud[0]) / SR if len(loud) else 0.0
    spec = np.abs(np.fft.rfft(x[: min(len(x), SR * 4)])) ** 2
    freqs = np.fft.rfftfreq(min(len(x), SR * 4), 1 / SR)
    total = spec.sum() + 1e-12
    centroid = float((freqs * spec).sum() / total)
    # transients: envelope peaks that rise 12 dB above the floor within 20 ms
    hop = int(0.01 * SR)
    e = env[::hop]
    onsets = [i * hop / SR for i in range(2, len(e)) if e[i] > peak * 0.25 and e[i] > 4 * e[i - 2] and e[i] >= e[i - 1]]
    merged = []
    for t in onsets:
        if not merged or t - merged[-1] > 0.08:
            merged.append(t)
    return {
        "dur": len(x) / SR, "onset": round(onset, 3), "active": round(active, 2), "centroid": int(centroid),
        "low": round(float(spec[freqs < 200].sum() / total), 2), "high": round(float(spec[freqs > 4000].sum() / total), 2),
        "hits": len(merged), "hit_times": [round(t, 2) for t in merged[:12]],
    }


def sheet(component: str, rows: list[dict], xs: list[np.ndarray]) -> str:
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    n = len(rows)
    fig, axes = plt.subplots(n, 2, figsize=(14, 2.1 * n), gridspec_kw={"width_ratios": [1, 1.4]})
    if n == 1:
        axes = [axes]
    for (ax_w, ax_s), r, x in zip(axes, rows, xs):
        seg = x[: SR * 4]
        t = np.arange(len(seg)) / SR
        ax_w.plot(t, seg, lw=0.4, color="#246")
        ax_w.set_xlim(0, max(t[-1], 0.1))
        f = r["f"]
        ac = r.get("ac_analysis") or {}
        ax_w.set_title("%s  %s  %.2fs  r%.1f/%d  dl%d" % (r["id"], r["name"][:38], f["dur"], r.get("avg_rating") or 0, r.get("num_ratings") or 0, r.get("num_downloads") or 0), fontsize=8, loc="left")
        ax_w.text(0.01, 0.02, "cent %d Hz  low %.2f high %.2f  hits %d %s  depth %s hard %s boom %s single %s" % (
            f["centroid"], f["low"], f["high"], f["hits"], f["hit_times"][:6],
            _r(ac.get("ac_depth")), _r(ac.get("ac_hardness")), _r(ac.get("ac_boominess")), ac.get("ac_single_event")), transform=ax_w.transAxes, fontsize=7)
        ax_s.specgram(seg + 1e-9, NFFT=1024, Fs=SR, noverlap=768, cmap="magma", vmin=-120)
        ax_s.set_ylim(0, 12000)
        ax_s.tick_params(labelsize=6)
    fig.suptitle("%s — %s" % (component, SPEC[component][2]), fontsize=10)
    fig.tight_layout()
    out = os.path.join(WORK, component + ".png")
    fig.savefig(out, dpi=72)
    plt.close(fig)
    return out


def _r(v):
    return "-" if v is None else round(v)


def cmd_search(component: str, n: int) -> None:
    queries, dur, _ = SPEC[component]
    seen, found = set(), []
    for q in queries:
        for r in search(q, dur):
            if r["id"] in seen or "publicdomain/zero" not in r["license"]:
                continue
            seen.add(r["id"])
            r["query"] = q
            found.append(r)
    found.sort(key=score, reverse=True)
    pick = found[:n]
    folder = os.path.join(WORK, component)
    os.makedirs(folder, exist_ok=True)
    rows, xs = [], []
    for r in pick:
        path = os.path.join(folder, "%d.ogg" % r["id"])
        if not os.path.exists(path):
            download(r["previews"]["preview-hq-ogg"], path)
        x = load(path)
        r["f"] = features(x)
        rows.append(r)
        xs.append(x)
    if not rows:
        print("%s: no CC0 sound for %s" % (component, queries))
        return
    meta = [{k: r.get(k) for k in ("id", "name", "username", "license", "duration", "avg_rating", "num_ratings", "num_downloads", "tags", "query", "f", "ac_analysis")} | {"description": (r.get("description") or "")[:300]} for r in rows]
    json.dump(meta, open(os.path.join(WORK, component + ".json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("%s: %d CC0 found, %d taken -> %s" % (component, len(found), len(rows), sheet(component, rows, xs)))
    for m in meta:
        f = m["f"]
        print("  %-7s %-44s %5.2fs on%.2f act%.2f cent%5d low%.2f high%.2f hits%2d | %s | %s" % (
            m["id"], m["name"][:44], f["dur"], f["onset"], f["active"], f["centroid"], f["low"], f["high"], f["hits"],
            ",".join((m.get("tags") or [])[:6]), m["description"][:90].replace("\n", " ")))


# --- build: recipe -> assets/audio/<group>/<name>_<nn>.wav ------------------------------------

def source(component: str, sid: int) -> tuple[np.ndarray, dict]:
    meta = {m["id"]: m for m in json.load(open(os.path.join(WORK, component + ".json"), encoding="utf-8"))}
    return load(os.path.join(WORK, component, "%d.ogg" % sid)), meta[sid]


def event_start(x: np.ndarray, at) -> int:
    """`at`: seconds, or "onset" (first point within 30 dB of the peak), or "peak:<k>" (k-th loudest
    transient, from 0), backed off 4 ms so the attack is whole."""
    if isinstance(at, (int, float)):
        return int(at * SR)
    win = int(0.003 * SR)
    env = np.sqrt(np.convolve(x * x, np.ones(win) / win, mode="same"))
    peak = env.max() or 1e-9
    if at == "onset":
        idx = int(np.argmax(env > peak * 0.03))
    else:
        k = int(at.split(":")[1])
        hop = int(0.01 * SR)
        e = env[::hop]
        cands = [i for i in range(2, len(e) - 1) if e[i] >= e[i - 1] and e[i] >= e[i + 1] and e[i] > 2.5 * e[i - 2]]
        cands.sort(key=lambda i: e[i], reverse=True)
        picked = []
        for i in cands:
            if all(abs(i - j) > 8 for j in picked):
                picked.append(i)
        i = sorted(picked[: k + 1])[-1] if len(picked) > k else (picked[0] if picked else 0)
        i = picked[k] if len(picked) > k else (picked[0] if picked else 0)
        j = i * hop
        lo = max(0, j - int(0.03 * SR))
        idx = lo + int(np.argmax(env[lo:j + hop] > env[j] * 0.1))
    return max(0, idx - int(0.004 * SR))


def layer(spec: dict) -> np.ndarray:
    x, _ = source(spec["c"], spec["id"])
    s = event_start(x, spec.get("at", "onset"))
    n = int(spec.get("len", 1.0) * SR)
    seg = x[s:s + n].copy()
    pitch = spec.get("pitch", 1.0)
    if pitch != 1.0:
        from scipy.signal import resample
        seg = resample(seg, max(1, int(len(seg) / pitch)))
    fi = int(spec.get("fade_in", 0.0) * SR)
    if fi:
        seg[:fi] *= np.linspace(0, 1, fi) ** spec.get("fade_in_curve", 1.0)
    fo = int(spec.get("fade_out", 0.05) * SR)
    if fo and fo < len(seg):
        seg[-fo:] *= np.linspace(1, 0, fo)
    if spec.get("lowpass"):
        from scipy.signal import butter, sosfilt
        seg = sosfilt(butter(4, spec["lowpass"], "low", fs=SR, output="sos"), seg)
    seg *= spec.get("gain", 1.0) / (np.max(np.abs(seg)) or 1.0)
    pad = int(spec.get("offset", 0.0) * SR)
    return np.concatenate([np.zeros(pad), seg])


def build_one(out: dict) -> tuple[np.ndarray, list[dict]]:
    parts, used = [], []
    for spec in out["layers"]:
        reps = spec.get("repeat", 1)
        for r in range(reps):
            s = dict(spec)
            s["offset"] = spec.get("offset", 0.0) + r * spec.get("every", 0.0)
            if "pitch_walk" in spec:
                s["pitch"] = spec.get("pitch", 1.0) * (1 + spec["pitch_walk"][r % len(spec["pitch_walk"])])
            parts.append(layer(s))
        used.append({"c": spec["c"], "id": spec["id"]})
    mix = np.zeros(max(len(p) for p in parts))
    for p in parts:
        mix[: len(p)] += p
    total = int(out.get("len", len(mix) / SR) * SR)
    mix = mix[:total] if len(mix) >= total else np.concatenate([mix, np.zeros(total - len(mix))])
    fo = int(out.get("fade_out", 0.05) * SR)
    if fo:
        mix[-fo:] *= np.linspace(1, 0, fo)
    # trim the silence before the attack: the sound starts in its first frame
    lead = int(np.argmax(np.abs(mix) > np.max(np.abs(mix)) * 0.01))
    if not out.get("loop"):
        mix = mix[max(0, lead - int(0.002 * SR)):]
    mix *= 10 ** (-1 / 20) / (np.max(np.abs(mix)) or 1.0)
    return mix, used


def cmd_build(recipe_path: str, only: list[str]) -> None:
    import soundfile as sf
    recipe = json.load(open(recipe_path, encoding="utf-8"))
    rows = []
    built = []
    for name, out in recipe.items():
        if name.startswith("_") or (only and name not in only):
            continue
        group = out["group"]
        for k, variant in enumerate(out["variants"], 1):
            mix, used = build_one(variant)
            rel = "assets/audio/%s/%s_%02d.wav" % (group, name, k)
            # the game's copy (game/audio/sfx, under LFS, game-developer2's 22edce6): res:// sees only
            # game/, and test_sound compares the copies with assets/ by sha256
            for dest in (rel, "game/audio/sfx/%s/%s_%02d.wav" % (group, name, k)):
                path = os.path.join(ROOT, dest)
                os.makedirs(os.path.dirname(path), exist_ok=True)
                sf.write(path, mix.astype(np.float32), SR, subtype="PCM_16")
            built.append((rel, mix))
            srcs = []
            for u in used:
                _, m = source(u["c"], u["id"])
                srcs.append((m["id"], m["username"], m["name"]))
            rows.append({
                "file": rel, "sound": out["what"], "priority": out.get("priority", 1),
                "source": " + ".join("https://freesound.org/s/%d/" % s[0] for s in srcs),
                "author": " + ".join(s[1] for s in srcs), "license": "CC0 1.0",
                "note": ("stand-in for a generated sound; " if out.get("stand_in") else "") + "Freesound preview (hq ogg), layered: " + " + ".join("%s «%s»" % (s[0], s[2]) for s in srcs),
            })
            print("%-44s %.2fs  %s" % (rel, len(mix) / SR, " + ".join(str(s[0]) for s in srcs)))
    write_sources(rows)
    sheet_built(built)


def write_sources(rows: list[dict]) -> None:
    import csv
    path = os.path.join(ROOT, "assets", "audio", "SOURCES.csv")
    old = []
    if os.path.exists(path):
        old = [r for r in csv.DictReader(open(path, encoding="utf-8", newline=""))]
    keep = {r["file"]: r for r in old}
    for r in rows:
        keep[r["file"]] = r
    fields = ["file", "sound", "priority", "source", "author", "license", "note"]
    with open(path, "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=fields, lineterminator="\n")
        w.writeheader()
        for k in sorted(keep):
            w.writerow({f_: keep[k].get(f_, "") for f_ in fields})


def sheet_built(built: list) -> None:
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    n = len(built)
    cols = 3
    rws = math.ceil(n / cols)
    fig, axes = plt.subplots(rws, cols, figsize=(15, 1.5 * rws))
    axes = np.array(axes).reshape(-1)
    for ax, (rel, x) in zip(axes, built):
        ax.specgram(x[: SR * 3] + 1e-9, NFFT=512, Fs=SR, noverlap=384, cmap="magma", vmin=-120)
        ax.set_ylim(0, 10000)
        ax.set_title("%s  %.2fs" % (rel.split("audio/")[1], len(x) / SR), fontsize=7, loc="left")
        ax.tick_params(labelsize=5)
    for ax in axes[n:]:
        ax.axis("off")
    fig.tight_layout()
    fig.savefig(os.path.join(WORK, "built.png"), dpi=70)
    plt.close(fig)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("search")
    s.add_argument("component", nargs="+")
    s.add_argument("--n", type=int, default=6)
    b = sub.add_parser("build")
    b.add_argument("recipe")
    b.add_argument("only", nargs="*")
    a = p.parse_args()
    os.makedirs(WORK, exist_ok=True)
    if a.cmd == "search":
        for c in a.component:
            cmd_search(c, a.n)
    elif a.cmd == "build":
        cmd_build(a.recipe, a.only)
