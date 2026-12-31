"""Balance model of «Высотка» (tasks 44.4-44.6, 50): the run's cards, the shelter's shop and the
scrap economy in one table, to turn the difficulty curve with one script.

Run:  .venv/Scripts/python.exe -X utf8 -I tools/balance_model.py
          [roles|shop|milestones|walls|q|psychosis|overclock|rarity|trophies|all] [--current] [--before50]
      --current: the shop as docs/catalog.md had it before 44.6; else the critic's 44.6 proposal.
      --before50: the milestones as before task 50 (the cursed chamber, no rarity, three styles' scrap).
      The game's numbers (the knobs' defaults, the cards' numbers at their levels) come from the engine's snapshot
      (tools/knob_snapshot.gd -> .logs/balance/knob_snapshot.json, made anew when a game script is newer).

What it is: a plain model, not a simulation. A card's or a purchase's worth is its gain in a
style's damage a second times its gain in effective health («сила» = DPS x EHP), against the
hero with nothing, in a fight built from the author's logs (task 44, .logs/lead/t44). Every
number is a named constant with its source; the assumptions (how often a style dashes, how
long it stands, ...) are in STYLES. Card numbers are «в игре» (upgrade/power 1.5).

Task 50 (design §8яу; the critic's .logs/critic/t50, t50b): the fourth style «Псих» (his cards read
psychosis over the floor, PO), overclocked implants (damage x1.5, area x1.25, +10 psychosis a shot),
no cursed chamber, Q (a spin that fires a random loaded chamber), the floor's cap 50, «in a
breakdown the drum is silent», rarity of upgrades (x1 / x1.5 / x2, soft ladders for roles 2 and 7).
Psychosis through a tier is a small simulation (psychosis_run); the rest stays the plain model.

Task 51 (design §8яс.11а; the critic's .logs/critic/t51): «Торсион» (torsion) in place of «Довесок» (second_swing) -
the strong strike gains damage while it is not used. At the author's pace (a strong strike every 12.5 s in
the rooms) it is worth about 6 % of his damage, «Довесок» was 0.4 %; the model's pace is torsion()'s.

Task 55 (design §8яф; the critic's .logs/critic/t55): the bosses' trophies - trophies_table(): what each of the six
gives at the author's pace and the model's, as a chamber's (now) and as a slot's with the hero's multipliers inherited
(the proposal), the ceiling in a full build, the price of a chamber. Not in the milestones: the walls are his without them.

Task 56 (design §8яф.12-17; the critic's .logs/critic/t56): the other five trophies by the rule the author gave «Код вахты»
(one small thing a trigger, the trigger an action a style's branch pays for, no timer and no cap) - rules "t56" of trophy(),
trophies56_table(): task 55's against task 56's for one who put nothing into the branch, one who did, the ceiling; the pairs
of two bosses' trophies and the loop «Код вахты» - «Встречный план». The author's one change to it (14 Dec: «Термоконтур» -
«свой шанс крита … главное не переборщить, может +5%»): THERMO_CRIT - the trophy adds to the fists' crit chance while it sits
in its slot, so its power is its puddles at that chance and the crits it added.

The second pass (the author, 14 Dec: «добавить по 4 трофею каждому боссу чтобы закрыть локальные дыры», «психоз это же и есть
любитель хрома»; «лужи каждые 2 секунды это очень жестко и возможно нужно резать их время»; design §8яф.18-21): a fourth trophy
a boss for the Любитель хрома - «Рассинхрон», «Горячий цех» (FOURTH; rules "t56" of trophy56); puddles_table() - what a puddle's
time, radius and «one portion for all in it» do (puddle_eff; rules "t56p" - the critic's advice). The author's answer to it
(14 Dec: «у нас есть точное количество урона лужи / дели урон лужи в секунду на всех врагов в луже и все»): the game's puddle
is one portion divided among those in it, its 3 s and 1.5 m kept, every crit its own puddle - "t56" has thermo_split True;
"t56p" is left as the critic's variant with 2 s.
"""
import glob
import json
import math
import os
import random
import subprocess
import sys

# --- the game (the engine's snapshot of the knobs, never a copy of its numbers) -------------
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, ".logs", "balance", "knob_snapshot.json")
GODOT = os.path.join(ROOT, ".tools", "godot", "Godot_v4.7.2-stable_win64_console.exe")


def _snapshot():
    """The knobs' defaults and the cards' numbers as the engine has them (tools/knob_snapshot.gd); made anew when
    missing or older than a game script. Its user:// under .logs/balance, never the player's."""
    newest = max(os.path.getmtime(p) for p in glob.glob(os.path.join(ROOT, "game", "**", "*.gd"), recursive=True))
    if not os.path.exists(SNAPSHOT) or os.path.getmtime(SNAPSHOT) < newest:
        os.makedirs(os.path.dirname(SNAPSHOT), exist_ok=True)
        env = dict(os.environ, APPDATA=os.path.join(ROOT, ".logs", "balance", "appdata"))
        subprocess.run([GODOT, "--headless", "--audio-driver", "Dummy", "--path", os.path.join(ROOT, "game"),
                        "--script", os.path.join(ROOT, "tools", "knob_snapshot.gd"), "--", SNAPSHOT],
                       env=env, check=True, stdout=subprocess.DEVNULL)
    with open(SNAPSHOT, encoding="utf-8") as f:
        return json.load(f)


GAME = _snapshot()


def game_knob(key):
    """A knob's default in the game."""
    return GAME["knobs"][key]


def game_card(card_id, key, level=1):
    """Card `card_id`'s own knob `key` in the game at `level` (the default upgrade/power on it)."""
    return GAME["cards"][card_id]["knobs"][key][level - 1]


SERIES_DMG = (game_knob("fists/damage"), game_knob("fists/damage"), game_knob("fists/finisher_damage"))
SERIES_SEC = (game_knob("fists/interval"), game_knob("fists/interval"), game_knob("fists/finisher_recovery"))
DRUM_CD = game_knob("drum/cooldown")      # the loop's recharge
DRUM_SCALE = game_knob("drum/cooldown_scale")
CHARGE_PER_HIT = game_knob("drum/charge_per_hit")
STRIKE_DMG = 12.0                    # the model's own: the old strike/damage 20 x strike/uncharged_scale 0.6 (gone from the game)
HP0 = game_knob("player/max_hp")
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
    "P": dict(name="Псих", h=1.0, dash=1 / 3.0, strike=1 / 4.0, hits=2.0, stand=0.3, far=0.0),   # task 50
}

# --- task 50 (design §8яу; .logs/critic/t50/50_balance.md) -------------------------------
PO = 30.0              # psychosis over the floor the Psych's cards read (t50 psy_sim: 25-33 tier 1, 15-26 tier 2)
RUNG_X = 1.3           # «Белая горячка» (psy/rung): the Psych's cards read it x1.3
BREAK_EVERY = 60.0     # the Psych's breakdown every 60 s of fight (35-120 s by pace)
SCREEN = 5.0           # enemies on screen at a breakdown («Срыв по заказу»)
OC_DMG, OC_AREA = 1.5, 1.25           # overclock/damage, overclock/area
OC_SHOT = 10.0         # psychosis/overclock_shot
FLOOR_MAX = 50.0       # psychosis/floor_max (the author: 50 for a test)
BREAK_SEC = 5.0        # psychosis/breakdown_sec; with psychosis/break_silent 1 the drum is silent that long
SCRAP_PSY = (1.0, 1.25, 1.5)          # the room's scrap at 0-39 / 40-69 / 70+ (scrap/psychosis_40, _70; were 1.5, 2)
E40, E70 = 0.13, 0.35  # extra enemies (phantoms) at 40-69 and 70+ (his rooms, t50 runs_phantoms)
PSY_BANDS = {1: (0.61, 0.29, 0.11), 2: (0.25, 0.43, 0.32)}   # the Psych's fight at 0-39 / 40-69 / 70+ by tier:
                                      # psychosis_table, the author's pace x1.5, 2 of 3 overclocked, no ampoule
NO_CURSED = {"rooms": 0.15, "trio": 0.12, "brigade": 0.12}   # the cursed shot's share of his power (t50 runs_cursed)
SCRAP_PSY_SHARE = {1: 0.15, 2: 0.20}  # the psychosis multiplier's share of his room scrap: gone for a clean style
TRIO_HP = 2700.0 / 3000.0             # boss/hp 3000 -> 2700
AUTHOR_SHOT = (18.9, 28.4)            # his shot every N s in rooms / at bosses (t50 runs_pace)
# --- task 51 (design §8яс.11а; .logs/critic/t51/model_variants.py) --------------------------
TORSION_CAP, TORSION_SEC = game_card("torsion", "upgrade/torsion"), game_card("torsion", "upgrade/torsion_sec")
BLOW_DMG = 20.0                       # the model's own: the old charged strike's blow (strike/damage, gone; see torsion())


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


def torsion(style="T"):
    """«Торсион» (task 51) at the model's pace: the style's strong strike comes every `gap` s (an uncharged
    one at STYLES' rate and a charged one a shot), the gaps random - the mean share of the cap a blow carries.
    The charged strike's own blow is not in dps(), so its gain goes in as `extra` (against a base with that
    blow in the card is 9.8 %, not 11.7 %). Slower than a strike every TORSION_SEC the blow is full."""
    t, _ = drum_interval(fresh(style))
    gap = 1.0 / (STYLES[style]["strike"] + 1.0 / t)
    share = TORSION_CAP * gap / TORSION_SEC * (1.0 - math.exp(-TORSION_SEC / gap))
    return [("strike_dmg", "+", share), ("extra", "+", BLOW_DMG / t * FIST_TARGETS * share)]


