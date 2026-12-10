"""Balance model of «Высотка» (tasks 44.4-44.6): the run's cards, the shelter's shop and the
scrap economy in one table, to turn the difficulty curve with one script.

Run:  .venv/Scripts/python.exe -I tools/balance_model.py [roles|shop|milestones|walls|all] [--current]
      --current: the shop as docs/catalog.md has it now; else the critic's 44.6 proposal.

What it is: a plain model, not a simulation. A card's or a purchase's worth is its gain in a
style's damage a second times its gain in effective health («сила» = DPS x EHP), against the
hero with nothing, in a fight built from the author's logs (task 44, .logs/lead/t44). Every
number is a named constant with its source; the assumptions (how often a style dashes, how
long it stands, ...) are in STYLES. Card numbers are «в игре» (upgrade/power 1.5).
"""
import sys

# --- the game (code) -----------------------------------------------------------------
SERIES_DMG = (10.0, 10.0, 15.0)      # fists.gd fists/damage x2, fists/finisher_damage
SERIES_SEC = (0.28, 0.28, 0.45)      # fists/interval x2, fists/finisher_recovery
DRUM_CD = 6.0                        # drum_presets.gd: the loop's drum/cooldown
DRUM_SCALE = 0.75                    # drum/cooldown_scale (33.8): the loop's recharge x this
CHARGE_PER_HIT = 0.4                 # drum/charge_per_hit
STRIKE_DMG = 12.0                    # strike/damage 20 x strike/uncharged_scale 0.6
HP0 = 120.0                          # player/max_hp
# --- the author's fights (logs t44 and earlier, see .logs/critic/t44) -----------------
SHOT_DMG = 25.0                      # a wave's damage on one target (175 on 7, 50 on 2)
SHOT_TARGETS = 3.0
FIST_TARGETS = 1.5                   # his punch damage / hitting swings, his bonuses out
ROOM_SEC = 35.0
ROOMS_DMG = [8, 31, 0, 25, 0, 61, 8, 71, 68, 23, 12, 0, 31, 18, 0, 0, 0, 0, 0, 15, 0, 28, 0, 63,
             0, 27, 15, 0, 68, 0, 0, 0, 0, 19, 0, 0, 0]          # his fighting rooms, 4 runs

# --- how each style fights (assumptions) ---------------------------------------------
STYLES = {
    "T": dict(name="Тяжеловес", h=1.0, dash=1 / 3.5, strike=1 / 3.0, hits=2.5, stand=0.5, far=0.0),
    "L": dict(name="Ловкач", h=1.0, dash=1 / 2.5, strike=1 / 6.0, hits=1.5, stand=0.1, far=0.0),
    "S": dict(name="Стрелок", h=0.7, dash=1 / 3.5, strike=1 / 6.0, hits=1.5, stand=0.2, far=0.5),
}


def fresh(style):
    """The hero of `style` with nothing: every key a card or a purchase may touch."""
    return dict(style=style, fist_dmg=0.0, crit=0.0, crit_x=2.0, tempo=1.0, finisher=SERIES_SEC[2],
                third_x=1.0, third_targets=1.0, fist_targets=FIST_TARGETS, after_dash=0.0,
                boost=0.0, strike_k=1.0, strike_dmg=0.0, strike_aoe=0.0, drum_add=0.0, drum_k=1.0,
                charge=CHARGE_PER_HIT, drum_dmg=0.0, drum_targets=SHOT_TARGETS, drum_bank=0.0,
                extra=0.0, cuts=[], stand_cut=0.0, far_cut=0.0, dash_cut=0.0, armor=0.0,
                dodge=0.0, hp=0.0, heal=0.0, crit_add=0.0)


def apply(state, effects, times=1):
    for _ in range(times):
        for key, op, value in effects:
            if op == "+":
                state[key] += value
            elif op == "*":
                state[key] *= value
            elif op == "=":
                state[key] = value
            elif op == "cut":
                state["cuts"].append(value)
    return state


