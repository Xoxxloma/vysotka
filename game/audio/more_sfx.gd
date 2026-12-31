## The sounds besides the enemies' by id, silent till game/audio/sfx/<folder>/<id>_01.wav (to _06) is there.
## id -> [folder, bus, positional, level (`sfx/<id>`'s default), voice group of a positional one (SfxPlayer.GROUPS)].
extends RefCounted

const H := AudioBuses.HERO
const W := AudioBuses.WORLD
const U := AudioBuses.UI
const A := AudioBuses.AMBIENCE

const SOUNDS: Dictionary[StringName, Array] = {
	# The hero: flat, his own.
	&"step_concrete": ["hero", H, false, 0.35, &""],
	&"step_metal": ["hero", H, false, 0.35, &""],
	&"step_wood": ["hero", H, false, 0.35, &""],
	&"step_grate": ["hero", H, false, 0.35, &""],
	&"step_water": ["hero", H, false, 0.4, &""],
	&"finisher_hit": ["hero", H, false, 1.0, &""],
	&"hero_death": ["hero", H, false, 1.0, &""],
	&"hero_heal": ["hero", H, false, 0.7, &""],
	&"rest_sigh": ["hero", H, false, 0.7, &""],
	&"hero_fall": ["hero", H, false, 0.9, &""],
	&"hero_stun": ["hero", H, false, 0.8, &""],
	&"hero_seized": ["hero", H, false, 0.8, &""],
	&"strike_broken": ["hero", H, false, 0.7, &""],
	&"hero_knocked": ["hero", H, false, 0.7, &""],
	&"casing_absorb": ["hero", H, false, 0.7, &""],
	&"screen_block": ["hero", H, false, 0.7, &""],
	# The drum and its augments.
	&"drum_denied": ["drum", H, false, 0.5, &""],
	&"synth_throw": ["drum", H, false, 0.9, &""],
	&"ram_cast": ["drum", H, false, 1.0, &""],
	&"stim_cast": ["drum", H, false, 0.9, &""],
	&"uppercut_cast": ["drum", H, false, 0.9, &""],
	&"rage_cast": ["drum", H, false, 0.9, &""],
	&"rewind_cast": ["drum", H, false, 0.9, &""],
	&"decoy_cast": ["drum", H, false, 0.9, &""],
	&"slowtime_cast": ["drum", H, false, 0.9, &""],
	&"slowtime_end": ["drum", H, false, 0.6, &""],
	&"kinetic_wave": ["drum", H, false, 0.7, &""],
	# The chambers past their shots: a second, smaller wave; the beam that stands; the canister down; the cable once more; a dash's lane.
	&"wave_echo": ["drum", H, false, 0.9, &""],
	&"rail_hum_loop": ["drum", H, true, 0.6, &"blows"],
	&"canister_burst": ["drum", H, false, 0.9, &""],
	&"harpoon_tug": ["drum", H, false, 0.9, &""],
	&"lunge_lane": ["drum", H, false, 0.7, &""],
	&"nozzle_boost": ["drum", H, false, 0.5, &""],
	&"neverov_armed": ["drum", H, false, 0.7, &""],
	&"counter_stun": ["drum", H, false, 0.7, &""],
	&"five_year_stack": ["drum", H, false, 0.5, &""],
	&"plan_full": ["drum", H, false, 0.8, &""],
	&"smoke_lit": ["drum", H, false, 0.6, &""],
	&"cursed_unseal": ["drum", H, false, 0.8, &""],
	&"aim_open": ["drum", H, false, 0.5, &""],
	&"decoy_end": ["world", W, true, 0.6, &"blows"],
	&"arson_fire": ["world", W, true, 0.5, &"blows"],
	&"chain_jump": ["world", W, true, 0.5, &"blows"],
	&"chapaev_hit": ["world", W, true, 0.7, &"blows"],
	&"thorns_hit": ["world", W, true, 0.6, &"blows"],
	&"thermo_splash": ["world", W, true, 0.7, &"blows"],
	&"watch_call": ["world", W, true, 0.8, &"marks"],
	# The psychosis.
	&"psy_threshold": ["psychosis", H, false, 0.8, &""],
	&"psy_breakdown": ["psychosis", H, false, 1.0, &""],
	# The world.
	&"break_wood": ["world", W, true, 0.7, &"things"],
	&"break_glass": ["world", W, true, 0.7, &"things"],
	&"break_metal": ["world", W, true, 0.7, &"things"],
	&"break_ceramic": ["world", W, true, 0.7, &"things"],
	&"break_concrete": ["world", W, true, 0.9, &"things"],
	&"panel_shock": ["world", W, true, 0.8, &"things"],
	&"pipe_hiss": ["world", W, true, 0.6, &"things"],
	&"pipe_jet": ["world", W, true, 0.7, &"things"],
	&"barrel_blast": ["world", W, true, 1.0, &"things"],
	&"press_hiss": ["world", W, true, 0.6, &"things"],
	&"press_slam": ["world", W, true, 0.9, &"things"],
	# Tier 4's things.
	&"chandelier_warn": ["world", W, true, 0.8, &"blows"],
	&"chandelier_fall": ["world", W, true, 0.8, &"things"],
	&"footlights_loop": ["world", W, true, 0.8, &"marks"],
	&"footlights_shock": ["world", W, true, 0.8, &"things"],
	&"batten_warn": ["world", W, true, 0.8, &"blows"],
	&"batten_fall": ["world", W, true, 0.8, &"things"],
	&"trap_warn": ["world", W, true, 0.8, &"blows"],
	&"trap_open": ["world", W, true, 0.8, &"things"],
	&"room_clear": ["world", W, false, 0.7, &""],
	&"door_wood": ["world", W, false, 0.7, &""],
	&"door_stairs": ["world", W, false, 0.7, &""],
	&"vent_grate": ["world", W, false, 0.7, &""],
	&"door_locked": ["world", W, true, 0.6, &"marks"],
	&"lift_hum": ["world", W, true, 0.5, &"marks"],
	&"lift_pass": ["world", W, true, 0.6, &"marks"],
	&"lift_thud": ["world", W, true, 0.7, &"marks"],
	&"decree_on": ["world", W, false, 0.8, &""],
	&"flood_loop": ["world", W, true, 0.4, &"marks"],
	&"wave_start": ["world", W, false, 0.6, &""],
	&"board_tick": ["world", W, true, 0.3, &"marks"],
	# The interface.
	&"scrap_pick": ["ui", U, false, 0.5, &""],
	&"note_pick": ["ui", U, false, 0.6, &""],
	&"chamber_swap": ["ui", U, false, 0.6, &""],
	&"chamber_pick": ["ui", U, false, 0.6, &""],
	&"card_hover": ["ui", U, false, 0.3, &""],
	&"card_pick": ["ui", U, false, 0.7, &""],
	&"card_shown": ["ui", U, false, 0.7, &""],
	&"shop_buy": ["ui", U, false, 0.7, &""],
	&"shop_denied": ["ui", U, false, 0.6, &""],
	&"shop_reset": ["ui", U, false, 0.7, &""],
	&"notebook_page": ["ui", U, false, 0.5, &""],
	&"task_done": ["ui", U, false, 0.7, &""],
	&"menu_move": ["ui", U, false, 0.3, &""],
	&"menu_ok": ["ui", U, false, 0.5, &""],
	&"run_end": ["ui", U, false, 0.8, &""],
	# The ambience: a place's loop and the house's hum.
	&"amb_house_hum_loop": ["ambience", A, false, 0.5, &""],
	&"amb_stairwell_loop": ["ambience", A, false, 0.6, &""],
	&"amb_vent_loop": ["ambience", A, false, 0.6, &""],
	# Tiers 3-4: their dresses' (TierDress.ambience).
	&"amb_postal_loop": ["ambience", A, false, 0.6, &""],
	&"amb_backstage_loop": ["ambience", A, false, 0.6, &""],
	&"amb_office_loop": ["ambience", A, false, 0.6, &""],
	&"amb_palace_loop": ["ambience", A, false, 0.6, &""],
	&"amb_flats_loop": ["ambience", A, false, 0.6, &""],
	&"amb_workshops_loop": ["ambience", A, false, 0.6, &""],
	&"amb_roof_loop": ["ambience", A, false, 0.6, &""],
	&"amb_shelter_loop": ["ambience", A, false, 0.6, &""],
	# The show between the tiers (story/tower): the rain on the street, the same rain behind the wall.
	&"amb_rain_loop": ["ambience", A, false, 0.6, &""],
	&"amb_rain_wall_loop": ["ambience", A, false, 0.6, &""],
}
## Walking through a door of `kind`.
const DOORS: Dictionary[StringName, StringName] = {&"stairs": &"door_stairs", &"vent": &"vent_grate"}
## What a broken thing is made of, by its name's word (the first that
## fits; a bearing body, a column or a slab, concrete); wood when none.
const MATERIALS: Array[Array] = [
	[["glass", "window", "bottle", "mirror", "jar", "lamp", "screen", "monitor", "aquarium"], &"break_glass"],
	[["ceramic", "toilet", "sink", "vase", "pot", "plate", "tile", "bath", "kettle", "cup"], &"break_ceramic"],
	[["metal", "steel", "iron", "locker", "barrel", "pipe", "machine", "cart", "safe", "radiator", "can", "drum", "tank", "cylinder", "fridge", "stove", "panel", "cabinet_metal"], &"break_metal"],
	[["column", "slab", "concrete", "pillar", "beam"], &"break_concrete"],
]


## The sound of breaking a thing named `named` of `break_class`.
static func break_sound(named: String, break_class: StringName) -> StringName:
	if break_class == &"bearing":
		return &"break_concrete"
	var lower := named.to_lower()
	for row: Array in MATERIALS:
		for word: String in row[0]:
			if lower.contains(word):
				return row[1]
	return &"break_wood"