# --- the cards (matrix v3 with the critic's correction on the 4.5 s drum) -----------------
# id: (style, role, times, effects). Role 0 = step, "X" = crossing, "N" = neutral.
DASH = {k: STYLES[k]["dash"] for k in STYLES}
CARDS = {
    "karepin": ("T", 1, 2, [("fist_dmg", "+", game_card("karepin", "upgrade/karepin"))]),
    "keen_eye": ("L", 1, 2, [("crit", "+", game_card("keen_eye", "upgrade/keen_eye"))]),
    "caliber": ("S", 1, 2, [("drum_dmg", "+", game_card("caliber", "upgrade/caliber"))]),
    "windup": ("T", 2, 2, [("finisher", "*", game_card("windup", "upgrade/windup_recovery"))]),
    "reflex": ("L", 2, 2, [("tempo", "*", game_card("reflex", "upgrade/reflex"))]),
    "tsiatim": ("S", 2, 2, [("drum_k", "*", game_card("tsiatim", "upgrade/tsiatim"))]),
    "torsion": ("T", 3, 1, torsion()),             # task 51: was second_swing «Довесок», strike_k x1.3 (3.8 %)
    "synapse": ("L", 3, 2, [("dodge", "+", 0.09)]),
    "clip": ("S", 3, 1, [("drum_bank", "+", 0.10)]),
    "hammer": ("T", 4, 1, [("strike_aoe", "+", game_card("hammer", "upgrade/hammer") * 3)]),
    "tupolin": ("L", 4, 1, [("after_dash", "+", 0.6 * 2.0)]),
    "long_range": ("S", 4, 1, [("drum_targets", "*", (1 + game_card("long_range", "upgrade/long_range")) ** 2)]),
    "payback": ("T", 5, 1, [("boost", "+", game_card("payback", "upgrade/payback_blows"))]),
    "opening": ("L", 5, 1, [("crit_add", "+", min(DASH["L"], 0.5) * 0.67)]),
    "bolt": ("S", 5, 1, [("drum_k", "*", game_card("bolt", "upgrade/bolt") ** game_knob("bolt/stacks"))]),
    "hydraulics": ("T", 6, 1, [("dodge", "+", 0.08)]),
    "chronotrail": ("L", 6, 1, [("extra", "+", game_knob("chronotrail/dps") * 0.45)]),
    "recoil": ("S", 6, 1, [("dodge", "+", 0.08)]),
    "damper": ("T", 7, 2, [("", "cut", 1 - game_card("damper", "upgrade/damper"))]),          # x0.775 a take
    "dodge": ("L", 7, 1, [("", "cut", 0.60 * 1.0 * DASH["L"])]),   # -60 % for 1 s after a dash, on average (f4e02139)
    "cover": ("S", 7, 1, [("", "cut", (1 - game_card("cover", "upgrade/cover")) * STYLES["S"]["far"])]),   # -40 % while far, on average
    "tumbler": ("T", 8, 1, [("stand_cut", "+", 1 - game_card("tumbler", "upgrade/tumbler_taken")), ("stand_dmg", "=", 0.15)]),
    "hard_landing": ("L", 8, 1, [("after_dash", "+", game_knob("hard_landing/share") * 2.0)]),
    "recuperator": ("S", 8, 1, [("charge", "+", game_card("recuperator", "upgrade/recuperator"))]),
    "heavy_hand": ("T", 0, 1, [("third_x", "=", game_knob("upgrade/heavy_hand"))]),
    "second_wind": ("L", 0, 1, [("crit_x", "=", game_knob("upgrade/second_wind"))]),
    # task 50: belt/reload 0.8 -> 0.9; passives never drawn - +18 % shots a charge against Q and RMB on a
    # drum of the author's mix (t50 q_drum: AAP +20 %, AAAPP +22 % over the hybrid), counted as drum_bank
    "belt": ("S", 0, 1, [("drum_k", "*", game_knob("belt/reload")), ("drum_bank", "+", 0.18)]),
    "serum": ("N", "N", 2, [("hp", "+", game_card("serum", "upgrade/serum_hp"))]),
    "nanorem": ("N", "N", 2, [("heal", "+", game_knob("upgrade/nanorem_room_cap"))]),
    "thrust": ("N", "N", 2, [("dodge", "+", 0.03)]),
}
STEP_AT = 3   # the step comes with the third card of a style


def psych_cards(po=PO, brk=BREAK_EVERY):
    """Task 50, §8яу.18: the Psych's 8 upgrades and his rung at psychosis over the floor `po`, a
    breakdown every `brk` s of fight (t50 50_balance.md, finding 16)."""
    share40 = 0.6         # his fight at 40+ (psy_sim, his style rides high)
    return {
        "nobrakes2": ("P", 1, 2, [("fist_dmg", "+", 0.03 / 4 * po)]),                 # «Без тормозов»: +3 % a 4 over
        "n7": ("P", 2, 2, [("tempo", "*", 1 + 0.01 * po)]),                           # «Препарат Н-7»: +1 % a 1 over
        "overload": ("P", 3, 2, [("drum_targets", "*", 1 + (OC_DMG * OC_AREA - 1) / 3)]),   # «Перегрузка»: 1 of 3 overclocked
        "sweep": ("P", 4, 1, [("fist_targets", "*", 1 + 0.016 * po)]),               # «Размах»: reach and arc
        "comedown": ("P", 5, 1, [("fist_dmg", "+", 1.0 * 6 / (brk + 5)), ("", "cut", 0.5 * 6 / (brk + 5))]),   # «Отходняк»
        "haze": ("P", 6, 1, [("dodge", "+", 0.13 * share40)]),                         # «Морок»
        "numb": ("P", 7, 1, [("", "cut", min(0.03 / 4 * po, 0.6))]),                  # «Не чувствует боли»
        "on_demand": ("P", 8, 1, [("extra", "+", 100 * SCREEN / max(brk + 5, 30.0 + 5))]),   # «Срыв по заказу», once in 30 s
        "white_heat": ("P", 0, 1, []),                                                 # «Белая горячка»: RUNG_X on the cards above
    }


CARDS.update(psych_cards())
RUNGS = {"T": "heavy_hand", "L": "second_wind", "S": "belt", "P": "white_heat"}

# --- rarity (task 50, §8яу.25-27) -----------------------------------------------------------
NO_RARITY = {"synapse", "clip", "heavy_hand", "second_wind", "belt", "white_heat", "overload",
             "opening", "tsiatim", "bolt", "recuperator"}       # whole numbers, «always a crit», the rungs, the Стрелок's drum pace
SOFT = {7: {1.0: 1.0, 1.5: 1.15, 2.0: 1.25}, 2: {1.0: 1.0, 1.5: 1.25, 2.0: 1.5}}   # defence (the -66 % rule), pace
RARITY_W = {1: {1.0: 0.80, 1.5: 0.17, 2.0: 0.03}, 2: {1.0: 0.60, 1.5: 0.30, 2.0: 0.10}}   # upgrade/rarity weights by tier


def rarity_k(card, level):
    """level 1 / 1.5 / 2 (common, rare, special) -> what the card's gain is multiplied by."""
    if card in NO_RARITY or card not in CARDS:
        return 1.0
    role = CARDS[card][1]
    return SOFT[role][level] if role in SOFT else level


def expected_k(card, tier):
    return sum(w * rarity_k(card, lv) for lv, w in RARITY_W[tier].items())


def scaled(effects, k):
    out = []
    for key, op, v in effects:
        if op == "+":
            out.append((key, op, v * k))
        elif op == "*":
            out.append((key, op, 1 + (v - 1) * k))
        elif op == "cut":
            out.append((key, op, min(v * k, 0.9)))
        else:
            out.append((key, op, v))
    return out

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
    # task 50, §8яу.21: the Psych's lines read psychosis over the floor; at PO 30 equal to the others' by role
    "neuro": ("P", "урон", 1, _steps([50, 80, 180], [[("fist_dmg", "+", PO / 3 / 100)], [("fist_dmg", "+", PO / 6 / 100)],
                                                      [("fist_dmg", "+", PO / 6 / 100)]])),
    "stimulant": ("P", "темп", 1, _steps([65, 95, 215], [[("tempo", "*", 1 + PO / 5 / 100)]] * 3)),
    "frenzy": ("P", "охват", 2, _steps([165], [[("third_targets", "*", 1 + 0.6 * (180 / 110 - 1))]])),
})
UNLOCKS = {"kerosene": ("T", 150, 1), "decoy": ("L", 150, 1), "discharger": ("S", 410, 2), "white_noise": ("P", 150, 1)}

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
            if tier > tier_open or owned[k] >= len(steps) or (st == "P" and style != "P"):   # psychosis over the floor: only his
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
    "T": ["karepin", "damper", "windup", "hammer", "karepin", "damper", "tumbler", "windup", "payback", "torsion", "hydraulics"],
    "L": ["keen_eye", "reflex", "opening", "dodge", "keen_eye", "tupolin", "reflex", "dodge", "hard_landing", "synapse", "chronotrail", "synapse"],
    "S": ["tsiatim", "caliber", "recuperator", "cover", "tsiatim", "long_range", "caliber", "bolt", "cover", "clip", "recoil"],
    "P": ["nobrakes2", "overload", "numb", "n7", "nobrakes2", "on_demand", "n7", "overload", "sweep", "comedown", "haze"],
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
            out.append(RUNGS[style])
    return out