def drum_interval(s):
    st = STYLES[s["style"]]
    h = st["h"] * s["tempo"] * sum(SERIES_SEC) / (SERIES_SEC[0] + SERIES_SEC[1] + s["finisher"])
    base = max(DRUM_CD + s["drum_add"], 0.5) * DRUM_SCALE * s["drum_k"]
    return base / (1.0 + s["charge"] * h), h


def dps(s):
    st = STYLES[s["style"]]
    t, h = drum_interval(s)
    swing = sum(SERIES_DMG) / 3.0 * (1 + s["fist_dmg"]) * s["fist_targets"]
    crit = min(s["crit"], 1.0)
    crit_gain = 1 + crit * (s["crit_x"] - 1)
    third = SERIES_DMG[2] / sum(SERIES_DMG)
    fist = h * swing * crit_gain * (1 + third * (s["third_x"] * s["third_targets"] - 1))
    fist *= 1 + st["stand"] * s["stand_dmg"] if "stand_dmg" in s else 1
    fist += s["after_dash"] * st["dash"] * swing
    fist += s["boost"] * st["hits"] / ROOM_SEC * swing          # «Ответка»: boosted blows a room
    fist += s["crit_add"] * swing * (s["crit_x"] - 1)            # «Выпад»: crits a second
    strike_rate = st["strike"] * s["strike_k"]
    strike = strike_rate * STRIKE_DMG * (1 + s["strike_dmg"]) * FIST_TARGETS
    strike += (strike_rate * STRIKE_DMG + 20.0 / t) * s["strike_aoe"]   # «Молот»: strikes and charged ones hit round
    drum = SHOT_DMG * s["drum_targets"] * (1 + s["drum_dmg"]) * (1 + s["drum_bank"]) / t
    return fist + strike + drum + s["extra"]


BOSS_DMG = {"trio": 137.0, "brigade": 192.0}   # his damage taken in the Trio's fight and the Brigade's (t44 run 2)


def absorbed(armor, profile="rooms"):
    """The share of the damage a full armour bar takes: refilled every room (§8м.2), so in
    the rooms it takes a whole small room's damage, in a boss fight once."""
    if profile in BOSS_DMG:
        return min(armor, BOSS_DMG[profile]) / BOSS_DMG[profile]
    return sum(min(d, armor) for d in ROOMS_DMG) / max(sum(ROOMS_DMG), 1)


def ehp(s, profile="rooms"):
    st = STYLES[s["style"]]
    taken = 1.0
    for c in s["cuts"]:
        taken *= 1 - c
    taken *= 1 - s["stand_cut"] * st["stand"]
    taken *= 1 - s["far_cut"] * st["far"]
    taken *= 1 - s["dash_cut"]
    taken *= 1 - min(s["dodge"], 0.9)
    taken *= 1 - absorbed(s["armor"], profile)
    pool = (HP0 + s["hp"] + s["heal"]) / HP0
    return pool / max(taken, 1e-6)


def power(s, profile="rooms"):
    base = fresh(s["style"])
    return dps(s) / dps(base) * ehp(s, profile) / ehp(base, profile)


