## The figures the Conductor's six arms stand in between his blows, and when one flows into the next: by the bars of
## the waltz (MusicLead.place), by his own count of the same bars without it. A pair whose light is out hangs and takes
## no part: the four and the two that burn have figures of their own. A new figure is a row here.
## No class_name: preload("res://art/conductor_figures.gd").
extends RefCounted

const RINGS := preload("res://art/sound_rings.gd")
## The waltz (assets/audio: conductor_boss): its first bar's beginning and a bar's length (s) - one tempo to its end.
const FIRST_BAR := 0.13
const BAR := RINGS.BAR
## By how many pairs burn: figure -> the wrist's place from his chest and the baton's way, a row a pair from the top
## one that burns - out to its side, up, ahead (m at his file's size). Twice as many rows: his left hand's and his
## right hand's of each pair apart.
const FIGURES: Dictionary[int, Dictionary] = {
	3: {
		&"fan": [
			[Vector3(0.58, 0.36, 0.0), Vector3(0.6, 0.8, 0.1)],
			[Vector3(0.5, -0.12, 0.22), Vector3(0.75, 0.05, 0.65)],
			[Vector3(0.64, -0.3, -0.12), Vector3(0.95, -0.3, -0.1)]],
		&"diamond": [
			[Vector3(0.5, 0.3, 0.15), Vector3(-0.74, 0.67, 0.0)],
			[Vector3(0.52, -0.16, 0.3), Vector3(-0.74, -0.66, 0.1)],
			[Vector3(0.32, -0.46, -0.3), Vector3(0.12, -0.98, -0.1)]],
		&"halo": [
			[Vector3(0.26, 0.66, -0.16), Vector3(-0.85, 0.5, 0.0)],
			[Vector3(0.58, 0.3, -0.06), Vector3(-0.4, 0.92, -0.05)],
			[Vector3(0.52, -0.2, -0.2), Vector3(0.62, 0.78, 0.0)]],
		&"crossed": [
			[Vector3(0.3, 0.6, -0.06), Vector3(0.35, 0.94, 0.0)],
			[Vector3(0.24, -0.1, 0.34), Vector3(-0.7, 0.7, 0.12)],
			[Vector3(0.62, 0.22, -0.16), Vector3(0.88, 0.46, -0.1)]],
		&"wings": [
			[Vector3(0.6, 0.42, -0.14), Vector3(0.97, 0.25, -0.1)],
			[Vector3(0.52, 0.06, 0.06), Vector3(0.97, 0.25, -0.1)],
			[Vector3(0.46, -0.34, -0.08), Vector3(0.97, 0.25, -0.1)]],
		&"spiral": [
			[Vector3(0.62, 0.1, -0.1), Vector3(0.98, 0.2, 0.0)], [Vector3(0.22, 0.66, -0.06), Vector3(0.1, 1.0, 0.0)],
			[Vector3(0.5, -0.2, 0.2), Vector3(0.9, -0.42, 0.1)], [Vector3(0.48, 0.34, 0.14), Vector3(0.62, 0.78, 0.0)],
			[Vector3(0.4, -0.5, -0.08), Vector3(0.45, -0.9, 0.0)], [Vector3(0.64, -0.02, -0.14), Vector3(0.96, 0.28, 0.0)]],
	},
	2: {
		&"cross": [
			[Vector3(0.44, 0.42, 0.12), Vector3(0.66, 0.75, 0.0)],
			[Vector3(0.52, -0.38, 0.0), Vector3(0.75, -0.66, 0.0)]],
		&"diamond": [
			[Vector3(0.52, 0.28, 0.24), Vector3(-0.74, 0.67, 0.0)],
			[Vector3(0.52, -0.2, 0.2), Vector3(-0.74, -0.66, 0.1)]],
		&"wings": [
			[Vector3(0.56, 0.24, 0.08), Vector3(0.95, 0.32, 0.0)],
			[Vector3(0.6, -0.2, -0.12), Vector3(0.95, 0.32, 0.0)]],
		&"crossed": [
			[Vector3(0.24, -0.1, 0.34), Vector3(-0.7, 0.7, 0.12)],
			[Vector3(0.5, 0.36, -0.16), Vector3(0.6, 0.8, -0.05)]],
	},
	1: {
		&"level": [[Vector3(0.66, 0.0, -0.1), Vector3(1.0, 0.0, 0.0)]],
		&"arch": [[Vector3(0.46, 0.42, -0.04), Vector3(-0.72, 0.7, 0.0)]],
		&"horns": [[Vector3(0.4, 0.4, -0.12), Vector3(0.42, 0.9, 0.0)]],
		&"slant": [[Vector3(0.5, 0.34, -0.1), Vector3(0.8, 0.6, 0.0)], [Vector3(0.56, -0.3, -0.06), Vector3(0.8, -0.6, 0.0)]],
	},
}
## The figures whose hands set off one after another, not pair after pair.
const ONE_BY_ONE: Array[StringName] = [&"spiral"]
## By his phase: the bars a figure lasts on the floor and on his podium, how much wider the arms go.
const BARS: Dictionary[int, Vector2i] = {1: Vector2i(3, 2), 2: Vector2i(2, 1), 3: Vector2i(1, 1)}
const WIDER: Dictionary[int, float] = {1: 1.0, 2: 1.05, 3: 1.1}
## The arms' spread: on the podium, as he walks (his step first).
const PODIUM := 1.1
const WALK := 0.85
## The share of a bar a figure flows into the next in; the setting off of a hand after the one before it (s).
const FLOW := 0.435
const LAG := 0.07

var phase: int = 1
var conducting: bool = false
var walking: bool = false
## The waltz he hears; it does not sound - his own count at its pace.
var lead := MusicLead.new()
var figure: StringName = &""

var _pairs: int = 0
var _bars: int = -1
var _own: float = 0.0


## One frame, `pairs` of his burning.
func advance(delta: float, pairs: int) -> void:
	_own += delta
	var heard := lead.place >= 0.0
	var bars := floori((lead.place - FIRST_BAR if heard else _own) / BAR)
	var lasts := BARS[phase].y if conducting else BARS[phase].x
	if pairs != _pairs:
		_pairs = pairs
		_bars = bars
		figure = _after(figure)
	elif bars < _bars or bars - _bars >= lasts:
		# On the count of the bars, not of the frames that saw them; the track jumped - from there.
		_bars = _bars + lasts if bars - _bars == lasts else bars
		figure = _after(figure)


## Its hands' rows now: [the wrist's place, the baton's way] of the hand `burning` - its number among those that burn,
## whichever pairs are out; empty - hangs.
func row_of(burning: int) -> Array:
	var rows: Array = FIGURES[_pairs][figure] if _pairs > 0 else []
	if rows.is_empty() or burning >= _pairs * 2:
		return []
	var row: Array = rows[burning] if rows.size() == _pairs * 2 else rows[floori(burning / 2.0)]
	return [(row[0] as Vector3) * spread(), row[1]]


## How long after the figure's first hand the hand `index` sets off (s).
func lag_of(index: int) -> float:
	return LAG * (index if figure in ONE_BY_ONE else floori(index / 2.0))


func flow_seconds() -> float:
	return BAR * FLOW


func spread() -> float:
	return WALK if walking else WIDER[phase] * (PODIUM if conducting else 1.0)


func _after(last: StringName) -> StringName:
	if _pairs == 0:
		return &""
	var names: Array = FIGURES[_pairs].keys()
	return names[(names.find(last) + 1) % names.size()]