def card_effects(cards, rarity=False):
    """The cards' effects; with «Белая горячка» the Psych's cards read psychosis over the floor x RUNG_X;
    rarity: each card x its expected rarity by the tier of its pick (picks 1-6 on tier 1)."""
    psych = psych_cards(PO * RUNG_X) if "white_heat" in cards else {}
    eff = []
    for i, k in enumerate(cards):
        e = psych[k][3] if k in psych else CARDS[k][3]
        eff += scaled(e, expected_k(k, 1 if i < 6 else 2)) if rarity else e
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
        if st == "N":
            styles = [x for x in STYLES if x != "P"] + ["P"]
        price = sum(p for p, _ in steps)
        eff = [e for _, effs in steps for e in effs]
        for s in styles:
            rows.setdefault((role, st), []).append((s, k, 100 * value(s, eff) / price * 100, price))
    for (role, st), items in sorted(rows.items(), key=lambda x: (x[0][1] != "N", x[0][0])):
        cells = "  ".join(f"{s}:{v:5.1f}" for s, k, v, p in items)
        print(f"  {st} {role:9} {items[0][1]:12} {items[0][3]:5} лома | {cells}")


BEFORE50 = False     # --before50: the cursed chamber still in, no rarity, the old scrap


def income(style, run):
    """Task 50: scrap before `run` - a clean style loses the psychosis multiplier's share of the room
    scrap (SCRAP_PSY_SHARE), the Psych gets his own (PSY_BANDS x SCRAP_PSY). Boss phases stay."""
    if BEFORE50:
        return scrap_before(run)
    boss = {"t1_death": 0, "trio_loss": 36, "t2_death": 75, "brigade_loss": 75 + 38}
    total = 0.0
    for o in (PATH + ["brigade_loss"] * 40)[:run - 1]:
        tier = 2 if o in ("t2_death", "brigade_loss") else 1
        clean = (INCOME[o] - boss[o]) * (1 - SCRAP_PSY_SHARE[tier])
        mult = sum(b * m for b, m in zip(PSY_BANDS[tier], SCRAP_PSY)) if style == "P" else 1.0
        total += boss[o] + clean * mult
    return total


def style_power(style, run, picks, profile):
    owned, meta = buy_meta(style, income(style, run), 2 if run > TRIO_WON_BY else 1)
    p = power(apply(fresh(style), meta + card_effects(style_cards(style, picks), rarity=not BEFORE50)), profile)
    if BEFORE50:
        return p
    p /= 1 + NO_CURSED[profile]                       # the cursed chamber is gone (§8яу.1)
    if profile == "trio":
        p /= TRIO_HP                                   # boss/hp 2700: the wall is 10 % lower
    if style == "P":
        bands = PSY_BANDS[1 if picks <= 6 else 2]
        p /= 1 + E40 * bands[1] + E70 * bands[2]        # the price of his bands: phantoms
    return p


def milestones_table():
    print("Вехи: сила стиля (мета по выгоде, карты ведущего стиля) против стены среднего игрока"
          + (" — до задания 50" if BEFORE50 else " — пакет 50: без проклятой, редкость, Трёхликая 2700, лом за психоз только у Психа"))
    walls = author_walls(quiet=True)
    for run, wall, picks, profile in MILESTONES:
        powers = [style_power(s, run, picks, profile) for s in STYLES]
        mean = sum(powers) / len(powers)
        spread = max(abs(p / mean - 1) for p in powers) * 100
        need = walls[wall] * SKILL
        first = [next((r for r in range(1, 30) if style_power(s, r, picks, profile) >= need), 99) for s in STYLES]
        lo, hi = TARGETS[wall]
        cells = " ".join(f"{s} {p:5.2f}" for s, p in zip(STYLES, powers))
        print(f"  забег {run:2} · {wall:18} · лом {income('T', run):4.0f} · {cells} · разброс ±{spread:4.1f} % · стена {need:4.2f}"
              f" · первый забег {'/'.join(map(str, first))} (цель {lo}-{hi})")


# --- task 50: Q, psychosis through a tier, overclock, rarity -------------------------------
def drum_shots(drum, strategy, charges=40000, seed=7):
    """Shots, overclocked shots and misfires a charge (§8яу.12). drum: A active, O overclocked,
    P passive. rmb - RMB in order; q - Q only (a random loaded chamber); hybrid - RMB on a firing
    chamber, Q on a passive; belt - «Лента» (a random firing chamber, RMB or Q)."""
    rng = random.Random(seed)
    n, hammer = len(drum), 0
    shots = oc = mis = strikes = 0
    for _ in range(charges):
        firing = drum[hammer] in "AO"
        if strategy == "rmb" or (strategy == "hybrid" and firing):
            pick = hammer
            strikes += 1
        elif strategy == "belt":
            pick = rng.choice([i for i, c in enumerate(drum) if c in "AO"])
            strikes += 1
        else:
            pick = rng.randrange(n)
        if drum[pick] in "AO":
            shots += 1
            oc += drum[pick] == "O"
        else:
            mis += 1
        hammer = (pick + 1) % n
    return dict(shots=shots / charges, oc=oc / charges, mis=mis / charges, strikes=strikes / charges)


def q_table():
    print("Q (§8яу.12): выстрелов на заряд и урон заряда (выстрел 75, сильный удар с зарядом 30, после осечки 18)")
    for drum in ("AAP", "AP", "AAAPP", "AAPPP", "AOP", "AAOPP"):
        cells = []
        for strat in ("rmb", "q", "hybrid", "belt"):
            r = drum_shots(drum, strat)
            fire_strikes = r["strikes"] - (r["mis"] if strat == "rmb" else 0)
            dmg = r["shots"] * SHOT_DMG * SHOT_TARGETS + fire_strikes * 30 + (r["mis"] * 18 if strat == "rmb" else 0)
            cells.append(f"{strat} {r['shots']:.2f} · {dmg:3.0f}")
        print(f"  {drum:6} " + " | ".join(cells))


def psychosis_run(tier, every, f, policy="guard70", floor=0.0, floor_max=FLOOR_MAX, seed=1):
    """Psychosis through a tier (§8яу.4, .8, .9): 4 rooms, a rest, 4 rooms, a rest, the boss; a shot
    every `every` = (rooms, boss) s, overclocked with probability f, +OC_SHOT; at 100 a breakdown
    (BREAK_SEC, then to the floor, floor +10 no higher than floor_max); policy guard70 - the ampoule
    at 70 (floor +5), ride - none. Out: time at 0-39/40-69/70+ (a breakdown counts as 70+), breakdowns,
    the floor, psychosis over the floor on average, the rooms' scrap multiplier, fight seconds."""
    rng = random.Random(seed)
    room_sec, boss_sec = (34.0, 110.0) if tier == 1 else (62.0, 150.0)     # his rooms and boss fights (t50 psy_sim)
    dt = 0.25
    floor = max(floor, 0.0 if tier == 1 else 10.0)
    psy, ampoules, brk_left = floor, 1, 0.0
    band, over, total, breaks, scrap = [0.0, 0.0, 0.0], 0.0, 0.0, 0, []
    for part in ["room"] * 4 + ["rest"] + ["room"] * 4 + ["rest", "boss"]:
        if part == "rest":
            psy = floor
            continue
        rate = 1.0 / (every[0] if part == "room" else every[1])
        t = 0.0
        while t < (room_sec if part == "room" else boss_sec):
            if brk_left > 0:
                brk_left -= dt
                psy = floor if brk_left <= 0 else psy
            else:
                if rng.random() < rate * dt and rng.random() < f:
                    psy = min(psy + OC_SHOT, 100.0)
                if psy >= 70 and policy == "guard70" and ampoules > 0:
                    ampoules, floor = ampoules - 1, max(floor, min(floor_max, floor + 5))
                    psy = floor
                elif psy >= 100:
                    breaks, floor, brk_left = breaks + 1, max(floor, min(floor_max, floor + 10)), BREAK_SEC
            band[2 if brk_left > 0 or psy >= 70 else (1 if psy >= 40 else 0)] += dt
            over += 0.0 if brk_left > 0 else max(psy - floor, 0.0) * dt
            total += dt
            t += dt
        if part == "room":
            scrap.append(SCRAP_PSY[2 if psy >= 70 else (1 if psy >= 40 else 0)])
    return dict(band=[b / total for b in band], breaks=breaks, floor=floor, over=over / total,
                scrap=sum(scrap) / len(scrap), fight=total)


def psychosis_avg(tier, every, f, policy="guard70", floor=0.0, floor_max=FLOOR_MAX, runs=80):
    acc = dict(band=[0.0, 0.0, 0.0], breaks=0.0, floor=0.0, over=0.0, scrap=0.0, fight=0.0)
    for seed in range(runs):
        r = psychosis_run(tier, every, f, policy, floor, floor_max, seed)
        acc["band"] = [a + b / runs for a, b in zip(acc["band"], r["band"])]
        for k in ("breaks", "floor", "over", "scrap", "fight"):
            acc[k] += r[k] / runs
    return acc