# --- the cards (matrix v3 with the critic's correction on the 4.5 s drum) -----------------
# id: (style, role, times, effects). Role 0 = step, "X" = crossing, "N" = neutral.
DASH = {k: STYLES[k]["dash"] for k in STYLES}
CARDS = {
    "karepin": ("T", 1, 2, [("fist_dmg", "+", 0.23)]),
    "keen_eye": ("L", 1, 2, [("crit", "+", 0.225)]),
    "caliber": ("S", 1, 2, [("drum_dmg", "+", 0.15)]),
    "windup": ("T", 2, 2, [("finisher", "*", 0.45)]),
    "reflex": ("L", 2, 2, [("tempo", "*", 1.3)]),
    "tsiatim": ("S", 2, 2, [("drum_k", "*", 0.80)]),
    "second_swing": ("T", 3, 1, [("strike_k", "*", 1.3)]),
    "synapse": ("L", 3, 2, [("dodge", "+", 0.09)]),
    "clip": ("S", 3, 1, [("drum_bank", "+", 0.10)]),
    "hammer": ("T", 4, 1, [("strike_aoe", "+", 0.25 * 3)]),
    "tupolin": ("L", 4, 1, [("after_dash", "+", 0.6 * 2.0)]),
    "long_range": ("S", 4, 1, [("drum_targets", "*", 1.15 ** 2)]),
    "payback": ("T", 5, 1, [("boost", "+", 4.0)]),
    "opening": ("L", 5, 1, [("crit_add", "+", min(DASH["L"], 0.5) * 0.67)]),
    "bolt": ("S", 5, 1, [("drum_k", "*", 0.95 ** 3)]),
    "hydraulics": ("T", 6, 1, [("dodge", "+", 0.08)]),
    "chronotrail": ("L", 6, 1, [("extra", "+", 10.0 * 0.45)]),
    "recoil": ("S", 6, 1, [("dodge", "+", 0.08)]),
    "damper": ("T", 7, 2, [("", "cut", 0.23)]),          # x0.77 a take
    "dodge": ("L", 7, 1, [("", "cut", 0.60 * 1.0 * DASH["L"])]),   # -60 % for 1 s after a dash, on average (f4e02139)
    "cover": ("S", 7, 1, [("", "cut", 0.40 * STYLES["S"]["far"])]),   # -40 % while far, on average
    "tumbler": ("T", 8, 1, [("stand_cut", "+", 0.20), ("stand_dmg", "=", 0.15)]),
    "hard_landing": ("L", 8, 1, [("after_dash", "+", 0.5 * 2.0)]),
    "recuperator": ("S", 8, 1, [("charge", "+", 0.45)]),
    "heavy_hand": ("T", 0, 1, [("third_x", "=", 2.0)]),
    "second_wind": ("L", 0, 1, [("crit_x", "=", 3.0)]),
    "belt": ("S", 0, 1, [("drum_k", "*", 0.8)]),
    "serum": ("N", "N", 2, [("hp", "+", 38.0)]),
    "nanorem": ("N", "N", 2, [("heal", "+", 30.0)]),
    "thrust": ("N", "N", 2, [("dodge", "+", 0.03)]),
}
STEP_AT = 3   # the step comes with the third card of a style

# --- the shop -------------------------------------------------------------------------
# id: (style, role, tier, [(price, effects), ...]). SHOP_CURRENT is docs/catalog.md now; SHOP is the
# critic's 44.6 proposal: the styles' lines mirrored by role at equal worth a scrap, «Броня» 15/5/5/5,
# «Отдых» dearer. Unlocks (a module into the pool) are mirrored by price, outside the power.
def _steps(prices, effects):
    return [(p, e) for p, e in zip(prices, effects)]


