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
    "spawn_hum": (["electric hum rising", "transformer hum buildup", "electrical buzz rising"], (0.5, 6.0), "STAND-IN for a generated rising hum under the floor"),
    "bone_crunch": (["bone crunch", "bone break", "crunch gore"], (0.1, 3.0), "crunch"),
    "body_fall": (["body fall floor", "body fall", "body drop"], (0.2, 4.0), "body falls on the floor"),
    "rivet_gun": (["rivet gun", "nail gun burst", "nail gun"], (0.2, 5.0), "pneumatic rivet gun burst"),
    "armor_dull": (["metal armor hit dull", "punch metal plate", "metal plate hit"], (0.1, 3.0), "dull powerless clang"),
    "metal_break": (["metal break crack", "metal snap break", "metal crack"], (0.1, 4.0), "metal cracking"),
    "metal_debris": (["metal debris scatter", "metal pieces drop", "metal debris fall"], (0.2, 5.0), "plates fly off ringing"),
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
    meta = [{k: r.get(k) for k in ("id", "name", "username", "license", "duration", "avg_rating", "num_ratings", "num_downloads", "tags", "query", "f", "ac_analysis")} | {"description": (r.get("description") or "")[:300]} for r in rows]
    json.dump(meta, open(os.path.join(WORK, component + ".json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("%s: %d CC0 found, %d taken -> %s" % (component, len(found), len(rows), sheet(component, rows, xs)))
    for m in meta:
        f = m["f"]
        print("  %-7s %-44s %5.2fs on%.2f act%.2f cent%5d low%.2f high%.2f hits%2d | %s | %s" % (
            m["id"], m["name"][:44], f["dur"], f["onset"], f["active"], f["centroid"], f["low"], f["high"], f["hits"],
            ",".join((m.get("tags") or [])[:6]), m["description"][:90].replace("\n", " ")))


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("search")
    s.add_argument("component", nargs="+")
    s.add_argument("--n", type=int, default=6)
    a = p.parse_args()
    os.makedirs(WORK, exist_ok=True)
    if a.cmd == "search":
        for c in a.component:
            cmd_search(c, a.n)