def psychosis_table():
    print(f"Психоз по ярусам (§8яу): +{OC_SHOT:.0f} за разогнанный выстрел, потолок дна {FLOOR_MAX:.0f}; доля боя 0-39/40-69/70+, срывов, дно, над дном, лом комнат")
    model = {1: (3.0, 2.6), 2: (2.2, 2.0)}
    author = {1: (AUTHOR_SHOT[0] / 1.5, AUTHOR_SHOT[1] / 1.5), 2: (AUTHOR_SHOT[0] / 1.5, AUTHOR_SHOT[1] / 1.5)}
    for pace, every in (("модель", model), ("автор ×1,5", author)):
        for f, fname in ((1 / 3, "1 из 3"), (2 / 3, "2 из 3"), (1.0, "все")):
            for policy in ("guard70", "ride"):
                a1 = psychosis_avg(1, every[1], f, policy)
                a2 = psychosis_avg(2, every[2], f, policy, floor=a1["floor"])
                cells = []
                for a in (a1, a2):
                    b = a["band"]
                    cells.append(f"{100*b[0]:3.0f}/{100*b[1]:3.0f}/{100*b[2]:3.0f} % · срывов {a['breaks']:4.1f} · дно {a['floor']:4.1f}"
                                 f" · над дном {a['over']:4.1f} · лом ×{a['scrap']:.2f}")
                print(f"  {pace:10} {fname:6} {policy:7} | я1 {cells[0]} | я2 {cells[1]}")


def drum_share(style, picks):
    s = apply(fresh(style), card_effects(style_cards(style, picks)))
    t, _ = drum_interval(s)
    drum = SHOT_DMG * s["drum_targets"] * (1 + s["drum_dmg"]) * (1 + s["drum_bank"]) / t
    return drum / dps(s), t


def overclock_table():
    """§8яу.3-9: overclock without the Psych's cards - its gain against the price of psychosis (more
    enemies), and with the rule «in a breakdown the drum is silent» (§8яу.9)."""
    oc_m = OC_DMG * OC_AREA
    print(f"Разгон без карт Психа (выстрел ×{oc_m:.2f}, +{OC_SHOT:.0f} психоза): сила против той же сборки; [в срыве барабан молчит]")
    for pace in ("модель", "автор ×1,5"):
        for f, fname in ((1 / 3, "1 из 3"), (2 / 3, "2 из 3"), (1.0, "все")):
            cells = {1: [], 2: []}
            floor = {}
            for st in ("T", "L", "S"):
                for tier, picks in ((1, 6), (2, 10)):
                    share, t = drum_share(st, picks)
                    spc = 1.0 if st == "S" and picks >= 4 else 0.83
                    if pace == "модель":
                        every = (t / spc, t / spc * 1.15)
                    else:
                        every = (AUTHOR_SHOT[0] / 1.5 * t / 3.0, AUTHOR_SHOT[1] / 1.5 * t / 3.0)
                        share *= 0.42       # his drum: 16 % of damage against the model's ~38 %
                    a = psychosis_avg(tier, every, f, floor=floor.get(st, 0.0), runs=40)
                    floor[st] = a["floor"]
                    cost = 1 + E40 * a["band"][1] + E70 * a["band"][2]
                    brk = a["breaks"] * BREAK_SEC / a["fight"]
                    gain = 1 + share * (oc_m - 1) * f
                    silent = (1 + share * ((oc_m - 1) * f - brk * (1 + (oc_m - 1) * f))) / cost
                    cells[tier].append(f"{st} {100*(gain/cost-1):+5.1f} % [{100*(silent-1):+5.1f} %]")
            for tier in (1, 2):
                print(f"  {pace:10} {fname:6} ярус {tier}: " + " | ".join(cells[tier]))


def psych_table():
    print("Псих (§8яу.18): вклад карты при психозе над дном 15 / 30 / 45 и срыве раз в 22 / 60 / 120 с, %")
    for k in ("nobrakes2", "n7", "overload", "sweep", "comedown", "haze", "numb", "on_demand"):
        cells = [f"{100*value('P', psych_cards(po, brk)[k][3]):5.1f}" for po, brk in ((15, 22), (30, 60), (45, 120))]
        print(f"  роль {CARDS[k][1]} {k:10} " + " / ".join(cells))
    three = ["nobrakes2", "numb", "n7"]
    p0 = power(apply(fresh("P"), card_effects(three)))
    p1 = power(apply(fresh("P"), card_effects(three + ["white_heat"])))
    print(f"  ступень «Белая горячка» ×{RUNG_X}: +{100*(p1/p0-1):.1f} % к трём картам стиля")


def rarity_table():
    print("Редкость (§8яу.25-27): ожидаемый множитель карты по ярусу; предел выстрела Стрелка и защиты")
    for tier in (1, 2):
        print(f"  ярус {tier}: обычная карта ×{expected_k('karepin', tier):.3f}, темп ×{expected_k('reflex', tier):.3f}, защита ×{expected_k('damper', tier):.3f}")
    full = ["tsiatim", "caliber", "recuperator", "belt", "tsiatim", "long_range", "caliber", "bolt", "cover", "clip", "recoil"]
    for lv in (1.0, 1.5, 2.0):
        eff = []
        for k in full:
            eff += scaled(CARDS[k][3], rarity_k(k, lv))
        t, _ = drum_interval(apply(fresh("S"), [("drum_add", "+", -1.2)] + eff))
        taken = (1 - min(0.23 * rarity_k("damper", lv), 0.9)) ** 2 * 0.84 * 0.8
        print(f"  все карты уровня ×{lv}: выстрел Стрелка раз в {t:.2f} с (правило ≥0,9 с); «Демпфер» ×2 с метой и «Неваляшкой» — входящий ×{taken:.2f} (правило ≥×0,34)")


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


# --- task 55: the bosses' trophies (design §8яф; the critic's .logs/critic/t55) ---------------------
# What a trophy gives by a pace: damage a second, the share of incoming damage it cuts, health a fight -
# and that as the build's power. rules "now": a chamber's trophy (§8щ, tasks 21-23); "t55": a slot's
# (four slots in the drum's middle, no chamber, all six passive), its things inheriting the hero's
# multipliers. The author's pace by the part of the run - .logs/critic/t55/runs_trophy.py (his logs since
# 7 Dec): hitting swings a second, a shot / a strong strike / a dash every N s, the charged share of his
# strikes, enemies switched off a second, his damage a second and a shot. "shooter2" - his run of 14 Dec
# as a Стрелок with «Лента» and «Код вахты» (tier 2's rooms, the residents' damage out of his own). The roof
# he never fought on record: his tier-2 rooms' pace on the bots' roof of 6 Dec (190 s, 62 switched off).
# Task 56 (.logs/critic/t56/runs_pace56.py, the same logs): `fists` - his fists' and strong strike's damage a second; `drum_kills` -
# the share of the switched-off the drum's blows took (in "shooter2" the residents' too: 0.29 the shots' own); `through` - enemies a
# dash of his passes through (an assumption: a third of his dashes end in a strike out of the dash that hits - he dashes away from
# them oftener than through them); `clear` - the share of the damage he took after which, within 4 s, no enemy is left within 4 m
# of him (an assumption - the record has no distance to the nearest enemy; what it has: 54 % of his damage in tier 2's rooms and
# 69-75 % at the bosses is followed by 2 s with no hit at all, so a rule that waits for 2 s of quiet waits for nothing).
AUTHOR = {
    "rooms2": dict(swings=0.72, shot=24.5, strike=17.3, charged=0.57, dash=6.2, kills=0.35, dps=34.6, shot_dmg=146.0, boss=False, bound=False,
                   fists=20.2, drum_kills=0.33, clear=0.4, through=0.3),
    "shooter2": dict(swings=0.79, shot=9.0, strike=17.3, charged=0.62, dash=6.2, kills=0.45, dps=27.7, shot_dmg=82.0, boss=False, bound=False,
                     fists=18.6, drum_kills=0.49, clear=0.4, through=0.3),
    "brigade": dict(swings=1.17, shot=45.5, strike=13.8, charged=0.43, dash=3.7, kills=0.07, dps=36.2, shot_dmg=59.0, boss=True, bound=False,
                    fists=27.7, drum_kills=0.14, clear=0.4, through=0.3),
    "roof": dict(swings=0.72, shot=24.5, strike=17.3, charged=0.57, dash=6.2, kills=0.33, dps=34.6, shot_dmg=146.0, boss=False, bound=False,
                 fists=20.2, drum_kills=0.33, clear=0.4, through=0.3),
}
BARE = dict(fist=1.0, crit=1.0, drum=1.0, strike=1.0, oc=0.0, hp=HP0, chance=0.0, crit_x=2.0)
HIS = dict(fist=1.1, crit=1.15, drum=1.325, strike=1.0, oc=0.0, hp=150.0, chance=0.15, crit_x=2.0)   # 14 Dec: «Кулаки» 1, «Прицел» 2, «Калибровка» 1 + an отлаженный «Накал», health 150
THERMO_SHARE, RAM_FAR, COUPLING_SHARE, COUPLING_SEC, PLAN_KILL, SMOKE_BACK = 0.3, 0.5, 0.25, 4.0, 0.10, 0.25   # task 56's knobs (TROPHY["t56"])
THERMO_SEC, THERMO_RADIUS = 3.0, 1.5      # trophy/thermo_loop/sec, radius: a puddle's time and radius
DESYNC_AMP, DESYNC_SEC = 0.25, 6.0        # «Рассинхрон» (the Trio's fourth): one an overclocked shot hit takes this much more, this long
BILLET_DMG = 70.0          # «Горячий цех» (the Brigade's fourth): a phantom the hero switched off throws a hot billet - this x the fists' scale in 2 m
THERMO_CRIT = 0.05         # trophy/thermo_loop/crit (the author, 14 Dec): the fists' crit chance that much higher while «Термоконтур» sits in its slot
KILL_HP = 99.0             # his damage a switched-off enemy on tier 2 (34.6 a second / 0.35)
KILL_MOST = 0.6            # the waves bring no more to switch off a second (the bots' roof: 90 in 149 s)
PUDDLE_TARGETS, PUDDLE_STAY = 2.0, 0.6   # enemies in a puddle of 2 m and the share of its 3 s they stand in it: his run of
                                         # 10 Dec with «Термоконтур» - «other» 11 a second less the enemies' own 3 = 8, here 8.4