NEUTRAL = {
    "health": ("N", "здоровье", 1, _steps([40, 55, 110, 220, 440], [[("hp", "+", 10)]] * 5)),
    "guard": ("N", "защита", 1, _steps([80, 120, 260], [[("", "cut", 0.08)], [("", "cut", 0.04)], [("", "cut", 0.04)]])),
    "drive": ("N", "привод", 1, _steps([50, 75, 160], [[("dodge", "+", 0.02)], [("dodge", "+", 0.01)], [("dodge", "+", 0.01)]])),
    "feed": ("N", "подпитка", 2, _steps([150, 230], [[("heal", "+", 25)]] * 2)),
    "dash_charge": ("N", "запас", 2, _steps([610], [[("dodge", "+", 0.09)]])),
}
SHOP_CURRENT = dict(NEUTRAL, **{
    "rest": ("N", "отдых", 1, _steps([60, 90, 200], [[("heal", "+", 20)]] * 3)),
    "armor": ("N", "броня", 1, _steps([100, 140, 270, 540], [[("armor", "+", 15)], [("armor", "+", 10)], [("armor", "+", 10)], [("armor", "+", 10)]])),
    "fists": ("T", "урон", 1, _steps([60, 95, 220], [[("fist_dmg", "+", 0.10)], [("fist_dmg", "+", 0.05)], [("fist_dmg", "+", 0.05)]])),
    "pneumo": ("T", "темп", 1, _steps([110, 160], [[("strike_k", "*", 1.12), ("strike_dmg", "+", 0.15)]] * 2)),
    "series": ("T", "охват", 2, _steps([240], [[("third_targets", "*", 180 / 110)]])),
    "servo": ("L", "темп", 1, _steps([90, 130, 300], [[("tempo", "*", 1.06)]] * 3)),
    "long_dash": ("L", "охват", 1, _steps([120, 190], [[("dodge", "+", 0.03)]] * 2)),
    "cock": ("S", "темп", 1, _steps([70, 110, 250], [[("drum_add", "+", -0.6)], [("drum_add", "+", -0.3)], [("drum_add", "+", -0.3)]])),
})
SHOP = dict(NEUTRAL, **{
    "rest": ("N", "отдых", 1, _steps([60, 130, 280], [[("heal", "+", 20)]] * 3)),
    "armor": ("N", "броня", 1, _steps([100, 140, 270, 540], [[("armor", "+", 15)], [("armor", "+", 5)], [("armor", "+", 5)], [("armor", "+", 5)]])),
    "fists": ("T", "урон", 1, _steps([50, 80, 180], [[("fist_dmg", "+", 0.10)], [("fist_dmg", "+", 0.05)], [("fist_dmg", "+", 0.05)]])),
    "aim": ("L", "урон", 1, _steps([55, 85, 195], [[("crit", "+", 0.10)], [("crit", "+", 0.05)], [("crit", "+", 0.05)]])),
    "calibration": ("S", "урон", 1, _steps([75, 125, 285], [[("drum_dmg", "+", 0.10)], [("drum_dmg", "+", 0.05)], [("drum_dmg", "+", 0.05)]])),
    "pneumo": ("T", "темп", 1, _steps([115, 170], [[("strike_k", "*", 1.12), ("strike_dmg", "+", 0.15)]] * 2)),
    "servo": ("L", "темп", 1, _steps([65, 95, 215], [[("tempo", "*", 1.06)]] * 3)),
    "cock": ("S", "темп", 1, _steps([85, 135, 300], [[("drum_add", "+", -0.6)], [("drum_add", "+", -0.3)], [("drum_add", "+", -0.3)]])),
    "series": ("T", "охват", 2, _steps([270], [[("third_targets", "*", 180 / 110)]])),
    "long_dash": ("L", "охват", 1, _steps([65, 105], [[("dodge", "+", 0.03)]] * 2)),
    "sight": ("S", "охват", 2, _steps([320], [[("drum_targets", "*", 1.10 ** 2)]])),
})
UNLOCKS = {"kerosene": ("T", 150, 1), "decoy": ("L", 150, 1), "discharger": ("S", 410, 2)}

# --- the economy (44.4: the author's scrap a run by where it ended) -----------------------
INCOME = {"t1_death": 60, "trio_loss": 161, "t2_death": 290, "brigade_loss": 403}  # §8б.17 boss phases (58177954): +36 a lost Trio (his phases 2-3), +75 a won one, +38 a lost Brigade
PATH = ["t1_death", "t1_death", "trio_loss", "trio_loss", "t2_death", "t2_death", "t2_death",
        "brigade_loss", "brigade_loss", "brigade_loss", "brigade_loss", "brigade_loss", "brigade_loss"]
