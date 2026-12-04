## The colours of the game: the signal colours of the art bible
## (docs/art-bible.md, section 2) and the world they stand out from. One place,
## so the world, the characters and the interface cannot drift apart.
##
## Red is the enemies and danger only, muted teal the hero only (his body, his
## marks, his effects, the chambers of his drum), violet the glitch and
## psychosis only. Nothing else wears these three. The elite is gold, which no
## room has. Everything else that needs a colour takes a neutral one: orange,
## pale yellow, green, white or grey. The world is cold grey-blue, and its floor
## and walls are lighter than every character by at least a tone.
class_name Palette
extends RefCounted

# --- the hero: muted teal ---------------------------------------------------
## His body: darker than the floor.
const HERO_BODY := Color(0.1, 0.4, 0.42)
## His marks, his effects and the drum's chambers: the same teal, lit.
const HERO := Color(0.32, 0.78, 0.76)
## The dim look of his hurt i-frames.
const HERO_DIM := Color(0.04, 0.2, 0.22)

# --- enemies and danger: red ------------------------------------------------
## Telegraphs, spawn marks, low health, a refused grab.
const DANGER := Color(0.95, 0.13, 0.1)
## The roles told apart by tone: the brute darkest, the support lightest.
const CREEP := Color(0.6, 0.08, 0.07)
const BRUTE := Color(0.34, 0.04, 0.05)
const SUPPORT := Color(0.66, 0.24, 0.22)
## The elite: gold, no signal colour and nowhere else in a room.
const ELITE := Color(1.0, 0.7, 0.05)

# --- the glitch and psychosis: violet ---------------------------------------
const GLITCH := Color(0.66, 0.36, 1.0)
const GLITCH_DEEP := Color(0.22, 0.08, 0.38)
const GLITCH_PALE := Color(0.78, 0.62, 1.0)
const GLITCH_HOT := Color(0.86, 0.3, 1.0)

# --- neutral signs ------------------------------------------------------------
const ORANGE := Color(1.0, 0.58, 0.2)
## Pale, not gold: gold belongs to the elite.
const YELLOW := Color(0.92, 0.86, 0.5)
const GREEN := Color(0.5, 0.82, 0.48)
const WHITE := Color(0.92, 0.93, 0.95)
const GREY := Color(0.6, 0.63, 0.68)
## The support's healing: a dull green.
const HEAL := Color(0.42, 0.66, 0.4)
## Our own (rules §8и.6, D-052; the art bible: warm ochre, tone 0.10-0.16): the
## three in the basement - their outline when the hero can talk to them, the
## name on the talk's panel. Muted: duller than the elite's gold, not the
## orange of a warning.
const ALLY := Color(0.8, 0.63, 0.28)

# --- the world: cold grey-blue ------------------------------------------------
const FLOOR := Color(0.44, 0.47, 0.54)
const WALL := Color(0.36, 0.4, 0.48)
const OBSTACLE := Color(0.4, 0.43, 0.51)
## The lamps of a room: cold light, no colour of a signal.
const LAMP := Color(0.62, 0.72, 0.92)


## Relative luminance (Rec. 709) of a colour: how light it reads, whatever its hue.
static func luminance(color: Color) -> float:
	return 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b