RESIDENT_CONTACT = 0.8     # the share of its life a resident is at a target: 14 Dec - 13.0 a second of 26.5 at a shot every 9 s
SWEEP_TARGETS = SHOT_TARGETS   # enemies in the ram's arc of 140 deg x 4 m (the wave's); the strike's own arc - FIST_TARGETS
ALIVE = 6.0                # enemies alive at once in a room (a stun of one is 1/ALIVE of the incoming damage)
FIRING = 3                 # firing chambers of the drum an active trophy stands among
WET_DODGE = 0.04           # the wet floor's worth while it lies: half of «Гидравлика»'s (an assumption)
TROPHY = {                 # trophy/* knobs: "now" - before task 55 (a chamber's); "t55" - game/drum/trophies.gd (§8яф.7); "t56" - the critic's (§8яф.12-17)
    "now": dict(thermo_dps=8.0, watch_dmg=10.0, watch_sec=8.0, ram_dmg=30.0, coupling_dmg=20.0, plan_kill=0.07, smoke=30.0),
    "t55": dict(thermo_dps=8.0, watch_dmg=5.0, watch_sec=5.0, watch_most=2.0, watch_count=1.0, ram_every=4.0, ram_scale=1.5,
                coupling_every=6.0, coupling_dmg=15.0, plan_kill=0.10, smoke_share=0.2),
    # thermo_share: a crit's puddle burns each one in it this share of the crit's blow; ram_far: the sweep's blow on those the strong
    # strike's own arc would not reach; coupling_share: of a blow on a coupled one, dealt among the others coupled, each coupled
    # coupling_sec; plan_kill: a plan's share for one a shot switched off; smoke_back: the share of a hit that comes back once nobody is within 4 m of him, 4 s to get there
    # thermo_crit: «Термоконтур»'s own share of the crit's chance (the model's pace: model_pace's crit_dps_thermo, crit_more)
    "t56": dict(watch_dmg=5.0, watch_sec=5.0, watch_most=2.0, watch_count=1.0, thermo_share=THERMO_SHARE, thermo_crit=THERMO_CRIT, ram_far=RAM_FAR,
                coupling_share=COUPLING_SHARE, coupling_sec=COUPLING_SEC, plan_kill=PLAN_KILL, smoke_back=SMOKE_BACK,
                thermo_sec=THERMO_SEC, thermo_radius=THERMO_RADIUS, thermo_split=True,      # thermo_split: all in a puddle share one portion (the author, 14 Dec)
                desync_amp=DESYNC_AMP, desync_sec=DESYNC_SEC, billet=BILLET_DMG),
}
TROPHY["t56p"] = dict(TROPHY["t56"], thermo_sec=2.0, thermo_split=True)   # the critic's advice on the puddles (§8яф.21): 2 s too - the author kept 3 s
# Task 56: a crit's puddle under the one hit. Measured: «Термоконтур»'s old puddle of 2 m round the hero held 2 enemies 0.6 of its
# 3 s (his run of 10 Dec) - so an enemy leaves a puddle at LEAVE a second. A puddle of 1.5 m under the one hit: he and NEAR56 of a
# neighbour (an assumption: with it a puddle of 3 s burns one enemy-share whole, 1.0 - the first pass's number; 0.6 at a boss).
LEAVE = 0.376              # (1 - exp(-3 LEAVE)) / (3 LEAVE) = 0.6
NEAR56 = 2.0 / 3.0         # neighbours within 1.5 m of the one hit; by the radius - with its area
FOURTH = ["desync", "hot_shop"]           # the fourth trophies: the Trio's and the Brigade's, both the Любитель хрома's branch
BRIGADE56 = {"coupling", "counter_plan", "smoke_break", "hot_shop"}
DESYNC_FOCUS = 0.7         # the share of his damage that lands on those his overclocked shot hit while they are out of sync (an assumption)
PHANTOMS = (0.0, 0.10, 0.23)              # phantoms among the switched-off at psychosis 0-39 / 40-69 / 70+: his 133 rooms since 7 Dec
                                          # (.logs/critic/t56/runs_phantoms56.py: 41 of 428 in 17 rooms, 15 of 66 in 2), none at a boss
BILLET_TARGETS = 1.8       # enemies in a billet's 2 m round the nearest one (the one it flies at and 0.8 of a neighbour; an assumption)


def puddle_eff(sec, radius, split, boss=False, crowd=None):
    """How many enemy-shares of a puddle's whole burn land: an enemy stays in it 1 / LEAVE s on average; `crowd` - that many
    stand in it from the splash (None: the one hit and the room's usual neighbours). `split`: one portion for all in it."""
    stay = (1.0 - math.exp(-LEAVE * sec)) / (LEAVE * sec)
    near = 0.0 if boss else (NEAR56 * (radius / 1.5) ** 2 if crowd is None else crowd - 1.0)
    if split:
        return stay + (1.0 - stay) * min(near, 1.0)       # he left - a neighbour, if one is there, takes what is left
    return (1.0 + near) * stay
THROUGH = {"T": 0.8, "L": 1.2, "S": 0.4, "P": 0.8}   # enemies a dash passes through, by style (an assumption; the author's 0.3)
TUPOLIN_LONG = 1.75        # «Туполинский разгон»: the dash that much longer - that many more passed through
LINK_FOCUS = 0.8           # the share of his damage that lands on the coupled while two or more are (he strikes whom he dashed through)
CLEAR = {"T": 0.45, "L": 0.6, "S": 0.7, "P": 0.4}   # the share of the damage taken after which nobody is within 4 m of him within 4 s, by
                           # style (an assumption): the Стрелок keeps away (STYLES far 0.5) and his shot pushes, the Ловкач dashes out, the
                           # Тяжеловес knocks away or switches off the ones at hand, the Псих stays in the crowd; the author's 0.4
SHOT_FLOOR = 0.9           # the shortest interval of shots a build gets (the lead, task 55): «Код вахты»'s residents add up,
                           # one a shot for watch_sec each - no more stand at once than watch_sec / this (5.6)
TROPHIES = ["thermo_loop", "ram_drive", "watch_code", "coupling", "counter_plan", "smoke_break"]
TROPHY_NAMES = {"thermo_loop": "Термоконтур", "ram_drive": "Таран-привод", "watch_code": "Код вахты", "coupling": "Сцепка",
                "counter_plan": "Встречный план", "smoke_break": "Перекур", "desync": "Рассинхрон", "hot_shop": "Горячий цех"}


def crit_dps(s):
    """Task 56: the damage a second the build's crits deal - the fists' by chance, «Выпад»'s sure ones (those the chance
    would not have made), the strong strike's by chance: «Термоконтур»'s puddles burn a share of it."""
    st = STYLES[s["style"]]
    t, h = drum_interval(s)
    swing = sum(SERIES_DMG) / 3.0 * (1 + s["fist_dmg"]) * s["fist_targets"]
    c = min(s["crit"], 1.0)
    third = SERIES_DMG[2] / sum(SERIES_DMG)
    fist = h * swing * (1 + third * (s["third_x"] * s["third_targets"] - 1)) * c * s["crit_x"]
    fist += s["crit_add"] * (1 - c) * swing * s["crit_x"]
    strike = (st["strike"] * s["strike_k"] * STRIKE_DMG + BLOW_DMG / t) * (1 + s["fist_dmg"]) * (1 + s["strike_dmg"]) * FIST_TARGETS * c * s["crit_x"]
    return fist + strike


def model_pace(s, boss=False, cards=()):
    """The model's pace of the build `s` in the same words as AUTHOR's (`cards`: its cards - «Туполин»'s longer dash)."""
    st = STYLES[s["style"]]
    t, h = drum_interval(s)
    rate = st["strike"] * s["strike_k"] + 1.0 / t
    d = dps(s)
    shot = SHOT_DMG * s["drum_targets"] * (1 + s["drum_dmg"]) * (1 + s["drum_bank"])
    hot = dict(s, crit=s["crit"] + THERMO_CRIT)   # the build with «Термоконтур» in its slot: its crits a second, the damage they add
    return dict(swings=h, shot=t, strike=1.0 / rate, charged=1.0 / t / rate, dash=1.0 / st["dash"], kills=min(d / KILL_HP, KILL_MOST),
                dps=d, shot_dmg=shot, boss=boss, bound=True, crit_dps=crit_dps(s), crit_dps_thermo=crit_dps(hot), crit_more=dps(hot) - d,
                drum_kills=shot / t / d, clear=CLEAR[s["style"]], bands=PSY_BANDS[2] if s["style"] == "P" else (1.0, 0.0, 0.0),
                through=THROUGH[s["style"]] * (TUPOLIN_LONG if "tupolin" in cards else 1.0))


def mults(s, oc=0.0):
    """What the trophies' things inherit of the build `s`: the fists' damage, the crit's mean gain, the modules'
    damage, the strong strike's («Торсион» at the model's pace, «Пневмоудар»), the overclocked share of his shots."""
    return dict(fist=1 + s["fist_dmg"], crit=1 + min(s["crit"], 1.0) * (s["crit_x"] - 1), drum=1 + s["drum_dmg"],
                strike=1 + s["strike_dmg"], oc=oc, hp=HP0 + s["hp"], chance=min(s["crit"], 1.0), crit_x=s["crit_x"])