MILESTONES = [(3, "дойти до Трёхликой", 4, "rooms"), (5, "победить Трёхликую", 6, "trio"),
              (8, "дойти до Бригады", 8, "rooms"), (13, "победить Бригаду", 10, "brigade")]  # run, wall, choices, profile
TRIO_WON_BY = 5                                   # tier-2 shop lines open after the Trio's first fall
SKILL = 1.4                                       # an average player needs this x the author's power


TARGETS = {"дойти до Трёхликой": (2, 3), "победить Трёхликую": (4, 6), "дойти до Бригады": (7, 9),
           "победить Бригаду": (10, 14)}             # 44.4, the lead's milestones for an average player


def scrap_before(run):
    return sum(INCOME[o] for o in (PATH + ["brigade_loss"] * 40)[:run - 1])


def value(style, effects, base_effects=()):
    s = apply(fresh(style), [e for e in base_effects])
    before = power(s)
    after = power(apply(s, effects))
    return after / before - 1


def buy_meta(style, scrap, tier_open):
    """Greedy by worth a scrap for `style`: the steps it would buy with `scrap`."""
    owned = {k: 0 for k in SHOP}
    effects = []
    while True:
        best = None
        for k, (st, role, tier, steps) in SHOP.items():
            if tier > tier_open or owned[k] >= len(steps):
                continue
            price, eff = steps[owned[k]]
            if price > scrap:
                continue
            w = value(style, eff, effects) / price
            if best is None or w > best[0]:
                best = (w, k, price, eff)
        if best is None:
            return owned, effects
        _, k, price, eff = best
        owned[k] += 1
        scrap -= price
        effects += eff


# The order a player of the style takes its cards: its signature first (assumption, by the matrix).
PRIORITY = {
    "T": ["karepin", "damper", "windup", "hammer", "karepin", "damper", "tumbler", "windup", "payback", "second_swing", "hydraulics"],
    "L": ["keen_eye", "reflex", "opening", "dodge", "keen_eye", "tupolin", "reflex", "dodge", "hard_landing", "synapse", "chronotrail", "synapse"],
    "S": ["tsiatim", "caliber", "recuperator", "cover", "tsiatim", "long_range", "caliber", "bolt", "cover", "clip", "recoil"],
}


def style_cards(style, picks):
    """The style's cards in PRIORITY order, the step at the third, a neutral «Сыворотка» from
    the fifth pick, one in three."""
    taken = {}
    queue = []
    for k in PRIORITY[style]:
        if taken.get(k, 0) < CARDS[k][2]:          # no more than its «Раз»
            taken[k] = taken.get(k, 0) + 1
            queue.append(k)
    out, n_style = [], 0
    for i in range(picks):
        if i >= 4 and i % 3 == 1:
            out.append("serum")
            continue
        out.append(queue.pop(0))
        n_style += 1
        if n_style == STEP_AT:
            out.append({"T": "heavy_hand", "L": "second_wind", "S": "belt"}[style])
    return out


def card_effects(cards):
    eff = []
    for k in cards:
        eff += CARDS[k][3]
    return eff


def roles_table():
    print("Роли карт: вклад одной карты в силу стиля, % (DPS x EHP)")
    roles = {}
    for k, (st, role, times, eff) in CARDS.items():
        if st in STYLES and role != 0:
            roles.setdefault(role, []).append((st, k, 100 * value(st, eff)))
    for role in sorted(roles):
        vals = [v for _, _, v in roles[role]]
        mean = sum(vals) / len(vals)
        cells = "  ".join(f"{st} {k} {v:5.1f}{'!' if abs(v - mean) > 5 else ''}" for st, k, v in roles[role])
        print(f"  {role}: среднее {mean:5.1f} | {cells}")