def trophy(tid, rules, p, m):
    """Trophy `tid` by `rules` at the pace `p` with the multipliers `m` -> (damage a second, the share of incoming
    damage cut, health a fight). An active one of "now" - over an ordinary chamber in its place."""
    k = TROPHY[rules]
    new = rules in ("t55", "t56", "t56p")
    crowd = 1.0 if p["boss"] else 3.0
    if rules in ("t56", "t56p") and tid != "watch_code":
        return trophy56(tid, k, p, m)
    if tid == "thermo_loop":       # every 4th hitting swing a puddle: 3 s; t55 - it burns as the fist that splashed it (its scale, its crit)
        per = k["thermo_dps"] * 3.0 * (1.0 if p["boss"] else PUDDLE_TARGETS) * PUDDLE_STAY
        return p["swings"] / 4.0 * per * (m["fist"] * m["crit"] if new else 1.0), 0.0, 0.0
    if tid == "watch_code":
        if new:                    # the author, 14 Dec: one a shot for watch_sec and they add up, no cap on how many - those
                                   # standing at once are watch_sec / the shots' interval; a blow a second each, x watch_most at most
            standing = k["watch_count"] * k["watch_sec"] / max(p["shot"], SHOT_FLOOR)
            scale = min(m["fist"] * m["crit"] * m["drum"] * (1 + (OC_DMG - 1) * m["oc"]), k["watch_most"])
            return standing * k["watch_dmg"] * RESIDENT_CONTACT * scale, 0.0, 0.0
        up = 1.0 - math.exp(-k["watch_sec"] / p["shot"])   # now: a shot calls two, those standing get their time again; «Накал» only
        return 2 * k["watch_dmg"] * up * RESIDENT_CONTACT * m["drum"], 0.0, 0.0
    if tid == "ram_drive":
        if not new:                # a chamber's shot of 30 in the arc at half a cooldown
            own = k["ram_dmg"] * crowd * m["drum"]
            return _active_gain(own, p), 0.0, 0.0
        rate = 1.0 / (k["ram_every"] + p["strike"])       # the first strong strike after ram_every
        blow = (BLOW_DMG * p["charged"] + STRIKE_DMG * (1 - p["charged"])) * m["fist"] * m["crit"] * m["strike"]
        more = k["ram_scale"] * (1.0 if p["boss"] else SWEEP_TARGETS) - (1.0 if p["boss"] else FIST_TARGETS)
        return rate * blow * more, WET_DODGE * min(1.0, 5.0 * rate) * (0.0 if p["boss"] else 1.0), 0.0
    if tid == "coupling":
        stunned = 0.0 if p["boss"] else 3.0               # enemy-seconds of stun a throw
        if not new:                # a chamber's shot: 20 each of three and a stun of 1 s, half a cooldown
            period = (FIRING - 0.5 if p["bound"] else FIRING) * p["shot"]
            return _active_gain(k["coupling_dmg"] * crowd * m["drum"], p), stunned / ALIVE / period, 0.0
        rate = 1.0 / (k["coupling_every"] + p["dash"])    # the first dash after coupling_every; the blow - the dash strike's
        return rate * k["coupling_dmg"] * crowd * m["fist"] * m["crit"], stunned / ALIVE * rate, 0.0
    if tid == "counter_plan":      # a full plan: the next shot twice as strong and free (a charge back: a second shot where the pace is the cooldown's)
        shot = p["shot_dmg"] * (1 + (OC_DMG * OC_AREA - 1) * m["oc"])
        return p["kills"] * k["plan_kill"] * shot * (2.0 if p["bound"] else 1.0), 0.0, 0.0
    if tid == "smoke_break":       # 2 s with no damage taken - 3 health a second, to its most a fight (he reaches it: a hit every 11 s)
        return 0.0, 0.0, k["smoke_share"] * m["hp"] if new else k["smoke"]
    raise KeyError(tid)


def trophy56(tid, k, p, m):
    """Task 56 (§8яф.12-17): the five by the rule of «Код вахты» - the same three numbers as trophy()."""
    if tid == "thermo_loop":       # every crit of the fists and the strong strike: a puddle under the one hit, 3 s - each in it burns thermo_share of that blow;
        if "crit_dps" in p:        # in its slot the crit's chance thermo_crit higher: the puddles at that chance and the crits it added
            crits, more = p["crit_dps_thermo"], p["crit_more"]
        else:
            plain = p["fists"] / (1 + m["chance"] * (m["crit_x"] - 1))    # his fists' damage a second with no crit in it
            chance = min(m["chance"] + k["thermo_crit"], 1.0)
            crits, more = plain * chance * m["crit_x"], plain * (chance - m["chance"]) * (m["crit_x"] - 1)
        return k["thermo_share"] * puddle_eff(k["thermo_sec"], k["thermo_radius"], k["thermo_split"], p["boss"], p.get("crowd")) * crits + more, 0.0, 0.0
    if tid == "desync":            # «Рассинхрон»: one an overclocked shot hit is out of sync desync_sec - takes desync_amp more from all he deals
        cover = min(1.0, k["desync_sec"] * m["oc"] / p["shot"])
        return k["desync_amp"] * cover * (1.0 if p["boss"] else DESYNC_FOCUS) * p["dps"], 0.0, 0.0
    if tid == "hot_shop":          # «Горячий цех»: a phantom he switched off throws a hot billet at the nearest enemy - billet x the fists' scale in 2 m
        if p["boss"]:
            return 0.0, 0.0, 0.0   # no waves: no phantoms
        rate = p["kills"] * sum(b * share for b, share in zip(p.get("bands", (1.0, 0.0, 0.0)), PHANTOMS))
        return rate * k["billet"] * m["fist"] * BILLET_TARGETS, 0.0, 0.0
    if tid == "ram_drive":         # every strong strike a sweep: those its own arc would not reach take ram_far of the blow and its whole push; no pause
        rate = 1.0 / p["strike"]
        blow = (BLOW_DMG * p["charged"] + STRIKE_DMG * (1 - p["charged"])) * m["fist"] * m["crit"] * m["strike"]
        far = 0.0 if p["boss"] else SWEEP_TARGETS - FIST_TARGETS
        return rate * blow * k["ram_far"] * far, WET_DODGE * min(1.0, 5.0 * rate) * (0.0 if p["boss"] else 1.0), 0.0
    if tid == "coupling":          # a dash through an enemy couples it coupling_sec; a blow on a coupled one - coupling_share of it among the others coupled
        if p["boss"]:
            return 0.0, 0.0, 0.0   # one target: nobody to share with
        held = p["through"] * k["coupling_sec"] / p["dash"]              # coupled at once, on average
        two = 1.0 - math.exp(-held) * (1.0 + held)                        # two or more of them (Poisson)
        return k["coupling_share"] * two * LINK_FOCUS * p["dps"], 0.0, 0.0
    if tid == "counter_plan":      # only one a shot (or a resident) switched off fills the plan; over 100 it keeps counting - a shot spends 100
        shot = p["shot_dmg"] * (1 + (OC_DMG * OC_AREA - 1) * m["oc"])
        return p["kills"] * p["drum_kills"] * k["plan_kill"] * shot * (2.0 if p["bound"] else 1.0), 0.0, 0.0
    if tid == "smoke_break":       # within 4 s of a hit nobody left within 4 m of him - smoke_back of that hit comes back; no store, no rate
        return 0.0, k["smoke_back"] * p["clear"], 0.0
    raise KeyError(tid)


def _active_gain(own, p):
    """An active trophy's shot of `own` at half a cooldown among FIRING chambers, over an ordinary shot in its place."""
    usual = p["shot_dmg"]
    if p["bound"]:
        return ((FIRING - 1) * usual + own) / ((FIRING - 0.5) * p["shot"]) - usual / p["shot"]
    return (own - usual) / (FIRING * p["shot"])


def trophy_power(tid, rules, p, m):
    d, cut, heal = trophy(tid, rules, p, m)
    return (1 + d / p["dps"]) / (1 - cut) * (1 + heal / m["hp"]) - 1


def charge_damage(drum, strategy):
    """A charge's damage of `drum` (q_table's numbers: a shot 75, the strong strike with a charge 30, after a misfire 18)."""
    r = drum_shots(drum, strategy, charges=20000)
    strikes = r["strikes"] - (r["mis"] if strategy == "rmb" else 0)
    return r["shots"] * SHOT_DMG * SHOT_TARGETS + strikes * 30 + (r["mis"] * 18 if strategy == "rmb" else 0)


def full_build(style, level=2.0):
    """Every card of the style at its «Раз», its rung, the rarity `level` (2 - эталонная): the ceiling."""
    cards = []
    for k in dict.fromkeys(PRIORITY[style]):
        cards += [k] * CARDS[k][2]
    cards.append(RUNGS[style])
    psych = psych_cards(PO * RUNG_X) if style == "P" else {}
    eff = []
    for k in cards:
        eff += scaled(psych[k][3] if k in psych else CARDS[k][3], rarity_k(k, level))
    return apply(fresh(style), eff)


def trophies_table():
    print("Трофеи боссов (задание 55): прибавка к силе сборки, %  — сейчас (камора) → предложение (отсек, наследование)")
    print("  темп автора: комнаты яруса 2 без карт / его сборка 14 декабря (Стрелок с «Лентой») / Бригада / крыша (его темп комнат, бой ботов)")
    for tid in TROPHIES:
        cells = []
        for name, pace, m in (("ярус 2", "rooms2", BARE), ("14 дек", "shooter2", HIS), ("Бригада", "brigade", BARE), ("крыша", "roof", BARE)):
            if (tid in TROPHIES[3:]) != (name == "крыша"):
                continue             # the Brigade's trophies work on the roof only; the Trio's - shown before it
            cells.append(f"{name} {100*trophy_power(tid, 'now', AUTHOR[pace], m):5.1f} → {100*trophy_power(tid, 't55', AUTHOR[pace], m):5.1f}")
        print(f"  {TROPHY_NAMES[tid]:15} | " + " | ".join(cells))
    print("  темп модели: сборка стиля из 6 карт (трофеи Трёхликой, ярус 2) и из 10 (трофеи Бригады, крыша); у Психа треть выстрелов перепрошита")
    for tid in TROPHIES:
        picks = 10 if tid in TROPHIES[3:] else 6
        cells = []
        for st in STYLES:
            s = apply(fresh(st), card_effects(style_cards(st, picks)))
            p, m = model_pace(s), mults(s, 1 / 3 if st == "P" else 0.0)
            cells.append(f"{st} {100*trophy_power(tid, 'now', p, m):5.1f} → {100*trophy_power(tid, 't55', p, m):5.1f}")
        print(f"  {TROPHY_NAMES[tid]:15} | " + " | ".join(cells))
    print("  потолок: все карты стиля со ступенью, эталонная редкость (×2), темп модели — предложение; у Психа все выстрелы перепрошиты")
    for tid in TROPHIES:
        cells = []
        for st in STYLES:
            s = full_build(st)
            cells.append(f"{st} {100*trophy_power(tid, 't55', model_pace(s), mults(s, 1.0 if st == 'P' else 0.0)):5.1f}")
        print(f"  {TROPHY_NAMES[tid]:15} | " + " | ".join(cells))
    s = full_build("S")
    p, m = model_pace(s), mults(s)
    fastest = dict(p, shot=SHOT_FLOOR)
    print(f"  «Код вахты» у полной сборки Стрелка: выстрел раз в {p['shot']:.2f} с — {100*trophy_power('watch_code', 't55', p, m):.1f} %; "
          f"при самом частом выстреле (раз в {SHOT_FLOOR} с, жильцов разом {TROPHY['t55']['watch_sec']/SHOT_FLOOR:.1f}) — {100*trophy_power('watch_code', 't55', fastest, m):.1f} %")
    print("  цена каморы сегодня (трофей в барабане ААП): урон заряда с пассивным трофеем / с активным — против барабана без него (отсек)")
    for strat in ("rmb", "q", "hybrid", "belt"):
        base = charge_damage("AAP", strat)
        print(f"    {strat:6} пассивный {100*(charge_damage('AAPP', strat)/base-1):+5.1f} %   активный {100*(charge_damage('AAAP', strat)/base-1):+5.1f} %")
    for st in STYLES:
        share, _ = drum_share(st, 6)
        print(f"    {st}: барабан — {100*share:2.0f} % урона сборки из 6 карт; пассивный трофей в каморе на ПКМ стоит {100*share*(charge_damage('AAPP', 'rmb')/charge_damage('AAP', 'rmb')-1):+5.1f} % урона")


def build56(style, picks=None):
    """A style's build for task 56's table: `picks` cards by PRIORITY (None - every card and the rung, эталонная: the ceiling) ->
    (the pace, the multipliers)."""
    if picks is None:
        cards = [k for k in dict.fromkeys(PRIORITY[style]) for _ in range(CARDS[k][2])]
        s = full_build(style)
    else:
        cards = style_cards(style, picks)
        s = apply(fresh(style), card_effects(cards))
    oc = 0.0 if style != "P" else (1.0 if picks is None else 1 / 3)
    return model_pace(s, cards=cards), mults(s, oc)


def trophies56_table():
    five = [t for t in TROPHIES if t != "watch_code"] + FOURTH
    own = {"thermo_loop": "L", "ram_drive": "T", "coupling": "L", "counter_plan": "S", "smoke_break": "T", "desync": "P", "hot_shop": "P"}   # whose branch pays for the trigger
    print("Трофеи боссов, задание 56: пять трофеев по правилу «Кода вахты» — прибавка к силе сборки, %: задание 55 → задание 56")
    print(f"  ручки: лужа {THERMO_SHARE:g} удара-крита и {100*THERMO_CRIT:g} % к шансу крита, пока трофей в отсеке; дальним в махе {RAM_FAR:g} удара; сцепке {COUPLING_SHARE:g} удара на {COUPLING_SEC:g} с;"
          f" план {100*PLAN_KILL:g} % за убитого выстрелом; перекур {SMOKE_BACK:g} удара; рассинхрон +{100*DESYNC_AMP:g} % урона на {DESYNC_SEC:g} с; заготовка {BILLET_DMG:g}")
    print(f"  темп автора: ярус 2 без карт / его сборка 14 декабря («Прицел» 2: шанс крита 15 %, с трофеем {100*(0.15+THERMO_CRIT):g} %) / Бригада — трофеи Трёхликой; крыша — трофеи Бригады")
    for tid in five:
        cells = []
        for name, pace, m in (("ярус 2", "rooms2", BARE), ("14 дек", "shooter2", HIS), ("Бригада", "brigade", BARE), ("крыша", "roof", BARE), ("крыша, его сборка", "roof", HIS)):
            if (tid in BRIGADE56) != name.startswith("крыша"):
                continue
            cells.append(f"{name} {_was(tid, AUTHOR[pace], m)} → {100*trophy_power(tid, 't56', AUTHOR[pace], m):5.1f}")
        print(f"  {TROPHY_NAMES[tid]:15} | " + " | ".join(cells))
    print("  темп модели: сборка стиля из 6 карт (трофеи Трёхликой) и из 10 (трофеи Бригады)")
    for tid in five:
        cells = []
        for st in STYLES:
            p, m = build56(st, 10 if tid in BRIGADE56 else 6)
            cells.append(f"{st} {_was(tid, p, m)} → {100*trophy_power(tid, 't56', p, m):5.1f}")
        print(f"  {TROPHY_NAMES[tid]:15} | " + " | ".join(cells))
    print("  потолок: все карты стиля со ступенью, эталонная редкость")
    for tid in five:
        cells = []
        for st in STYLES:
            p, m = build56(st)
            cells.append(f"{st} {_was(tid, p, m)} → {100*trophy_power(tid, 't56', p, m):5.1f}")
        print(f"  {TROPHY_NAMES[tid]:15} | " + " | ".join(cells))
    print("  итог: не вложился (темп автора без карт; у «Термоконтура» — свои 5 % шанса крита и ничего больше) → вложился (стиль ветки, 6 или 10 карт) → потолок (тот же стиль, все карты)")
    for tid in five:
        roof = tid in BRIGADE56
        bare = trophy_power(tid, "t56", AUTHOR["roof" if roof else "rooms2"], BARE)
        p, m = build56(own[tid], 10 if roof else 6)
        pf, mf = build56(own[tid])
        most = max(trophy_power(tid, "t56", *build56(st)) for st in STYLES)
        print(f"  {TROPHY_NAMES[tid]:15} | {100*bare:4.1f} → {100*trophy_power(tid, 't56', p, m):4.1f} ({STYLES[own[tid]]['name']}) → {100*trophy_power(tid, 't56', pf, mf):4.1f}"
              f" · самый высокий потолок по стилям {100*most:4.1f}")
    for name, pace in (("ярус 2", "rooms2"), ("Бригада", "brigade")):
        aim3 = dict(BARE, chance=0.2, crit=1.2)
        print(f"  «Термоконтур» без карт крита, «Прицел» 3 у инженера (шанс 20 %, с трофеем {100*(0.2+THERMO_CRIT):g} %), темп автора, {name}: {100*trophy_power('thermo_loop', 't56', AUTHOR[pace], aim3):.1f} %")
    cells = []
    for st in STYLES:
        p, m = build56(st, 6)
        best = max(("ram_drive", "watch_code", "desync"), key=lambda t: trophy_power(t, "t56", p, m))
        cells.append(f"{STYLES[st]['name']} {100*trophy_power('thermo_loop', 't56', p, m):.1f} против {100*trophy_power(best, 't56', p, m):.1f} («{TROPHY_NAMES[best]}»)")
    print("  обязателен ли «Термоконтур» со своим шансом крита (6 карт; против лучшего из трёх других трофеев Трёхликой): " + "; ".join(cells))
    ps, ms = build56("S", 6)
    print(f"  «Рассинхрон», одна перепрошитая камора из трёх: темп автора (выстрел раз в 24,5 с) {100*trophy_power('desync', 't56', AUTHOR['rooms2'], dict(BARE, oc=1 / 3)):.1f} %;"
          f" Стрелок 6 карт (выстрел раз в {ps['shot']:.1f} с) {100*trophy_power('desync', 't56', ps, dict(ms, oc=1 / 3)):.1f} %")
    for name, bands in (("психоз всё время 40–69", (0.0, 1.0, 0.0)), ("всё время 70+", (0.0, 0.0, 1.0))):
        p, m = build56("P", 10)
        pf, mf = build56("P")
        print(f"  «Горячий цех», {name}: Псих 10 карт {100*trophy_power('hot_shop', 't56', dict(p, bands=bands), m):.1f} %, все карты {100*trophy_power('hot_shop', 't56', dict(pf, bands=bands), mf):.1f} %,"
              f" темп автора без карт (ярус 5, дно 40) {100*trophy_power('hot_shop', 't56', dict(AUTHOR['roof'], bands=bands), BARE):.1f} %")
    print("  что без предела: «Перекур», когда герой уходит от врагов после каждого удара (clear 1) — "
          f"{100*(1/(1-SMOKE_BACK)-1):.0f} %; «Сцепка» при всём уроне по сцепленным — {100*COUPLING_SHARE:.0f} %; «Рассинхрон» при всём уроне по сбитым — {100*DESYNC_AMP:.0f} %;"
          f" «Термоконтур» при шансе крита 100 % и тройном крите у Проныры — {100*trophy_power('thermo_loop', 't56', *_all_crit()):.0f} %")
    print("  пары трофеев двух боссов, полная сборка стиля: сила пары · та же пара, если бы трофеи друг друга не видели · во сколько раз пара сильнее")
    for st, a, b in (("S", "watch_code", "counter_plan"), ("L", "thermo_loop", "coupling"), ("T", "ram_drive", "smoke_break"),
                     ("T", "ram_drive", "coupling"), ("L", "thermo_loop", "smoke_break"), ("S", "watch_code", "coupling"),
                     ("P", "desync", "hot_shop"), ("P", "desync", "coupling"), ("P", "watch_code", "hot_shop"), ("S", "desync", "counter_plan")):
        p, m = build56(st)
        both, apart = pair56(a, b, p, m), pair56(a, b, p, m, False)
        print(f"    {STYLES[st]['name']:10} {TROPHY_NAMES[a]} + {TROPHY_NAMES[b]}: {100*(both-1):5.1f} % · порознь {100*(apart-1):5.1f} % · ×{both/apart:.2f}")
    p, m = build56("S")
    k = TROPHY["t56"]
    per_shot = p["kills"] * p["drum_kills"] * p["shot"]                       # switched off by a shot, the model's pace
    resident = k["watch_sec"] * k["watch_dmg"] * RESIDENT_CONTACT * k["watch_most"] / KILL_HP   # by the resident a plan's shot calls (x2: the cap)
    loop = (2.0 * per_shot + resident) * k["plan_kill"]
    print(f"  петля «Код вахты» — «Встречный план», полная сборка Стрелка: выстрел плана отключает {2*per_shot:.2f} (вдвое против обычного {per_shot:.2f})"
          f" и его жилец ещё {resident:.2f} — это {100*loop:.0f} % следующего плана; ряд сходится к ×{1/(1-loop):.2f} выстрелов плана."
          f" Волны дают не больше {KILL_MOST} отключения в секунду: бесплатный выстрел не чаще раза в {1/(KILL_MOST*k['plan_kill']):.0f} с при любой сборке")