def shop_table():
    print("Магазин: прибавка силы своего стиля за 100 лома, всей строкой (% / 100 лома)")
    rows = {}
    for k, (st, role, tier, steps) in SHOP.items():
        styles = [st] if st in STYLES else list(STYLES)
        price = sum(p for p, _ in steps)
        eff = [e for _, effs in steps for e in effs]
        for s in styles:
            rows.setdefault((role, st), []).append((s, k, 100 * value(s, eff) / price * 100, price))
    for (role, st), items in sorted(rows.items(), key=lambda x: (x[0][1] != "N", x[0][0])):
        cells = "  ".join(f"{s}:{v:5.1f}" for s, k, v, p in items)
        print(f"  {st} {role:9} {items[0][1]:12} {items[0][3]:5} лома | {cells}")


def style_power(style, run, picks, profile):
    owned, meta = buy_meta(style, scrap_before(run), 2 if run > TRIO_WON_BY else 1)
    return power(apply(fresh(style), meta + card_effects(style_cards(style, picks))), profile)


def milestones_table():
    print("Вехи: сила стиля (мета по выгоде, карты ведущего стиля) против стены среднего игрока")
    walls = author_walls(quiet=True)
    for run, wall, picks, profile in MILESTONES:
        powers = [style_power(s, run, picks, profile) for s in STYLES]
        mean = sum(powers) / len(powers)
        spread = max(abs(p / mean - 1) for p in powers) * 100
        need = walls[wall] * SKILL
        first = [next((r for r in range(1, 30) if style_power(s, r, picks, profile) >= need), 99) for s in STYLES]
        lo, hi = TARGETS[wall]
        cells = " ".join(f"{s} {p:5.2f}" for s, p in zip(STYLES, powers))
        print(f"  забег {run:2} · {wall:18} · лом {scrap_before(run):4} · {cells} · разброс ±{spread:4.1f} % · стена {need:4.2f}"
              f" · первый забег {'/'.join(map(str, first))} (цель {lo}-{hi})")


def author_walls(quiet=False):
    """The author's power at his walls (t44), by the cards and meta of his log."""
    # run 1: died on tier 1, room 10 - «Без тормозов», «Жёсткая посадка», «Нанорем» late; no meta.
    run1 = apply(fresh("L"), [("fist_dmg", "+", 0.53), ("drum_dmg", "+", 0.53), ("after_dash", "+", 1.0)])
    # run 2 at the Trio (won): «Демпфер», «Без тормозов», «Туполин» (old), «Нанорем», «Карепин», «Циатим» (old x0.7), meta health x2.
    trio = apply(fresh("T"), [("", "cut", 0.23), ("fist_dmg", "+", 0.53 + 0.23), ("drum_dmg", "+", 0.53),
                              ("drum_k", "*", 0.7), ("heal", "+", 30), ("hp", "+", 20)])
    # run 2 at the Brigade (lost): + «Нанорем» again, «Сыворотка».
    brigade = apply(dict(trio, cuts=list(trio["cuts"])), [("heal", "+", 30), ("hp", "+", 38)])
    # He died in tier 1's room 10 at run1 (x1.25 to have passed it), won the Trio at trio, passed
    # tier 2's rooms with it (x1.1 margin) and lost the Brigade at brigade (x1.15 to have won).
    walls = {"дойти до Трёхликой": power(run1) * 1.25, "победить Трёхликую": power(trio, "trio"),
             "дойти до Бригады": power(trio) * 1.1, "победить Бригаду": power(brigade, "brigade") * 1.15}
    if not quiet:
        print("Стены по логам автора (его сила в модели; средний игрок — ×%.1f):" % SKILL)
        for k, v in walls.items():
            print(f"  {k:20} автор {v:4.2f} · средний {v * SKILL:4.2f}")
    return walls


if __name__ == "__main__":
    if "--current" in sys.argv:
        SHOP.clear()
        SHOP.update(SHOP_CURRENT)
        sys.argv.remove("--current")
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("roles", "all"):
        roles_table()
    if what in ("shop", "all"):
        shop_table()
    if what in ("walls", "all"):
        author_walls()
    if what in ("milestones", "all"):
        milestones_table()