def _power(tid, k, p, m):
    """trophy_power with the knobs `k` in place of task 56's."""
    kept = TROPHY["t56"]
    TROPHY["t56"] = k
    try:
        return trophy_power(tid, "t56", p, m)
    finally:
        TROPHY["t56"] = kept


def _was(tid, p, m):
    """A trophy's power by task 55's rules; the fourth ones had none."""
    return "   — " if tid in FOURTH else f"{100*trophy_power(tid, 't55', p, m):5.1f}"


def puddles_table():
    """The author, 14 Dec: «лужи каждые 2 секунды это очень жестко и возможно нужно резать их время, но я не уверен»."""
    share = TROPHY["t56"]["thermo_share"]
    print("Лужи «Термоконтура» (задание 56, §8яф.21): что меняют срок, радиус и «одна порция на всех»")
    print(f"  одна лужа — {100*share:g} % удара-крита, разлитые на срок. Крит обычного удара 20 — лужа {20*share:g} на всех, кто в ней стоит (слово автора: поровну); третьего удара 30 — {30*share:g};"
          f" с «Болевой точкой» 30 и 45 — {30*share:g} и {45*share:g}")
    pl, ml = build56("L")
    rate = pl["swings"] * FIST_TARGETS * min(ml["chance"] + THERMO_CRIT, 1.0)
    print(f"  луж на полу разом = критов в секунду × срок: только «Выпад» (крит раз в 2 с по {FIST_TARGETS} врага) — " + ", ".join(f"{s:g} с: {FIST_TARGETS / 2 * s:.1f}" for s in (3.0, 2.0, 1.5))
          + f"; полная сборка Проныры ({rate:.1f} крита в секунду) — " + ", ".join(f"{s:g} с: {rate * s:.1f}" for s in (3.0, 2.0, 1.5)))
    print("  сколько долей лужи доходит до врагов (1.00 — один враг простоял весь срок): обычный бой / толпа из 5 в одной луже")
    for split in (False, True):
        for radius in (1.5, 1.0):
            cells = [f"{sec:g} с: {puddle_eff(sec, radius, split):.2f} / {puddle_eff(sec, radius, split, crowd=5):.2f}" for sec in (3.0, 2.0, 1.5)]
            print(f"    {'порция одна на всех' if split else 'каждому своя доля  '}, {radius:g} м | " + " | ".join(cells))
    print("  прибавка к силе, %: Проныра 6 карт / все карты / все карты в толпе из 5 (под каждым критом в луже пятеро)")
    p6, m6 = build56("L", 6)
    base = TROPHY["t56"]
    each = dict(base, thermo_split=False)
    for name, k in ((f"в коде (слово автора): доля {share:g}, 3 с, 1,5 м, порция на всех", base), ("то же, срок 2 с (совет критика)", TROPHY["t56p"]),
                    ("то же, доля 0,25", dict(base, thermo_share=0.25)), ("то же, радиус 1 м", dict(base, thermo_radius=1.0)),
                    ("было: каждому своя доля, 3 с", each), ("каждому своя доля, срок 2 с", dict(each, thermo_sec=2.0)),
                    ("каждому своя доля, срок 1,5 с", dict(each, thermo_sec=1.5)), ("каждому своя доля, радиус 1 м", dict(each, thermo_radius=1.0)),
                    ("каждому своя доля, доля 0,25", dict(each, thermo_share=0.25)), ("каждому своя доля, доля 0,15", dict(each, thermo_share=0.15))):
        print(f"    {name:48} | {100*_power('thermo_loop', k, p6, m6):5.1f} / {100*_power('thermo_loop', k, pl, ml):5.1f} / {100*_power('thermo_loop', k, dict(pl, crowd=5), ml):5.1f}")


def _all_crit():
    """A full Проныра with every blow a crit (chance 1): «Термоконтур»'s ceiling of ceilings."""
    s = full_build("L")
    s["crit"] = 1.0
    cards = [k for k in dict.fromkeys(PRIORITY["L"]) for _ in range(CARDS[k][2])]
    return model_pace(s, cards=cards), mults(s)


SWEEP_CLEAR = 0.2          # a sweep throws the ones at hand past 4 m: that much more of his damage comes back with «Перекур» (an assumption)


def pair56(a, b, p, m, together=True):
    """The power of two bosses' trophies held at once (task 56's rules), against the build with neither; `together` False -
    as if neither saw the other. What one adds to the other: «Сцепка» shares the other's damage too; «Встречный план» counts
    those the residents switch off and its shot calls a resident twice as strong; «Таран-привод»'s sweep clears the 4 m
    «Перекур» asks for (SWEEP_CLEAR)."""
    k = TROPHY["t56"]
    da, ca, _ = trophy(a, "t56", p, m)
    db, cb, _ = trophy(b, "t56", p, m)
    pair = {a, b}
    if not together:
        return (1 + (da + db) / p["dps"]) / ((1 - ca) * (1 - cb))
    if pair == {"ram_drive", "smoke_break"}:
        more = k["smoke_back"] * SWEEP_CLEAR * min(1.0, 5.0 / p["strike"])
        ca, cb = (ca, cb + more) if b == "smoke_break" else (ca + more, cb)
    if "desync" in pair and "coupling" not in pair:
        other = da if b == "desync" else db
        cover = min(1.0, k["desync_sec"] * m["oc"] / p["shot"])
        da += k["desync_amp"] * cover * DESYNC_FOCUS * other          # those out of sync take more from the other trophy's things too
    if "coupling" in pair:
        other = da if b == "coupling" else db
        held = p["through"] * k["coupling_sec"] / p["dash"]
        two = 1.0 - math.exp(-held) * (1.0 + held)
        extra = k["coupling_share"] * two * LINK_FOCUS * other       # the other trophy's damage is his damage too
        da += extra
    if pair == {"watch_code", "counter_plan"}:
        watch = da if a == "watch_code" else db
        plan_shots = p["kills"] * p["drum_kills"] * k["plan_kill"]    # a second, before the residents' own
        more_kills = watch / KILL_HP * k["plan_kill"]                  # the residents switch off too: plans a second more
        shot = p["shot_dmg"] * (2.0 if p["bound"] else 1.0)
        stronger = plan_shots * k["watch_sec"] * k["watch_dmg"] * RESIDENT_CONTACT * (k["watch_most"] - min(m["fist"] * m["crit"] * m["drum"], k["watch_most"]))
        da += more_kills * shot + max(stronger, 0.0)
    return (1 + (da + db) / p["dps"]) / ((1 - ca) * (1 - cb))


if __name__ == "__main__":
    # The tables are Russian with arrows and dashes: a piped stdout on Windows is cp1251 and has no «→» (task 56).
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    if "--current" in sys.argv:
        SHOP.clear()
        SHOP.update(SHOP_CURRENT)
        sys.argv.remove("--current")
    if "--before50" in sys.argv:
        BEFORE50 = True
        sys.argv.remove("--before50")
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("roles", "all"):
        roles_table()
    if what in ("shop", "all"):
        shop_table()
    if what in ("walls", "all"):
        author_walls()
    if what in ("milestones", "all"):
        milestones_table()
    if what in ("q", "all"):
        q_table()
    if what in ("psychosis", "all"):
        psychosis_table()
    if what in ("overclock", "all"):
        overclock_table()
    if what in ("psych", "all"):
        psych_table()
    if what in ("rarity", "all"):
        rarity_table()
    if what in ("trophies", "all"):
        trophies_table()
        trophies56_table()
        puddles_table()
