## Acceptance, rules 8м (task 18, D-055; e2c0d57, the critic's review f8c3991, the lead's
## answers 7d3e70d): seven more lasting purchases on the scale of 8л - the engineer's
## «Броня», «Сервопривод», «Пневмоудар», «Перестановка», «Серия», «Шлейф», the doctor's
## «Подпитка» - and one multiplier of every price.
## 1: the rows by when they are sold - at once, tier 2, tiers 3-4 - and within that as the
##    task's tables: the doctor's 9, the engineer's 17.
## 2: «Броня» 15/25/35/45, full at the shelter's door and at the start of every room; a
##    blow: «Заслон», «Панцирь» whole -> «Защита», «Демпфер», «Дежурный» -> the armour -> the
##    health; true damage (the fall, the glitch's shock) into the armour and the health past
##    them all (the kamikaze's blast a blow, 7d3e70d); a blow all in the armour a blow -
##    Events.player_hit, i-frames, its push, the strike's windup broken; heals the health
##    only; the record's armour apart; the vents' task failed by it.
## «Сервопривод» fists/interval and fists/finisher_recovery ÷ (1 + 0.06 n), times «Палов»;
## «Пневмоудар» the uncharged strike 1.2 -> 1.0 -> 0.8 s and 12 -> 13.8 -> 15.6, its push and
## the charged one as they were, outside the loop the pause only; «Серия» the third punch
## 180° (fists/finisher_arc_deg), the first two and the dash's 110°.
## 4: «Шлейф» - the dash's teal strip 1.2 m for 1 s; an enemy that touched it half as fast
##    for 1.5 s, not renewed, 2 s after it no new strip; no elite, no boss.
## 5: «Подпитка» - every 15th enemy down a run +3 a step, not past the most, the phantoms not
##    counted. 6: meta/price_scale. 8: the boss's door writes three multipliers.
##
## The code, as its authors named it (their letters, 5 December): game-developer's
## «§8м-data», «§8м-effects» in res://run/meta_perks.gd, «§8м-armor» in res://core/health.gd
## (player.armor(), max_armor(), refill_armor(); player/max_armor; HitInfo.armor_taken),
## «§8м-feed» in res://run/run_director.gd (feed_kills()), «§8м-vent» in
## res://run/teacher_tasks.gd; the room's armor_damage; the tier's fists_at_boss,
## fists_at_boss_meta, fists_at_boss_all {damage, tempo, product}. game-developer2's
## MetaTrail (director.trail(), strips(), free_in(enemy), slows(enemy)). PENDING until each.
extends "res://tests/qa/qa_base.gd"

const PERKS17 := preload("res://tests/qa/test_qa_perks17.gd")
const PERKS_PATH := "res://run/meta_perks.gd"
const HEALTH_PATH := "res://core/health.gd"
const DIRECTOR_PATH := "res://run/run_director.gd"
const TASKS_PATH := "res://run/teacher_tasks.gd"
const LOG_PATH := "res://run/run_log.gd"
const DATA := "§8м-data"
const ARMOR := "§8м-armor"
const EFFECTS := "§8м-effects"
const FEED := "§8м-feed"
const VENT := "§8м-vent"
const BOSS_DOOR := "fists_at_boss_meta"
const TRAIL := "class_name MetaTrail"
const KAMIKAZE := preload("res://enemies/kamikaze.tscn")
var META_PATH: String = qa_meta_path("meta18")

## §8м.1: the rows by when they are sold, within that the task's tables.
const DOCTOR_ROWS: Array[StringName] = [&"health", &"rest", &"guard", &"stabilizer", &"purge", &"threshold", &"profit", &"feed", &"second_wind"]
const ENGINEER_ROWS: Array[StringName] = [
	&"fists", &"drive", &"cock", &"mod_arson", &"reorder", &"long_dash", &"armor", &"servo", &"pneumo",
	&"mod_casing", &"ratchet", &"mod_chain", &"dash_charge", &"series", &"trail", &"start_pick", &"second_module",
]
const TEACHER_ROWS: Array[StringName] = [&"notebook", &"scouting", &"reroll", &"head_start", &"tier_map", &"choice_four"]
## The seven: id -> [title, kind, prices, whose, tier it opens on].
const SEVEN := {
	&"armor": ["Броня", &"power", [100, 140, 270, 540], &"engineer", 1],
	&"servo": ["Сервопривод", &"power", [90, 130, 300], &"engineer", 1],
	&"pneumo": ["Пневмоудар", &"power", [110, 160], &"engineer", 1],
	&"reorder": ["Перестановка", &"option", [140], &"engineer", 1],
	&"series": ["Серия", &"power", [240], &"engineer", 2],
	&"trail": ["Шлейф", &"power", [310], &"engineer", 2],
	&"feed": ["Подпитка", &"power", [150, 230], &"doctor", 2],
}
## The knobs the rules name, with their numbers.
const KNOBS_8M := {
	&"meta/trail/sec": 1.5, &"meta/trail/slow": 0.5, &"meta/trail/immune": 2.0, &"meta/trail/life": 1.0,
	&"meta/trail/width": 1.2, &"meta/feed/kills": 15.0, &"meta/feed/heal": 3.0, &"meta/price_scale": 1.0,
}
## 2: the armour's points a step.
const ARMOR_STEPS := [15.0, 10.0, 10.0, 10.0]
## «Защита» at three (§8л), «Демпфер» (§8б.16).
const GUARD_3 := 0.84
const DAMPER := 0.85
## True damage: the fall (§2.13), the glitch's shock (§8в); the kamikaze's blast (§7), a blow.
const FALL := 25.0
const SHOCK := 10.0
const BLAST := 30.0
## «Сервопривод» a step; «Рефлекс Палова» a take; the fists' interval and the finisher's
## recovery (rules 2.4).
const SERVO := 0.06
const PALOV := 1.2
const INTERVAL := 0.28
const RECOVERY := 0.45
## The strong strike (§8в.1-2): 20, uncharged x0.6 and 1.2 s, its push 16 m/s.
const STRIKE := 20.0
const UNCHARGED := 0.6
const STRIKE_PUSH := 16.0
const WINDUP := 0.25
const PNEUMO_PAUSE := [1.2, 1.0, 0.8]
const PNEUMO_DAMAGE := [12.0, 13.8, 15.6]
## The arcs of the fists.
const ARC := 110.0
const SERIES_ARC := 180.0
## «Подпитка».
const FEED_KILLS := 15
const FEED_HEAL := 3.0
## «Кулаки» 3 (§8л), «Карепин» a take.
const FISTS_3 := 0.20
const KAREPIN := 0.15
## «Шлейф».
const TRAIL_SEC := 1.5
const TRAIL_SLOW := 0.5
const TRAIL_IMMUNE := 2.0
const TRAIL_LIFE := 1.0
const TRAIL_WIDTH := 1.2
## No harm and no bonus: the numbers are the purchases' alone.
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"module/lunge/speed": 1000.0, &"wave/spawn_telegraph": 0.0,
	&"run/rewards": 1.0, &"run/structure": 1.0, &"drum/preset": 3.0, &"meta/perks": 1.0,
}
## The drum's loop (preset 7, R-46), as test_qa_loop10.
const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"drum/cursed_unseal": 2.0, &"meta/perks": 1.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## A tier walked room by room: nobody harms the hero but the test.
const WALK := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 3.0, &"meta/perks": 1.0,
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"kamikaze/blast_damage": 0.0, &"tier/late_specials": 0.0, &"psychosis/bonus_max": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
}
const SHELTER := {&"run/basement": 1.0, &"run/structure": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"meta/perks": 1.0}

var _centre := Vector3.ZERO


# --- the code ------------------------------------------------------------------------------

func _perks() -> Script:
	return load(PERKS_PATH) as Script


func _buy(id: StringName) -> bool:
	return bool(_perks().call(&"buy", id))


func _price(id: StringName, step: int) -> int:
	return int(_perks().call(&"price_of", id, step))


func _rows(who: StringName) -> Array:
	return _perks().call(&"rows", who)


func _row(who: StringName, id: StringName) -> Dictionary:
	for row: Dictionary in _rows(who):
		if row.get("id", &"") == id:
			return row
	return {}


func _ids(who: StringName) -> Array[String]:
	var out: Array[String] = []
	for row: Dictionary in _rows(who):
		out.append(String(row.get("id", &"")))
	return out


static func _strs(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in ids:
		out.append(String(id))
	return out


static func _cost(id: StringName, count: int) -> int:
	var sum := 0
	for i in count:
		sum += int(SEVEN[id][2][i])
	return sum


## This test's own meta, empty, with `scrap` and the steps `steps` set (no scrap spent).
func _fresh(scrap: int = 0, steps: Dictionary = {}) -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	if scrap > 0:
		MetaStore.add_scrap(scrap)
	for id: StringName in steps:
		MetaStore.set_steps(id, int(steps[id]))


func _gone() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


## The meta laid again by the steps now, as the shelter's door lays it.
func _lay() -> void:
	_perks().call(&"apply")
	await physics_frames(2)


## A step of `id` bought and laid.
func _bought(id: StringName) -> void:
	check(_buy(id), "control: «%s» step %d bought" % [id, MetaStore.steps(id)])
	await _lay()


func _setup(run_seed: int, knobs: Dictionary = {}, base: Dictionary = CALM) -> void:
	await start_main(run_seed, base.merged(knobs, true))
	no_hit_stop()
	await stage()
	_centre = Vector3.INF
	for clear: float in [4.5, 3.5, 2.5, 2.0]:
		_centre = _open_spot(clear)
		if _centre.is_finite():
			break
	check(_centre.is_finite(), "control: open floor in the room")
	if not _centre.is_finite():
		_centre = arena.to_global(Vector3.ZERO)
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## The point nearest the room's centre with `clear` m of floor round it (test_qa_loop10).
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


func _ahead(distance: float, degrees: float = 0.0) -> Vector3:
	return _centre + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


## A real enemy of `role` standing at `at`, active.
func _enemy(role: StringName, at: Vector3, elite: bool = false) -> Enemy:
	var enemy := spawn(role, at, false, elite)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


## A scene of an enemy put in the room as spawn() puts one.
func _placed(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.setup(null, arena.nav)
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	if waves.has_method(&"_track"):
		waves.call(&"_track", enemy)
	return enemy


# --- the armour ----------------------------------------------------------------------------

func _armor() -> float:
	return float(player.call(&"armor"))


func _max_armor() -> float:
	return float(player.call(&"max_armor"))


func _refill() -> void:
	player.call(&"refill_armor")
	await physics_frames(1)


## A blow of `amount` on the hero from `source`, as an enemy's blow lands.
func _blow(amount: float, source: Node3D = null, direction: Vector3 = Vector3.FORWARD, push: float = 0.0) -> void:
	player.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, source, direction, push))
	await physics_frames(1)


static func _armor_total(steps: int) -> float:
	var sum := 0.0
	for i in steps:
		sum += float(ARMOR_STEPS[i])
	return sum


## The record of the room now (RunLog).
func _room_record() -> Dictionary:
	var rooms: Array = (main.get(&"run_log") as RunLog).snapshot()["rooms"]
	return rooms[-1] if not rooms.is_empty() else {}


# --- 1, 6: the rows, the prices ------------------------------------------------------------

## 1: the doctor's 9 rows, the engineer's 17, the teacher's 6 - by when they are sold (at
## once, tier 2, tiers 3-4), within that the task's tables; each of the seven at its own,
## its title, kind, steps and prices; the knobs the rules name.
func test_the_rows_by_when_they_are_sold() -> bool:
	if not awaits_in(PERKS_PATH, DATA, "rules 8m.1: the rows of the seven (game-developer's MetaPerks)"):
		return true
	_fresh()
	_perks().call(&"register")
	check_eq(_ids(&"doctor"), _strs(DOCTOR_ROWS), "§8м.1 the doctor's 9 rows: at once, then tier 2 with «Подпитка» last of them, then tier 3")
	check_eq(_ids(&"engineer"), _strs(ENGINEER_ROWS), "§8м.1 the engineer's 17 rows: at once (with «Перестановка» after «Керогаз», «Броня», «Сервопривод», «Пневмоудар» after «Длинный рывок»), tier 2 (with «Серия», «Шлейф»), tiers 3-4")
	check_eq(_ids(&"teacher"), _strs(TEACHER_ROWS), "§8м.1 the teacher's 6 as before")
	# By when they are sold: at tier 1 no row opens before the one above it.
	for who: StringName in [&"doctor", &"engineer", &"teacher"]:
		var last := 1
		for row: Dictionary in _rows(who):
			var opens := int(row.get("tier", 0)) if row.get("state", &"") == &"locked" else 1
			check(opens >= last, "§8м.1 the %s's «%s» (tier %d) below a row of tier %d" % [who, row.get("title", ""), opens, last])
			last = maxi(last, opens)
	for id: StringName in SEVEN:
		var def: Array = SEVEN[id]
		var row := _row(def[3], id)
		check(not row.is_empty(), "§8м «%s» sold by the %s" % [def[0], def[3]])
		check_eq(String(row.get("title", "")), String(def[0]), "§8м «%s»: its title" % def[0])
		check_eq(row.get("kind", &""), def[1], "§8м «%s»: %s" % [def[0], "сила" if def[1] == &"power" else "возможность"])
		check_eq(int(row.get("steps", -1)), (def[2] as Array).size(), "§8м «%s»: %d steps" % [def[0], (def[2] as Array).size()])
		check_eq(int(row.get("price", -1)), int(def[2][0]), "§8м «%s»: the first step %d" % [def[0], def[2][0]])
		if int(def[4]) == 2:
			check_eq([row.get("state", &""), int(row.get("tier", 0))], [&"locked", 2], "§8м «%s»: «ярус 2»" % def[0])
		for i in (def[2] as Array).size():
			var key := StringName("meta/%s/price_%d" % [id, i + 1])
			check_near(Tuning.default_of(key), float(def[2][i]), "§8м «%s» step %d: %d (%s)" % [def[0], i + 1, def[2][i], key])
	for key: StringName in KNOBS_8M:
		check_near(Tuning.default_of(key), float(KNOBS_8M[key]), "§8м the knob %s: %s" % [key, KNOBS_8M[key]])
	_gone()
	return true


## The seven sold a step at a time for the rules' prices: «Броня», «Сервопривод»,
## «Пневмоудар», «Перестановка» at once, «Серия», «Шлейф», «Подпитка» from tier 2; no step
## past the last; the engineer's reset gives back what was paid for them.
func test_the_seven_sold_and_given_back() -> bool:
	if not awaits_in(PERKS_PATH, DATA, "rules 8m: the seven sold (game-developer's MetaPerks)"):
		return true
	_fresh(10000)
	_perks().call(&"register")
	var paid := 0
	for id: StringName in SEVEN:
		var def: Array = SEVEN[id]
		if int(def[4]) == 2:
			check(not _buy(id), "§8м «%s» not sold before the first win over the boss" % def[0])
	_perks().call(&"open_tier", 2)
	for id: StringName in SEVEN:
		var def: Array = SEVEN[id]
		for i in (def[2] as Array).size():
			var before := MetaStore.scrap()
			check(_buy(id), "§8м «%s» step %d bought" % [def[0], i + 1])
			check_eq(before - MetaStore.scrap(), int(def[2][i]), "§8м «%s» step %d for %d" % [def[0], i + 1, def[2][i]])
			paid += int(def[2][i])
		check(not _buy(id), "§8м «%s»: no step past the %d" % [def[0], (def[2] as Array).size()])
		check_eq(MetaStore.steps(id), (def[2] as Array).size(), "§8м «%s» all bought" % def[0])
	var before_reset := MetaStore.scrap()
	var back := int(_perks().call(&"reset"))
	check_eq(back, paid, "§8м the reset gives back what the seven cost: %d" % paid)
	check_eq(MetaStore.scrap(), before_reset + paid, "§8м the scrap back")
	for id: StringName in SEVEN:
		check_eq(MetaStore.steps(id), 0, "§8м «%s» reset" % SEVEN[id][0])
	_gone()
	return true


## 6: every step's price is its knob x meta/price_scale, rounded - 0.9: «Броня» 90 and 126,
## «Здоровье» 36; 1.07: «Здоровье» 2 58.85 -> 59, «Броня» 3 288.9 -> 289, its knob 300 ->
## 321; the screens' rows show it; the reset gives back what was paid, not today's prices.
func test_the_price_scale() -> bool:
	if not awaits_in(PERKS_PATH, DATA, "rules 8m.6: meta/price_scale (game-developer's MetaPerks)"):
		return true
	_fresh(5000)
	_perks().call(&"register")
	edit_base(&"meta/price_scale", 0.9)
	check_eq(_price(&"armor", 1), 90, "§8м.6 0.9: «Броня» 1 100 -> 90")
	check_eq(int(_row(&"engineer", &"armor").get("price", -1)), 90, "§8м.6 its row shows 90")
	check_eq(int(_row(&"engineer", &"servo").get("price", -1)), 81, "§8м.6 «Сервопривод» 90 -> 81")
	var scrap := MetaStore.scrap()
	check(_buy(&"armor") and _buy(&"armor") and _buy(&"health"), "control: «Броня» 2 and «Здоровье» 1 bought")
	check_eq(scrap - MetaStore.scrap(), 90 + 126 + 36, "§8м.6 paid 90 + 126 + 36 (140 and 40 x 0.9)")
	edit_base(&"meta/price_scale", 1.07)
	check_eq(_price(&"health", 2), 59, "§8м.6 1.07: «Здоровье» 2 55 x 1.07 = 58.85 -> 59, rounded")
	check_eq(_price(&"armor", 3), 289, "§8м.6 «Броня» 3 270 x 1.07 = 288.9 -> 289")
	edit_base(&"meta/armor/price_3", 300.0)
	check_eq(_price(&"armor", 3), 321, "§8м.6 the knob of the price times the scale: 300 x 1.07 = 321")
	check_eq(int(_row(&"engineer", &"armor").get("price", -1)), 321, "§8м.6 its row shows 321")
	var back := int(_perks().call(&"reset"))
	check_eq(back, 90 + 126 + 36, "§8м.6 the reset gives back what was paid (252), whatever the scale is now")
	await finish()
	_gone()
	return true


# --- 2: the armour -------------------------------------------------------------------------

## 2: «Броня» 15 / 25 / 35 / 45; bought in the shelter it is full through the door; no
## armour with meta/enabled 0 or after the reset.
func test_the_armour_s_steps_full_at_the_door() -> bool:
	if not awaits_in(HEALTH_PATH, ARMOR, "rules 8m.2: the armour (game-developer's Health)"):
		return true
	_fresh(2000)
	await start_main(18001, SHELTER)
	await physics_frames(10)
	check(bool(director.call(&"in_basement")), "control: the run opens in the shelter")
	check_near(_max_armor(), 0.0, "§8м.2 nothing bought: no armour")
	check(_buy(&"armor"), "control: «Броня» bought in the shelter")
	check(await _out(), "control: through the door to room 1")
	check_near(_max_armor(), 15.0, "§8м.2 «Броня» 1: 15")
	check_near(_armor(), 15.0, "§8м.2 full at the shelter's door")
	for step in range(2, 5):
		await _bought(&"armor")
		await _refill()
		check_near(_max_armor(), _armor_total(step), "§8м.2 «Броня» %d: %.0f" % [step, _armor_total(step)])
	check(not _buy(&"armor"), "§8м.2 four steps, no fifth")
	_perks().call(&"reset")
	await _lay()
	check_near(_max_armor(), 0.0, "§8м the reset: no armour")
	await finish()
	_fresh(0, {&"armor": 4})
	await _setup(18002, {&"meta/enabled": 0.0})
	check_near(_max_armor(), 0.0, "§8м meta/enabled 0: no armour though bought")
	await finish()
	_gone()
	return true


func _door() -> Door:
	for door in arena.get_doors():
		if door.kind == Door.KIND_NEXT:
			return door
	return null


## E by the shelter's door: true when the tier's room 1 came within 3 s.
func _out() -> bool:
	var door := _door()
	if door == null:
		return false
	place_player(door.get_entry_point() + door.global_basis.z * 0.8)
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while bool(director.call(&"in_basement")) and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return not bool(director.call(&"in_basement")) and int(director.run.room) == 1


## 2 (the key rule, the lead's mutation: the armour before the scales): a blow -
## «Заслон» and «Панцирь» take it whole, then «Защита» and «Демпфер», then the armour, then
## the health. «Броня» 1 and «Защита» 3: 8 -> 6.72 in the armour (8.28 left), 20 -> 16.8:
## 8.28 the armour, 8.52 the health; with «Демпфер» 10 -> 7.14; the kamikaze's blast a blow
## (7d3e70d): the casing takes it, else 30 x 0.84 = 25.2 - 15 the armour, 10.2 the health.
func test_the_order_of_damage() -> bool:
	if not awaits_in(HEALTH_PATH, ARMOR, "rules 8m.2: the order of damage (game-developer's Health)"):
		return true
	_fresh(0, {&"armor": 1, &"guard": 3})
	await _setup(18010)
	var source := await _enemy(&"creep", _ahead(4.0, 180.0))
	await _refill()
	var max_hp := player.health.max_hp
	check_near(_max_armor(), 15.0, "control: «Броня» 1 laid")
	await _blow(8.0, source)
	check_near(_armor(), 15.0 - 8.0 * GUARD_3, "§8м.2 «Защита» 3 before the armour: 8 x 0.84 = 6.72 in it, 8.28 left (not 7)", 0.01)
	check_near(player.health.hp, max_hp, "§8м.2 the health untouched while the armour holds")
	await _blow(20.0, source)
	check_near(_armor(), 0.0, "§8м.2 20 x 0.84 = 16.8: the armour's 8.28 gone", 0.01)
	check_near(player.health.hp, max_hp - (20.0 * GUARD_3 - (15.0 - 8.0 * GUARD_3)), "§8м.2 the rest 8.52 into the health (not 20 - 8.28 then x 0.84 = 9.84)", 0.01)
	player.health.hp = max_hp
	await _refill()
	Upgrades.apply({&"damper": 1})
	await _blow(10.0, source)
	check_near(_armor(), 15.0 - 10.0 * GUARD_3 * DAMPER, "§8м.2 «Защита» 3 x «Демпфер» before the armour: 10 x 0.84 x 0.85 = 7.14", 0.01)
	Upgrades.clear()
	await _refill()
	player.set_casing(1)
	await _blow(8.0, source)
	check_eq(player.get_casing(), 0, "control: the casing's charge spent")
	check_near(_armor(), 15.0, "§8м.2 «Панцирь» takes the blow whole: the armour untouched")
	check_near(player.health.hp, max_hp, "§8м.2 and the health")
	await game_seconds(0.8)
	player.set_screen(true)
	await _blow(8.0, source)
	check(not player.has_screen(), "control: «Заслон» spent")
	check_near(_armor(), 15.0, "§8м.2 «Заслон» takes the blow whole: the armour untouched")
	await game_seconds(0.8)
	# The kamikaze's blast: a blow (7d3e70d).
	player.set_casing(1)
	await _blast()
	check_eq(player.get_casing(), 0, "§8м.2 (7d3e70d) the kamikaze's blast a blow: «Панцирь» takes it")
	check_near(_armor(), 15.0, "§8м.2 the armour untouched by it")
	await game_seconds(0.8)
	place_player(_centre)
	await physics_frames(2)
	await _blast()
	check_near(_armor(), 0.0, "§8м.2 the blast 30 x 0.84 = 25.2: the armour's 15", 0.01)
	check_near(player.health.hp, max_hp - (BLAST * GUARD_3 - 15.0), "§8м.2 the rest 10.2 into the health («Защита» cuts the blast)", 0.01)
	kill(source)
	await finish()
	_gone()
	return true


## A kamikaze 2 m from the hero blows.
func _blast() -> void:
	var at := player.global_position + Vector3.RIGHT * 2.0
	var kamikaze := _placed(KAMIKAZE, at)
	var until := clock.now + 1.5
	while not kamikaze.is_active() and clock.now < until:
		await physics_frames(1)
	kamikaze.global_position = at
	await physics_frames(1)
	kamikaze.call(&"blow")
	await physics_frames(2)


## 2: true damage - the fall (25) and the glitch's shock (10) - into the armour, then the
## health, past «Защита» and «Панцирь»: «Броня» 1, «Защита» 3: the fall 15 the armour,
## 10 the health (not 25 x 0.84 = 21: 6); the shock 10 the armour; the casing kept.
func test_true_damage_into_the_armour_past_the_scales() -> bool:
	if not awaits_in(HEALTH_PATH, ARMOR, "rules 8m.2: true damage into the armour (game-developer's Health)"):
		return true
	_fresh(0, {&"armor": 1, &"guard": 3})
	await _setup(18020)
	await _refill()
	var max_hp := player.health.max_hp
	player.call(&"_fall", arena)
	await physics_frames(2)
	check_near(_armor(), 0.0, "§8м.2 the fall 25 into the armour: 15", 0.01)
	check_near(player.health.hp, max_hp - (FALL - 15.0), "§8м.2 the rest 10 into the health: past «Защита» (25 x 0.84 would leave 6)", 0.01)
	player.health.hp = max_hp
	await _refill()
	glitches.call(&"_shock")
	await physics_frames(2)
	check_near(_armor(), 15.0 - SHOCK, "§8м.2 the glitch's shock 10 into the armour, whole: 5 left", 0.01)
	check_near(player.health.hp, max_hp, "§8м.2 the health untouched")
	await game_seconds(1.0)
	await _refill()
	player.set_casing(1)
	place_player(_centre)
	await physics_frames(2)
	player.call(&"_fall", arena)
	await physics_frames(2)
	check_eq(player.get_casing(), 1, "§8м.2 «Панцирь» does not take true damage")
	check_near(_armor(), 0.0, "§8м.2 the fall into the armour past the casing", 0.01)
	await finish()
	_gone()
	return true


## 2: a blow all in the armour is a blow - Events.player_hit, the i-frames after it
## (player/hurt_invuln 0.5 here), its push, the strong strike's windup broken off (§8в.1).
func test_a_blow_all_in_the_armour_is_a_blow() -> bool:
	if not awaits_in(HEALTH_PATH, ARMOR, "rules 8m.2: a blow in the armour (game-developer's Health)"):
		return true
	_fresh(0, {&"armor": 2})
	await _setup(18030, {&"player/hurt_invuln": 0.5}, LOOP)
	var source := await _enemy(&"creep", _ahead(4.0, 180.0))
	await _refill()
	var max_hp := player.health.max_hp
	var strike := _strike_node()
	check(strike != null, "control: the strong strike")
	await game_seconds(1.5)
	Input.action_press(&"grab")
	await physics_frames(2)
	Input.action_release(&"grab")
	check(strike != null and bool(strike.call(&"is_winding_up")), "control: the strong strike winds up")
	var hits := player_hits.size()
	var at := player.global_position
	await _blow(5.0, source, Vector3.RIGHT, 6.0)
	check_near(_armor(), 20.0, "control: the blow of 5 all in the armour of 25")
	check_near(player.health.hp, max_hp, "control: the health untouched")
	check_eq(player_hits.size() - hits, 1, "§8м.2 Events.player_hit for a blow all in the armour")
	check(strike != null and not bool(strike.call(&"is_winding_up")), "§8м.2 it breaks the strike's windup off (§8в.1)")
	check(player.health.invulnerable, "§8м.2 the i-frames after it")
	await _blow(5.0, source)
	check_near(_armor(), 20.0, "§8м.2 a second blow in the i-frames does nothing")
	await game_seconds(0.3)
	check(flat_distance(player.global_position, at) > 0.2, "§8м.2 its push: %.2f m" % flat_distance(player.global_position, at))
	kill(source)
	await finish()
	_gone()
	return true


func _strike_node() -> Node:
	for node in player.find_children("*", "", true, false):
		if node.has_method(&"is_winding_up"):
			return node
	return null


## 2: any heal goes to the health only - the armour does not grow in the room either; the
## record of the room writes the armour's damage apart (armor_damage), damage_taken the
## health's, hits_taken both.
func test_heals_go_to_the_health_and_the_record_writes_the_armour_apart() -> bool:
	if not awaits_in(HEALTH_PATH, ARMOR, "rules 8m.2: heals and the record (game-developer's Health)"):
		return true
	_fresh(0, {&"armor": 1})
	await _setup(18040)
	var source := await _enemy(&"creep", _ahead(4.0, 180.0))
	await _refill()
	var max_hp := player.health.max_hp
	var record := _room_record()
	var armor_before := float(record.get("armor_damage", 0.0))
	var health_before := float(record.get("damage_taken", 0.0))
	var hits_before := int(record.get("hits_taken", 0))
	await _blow(10.0, source)
	await _blow(10.0, source)
	check_near(_armor(), 0.0, "control: the armour's 15 gone")
	check_near(player.health.hp, max_hp - 5.0, "control: 5 into the health")
	record = _room_record()
	check(record.has("armor_damage"), "§8м.2 the room's record has armor_damage: %s" % [record.keys()])
	check_near(float(record.get("armor_damage", 0.0)) - armor_before, 15.0, "§8м.2 the armour's damage 15 apart", 0.01)
	check_near(float(record.get("damage_taken", 0.0)) - health_before, 5.0, "§8м.2 damage_taken the health's 5 only", 0.01)
	check_eq(int(record.get("hits_taken", 0)) - hits_before, 2, "§8м.2 hits_taken both blows")
	await _refill()
	await _blow(10.0, source)
	check_near(_armor(), 5.0, "control: the armour 5")
	player.health.heal(4.0)
	check_near(player.health.hp, max_hp - 1.0, "§8м.2 a heal: the health +4")
	check_near(_armor(), 5.0, "§8м.2 the armour not healed")
	director.call(&"_heal", 10.0)
	await physics_frames(2)
	check_near(player.health.hp, max_hp, "§8м.2 the director's heal: the health to its most")
	check_near(_armor(), 5.0, "§8м.2 the armour not healed, though the health is full")
	await game_seconds(3.0)
	check_near(_armor(), 5.0, "§8м.2 nor grows in the room by itself: 3 s on")
	kill(source)
	await finish()
	_gone()
	return true


# --- «Сервопривод», «Пневмоудар», «Серия» -------------------------------------------------

func _fists() -> Fists:
	return player.weapon_mount.get_node(^"Fists") as Fists


## One punch and the time till the fists may swing again.
func _swing_wait() -> float:
	await game_seconds(1.0)
	var fists := _fists()
	var count := swings.size()
	await tap(&"punch")
	var from := swings[count] if swings.size() > count else clock.now
	var until := clock.now + 1.0
	while not fists.is_ready_to_swing() and clock.now < until:
		await physics_frames(1)
	return clock.now - from


## «Сервопривод» +6 % a step: fists/interval 0.28 and fists/finisher_recovery 0.45 ÷ 1.06,
## 1.12, 1.18 - the knobs of «Рефлекс Палова», times it: «Палов» 1 ÷ 1.416, twice ÷ 1.699.
func test_servo_times_palov() -> bool:
	if not awaits_in(PERKS_PATH, EFFECTS, "rules 8m: «Сервопривод» (game-developer's MetaPerks)"):
		return true
	_fresh(1000)
	await _setup(18050)
	check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL, "control: the interval 0.28")
	check_near(await _swing_wait(), INTERVAL, "control: the next punch 0.28 s after", 0.034)
	for n in range(1, 4):
		await _bought(&"servo")
		var tempo := 1.0 + SERVO * n
		check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL / tempo, "§8м «Сервопривод» %d: the interval ÷ %.2f" % [n, tempo])
		check_near(Tuning.f(&"fists/finisher_recovery", 0.0), RECOVERY / tempo, "§8м «Сервопривод» %d: the finisher's recovery ÷ %.2f" % [n, tempo])
	for takes in range(1, 3):
		Upgrades.apply({&"reflex": takes})
		var both := 1.18 * pow(PALOV, takes)
		check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL / both, "§8м «Сервопривод» 3 x «Палов» %d: ÷ %.3f" % [takes, both])
		check_near(Tuning.f(&"fists/finisher_recovery", 0.0), RECOVERY / both, "§8м and the finisher's recovery ÷ %.3f" % both)
	check_near(await _swing_wait(), INTERVAL / (1.18 * PALOV * PALOV), "§8м in the game: the next punch 0.165 s after", 0.034)
	Upgrades.clear()
	await finish()
	await _setup(18051, {&"meta/enabled": 0.0})
	check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL, "§8м meta/enabled 0: the interval 0.28 though bought")
	await finish()
	_gone()
	return true


## The drum's charge spent as a shot spends it (its cooldown of 6 s begun), nothing fired:
## the next RMB is uncharged.
func _spend_the_charge() -> void:
	drum.call(&"_start_cooldown", 6.0)
	await physics_frames(1)


## RMB on `creep` and the strike's blow: {damage, push, pause}; pause the strike's own wait
## at the blow. Empty when no blow of the strike landed on it.
func _strike_on(creep: Enemy) -> Dictionary:
	creep.global_position = _ahead(1.5)
	creep.clear_knockback()
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var strike := _strike_node()
	var from := enemy_hits.size()
	Input.action_press(&"grab")
	for tick in 60:
		await physics_frames(1)
		if tick == 1:
			Input.action_release(&"grab")
		for hit: Dictionary in hits_on(creep, from):
			if hit["tag"] == &"strike":
				return {"damage": float(hit["amount"]), "push": float(hit["knockback"]), "pause": float(strike.call(&"cooldown_left"))}
	Input.action_release(&"grab")
	return {}


## «Пневмоудар» (the drum's loop): the uncharged strike 12 -> 13.8 -> 15.6 and its pause
## 1.2 -> 1.0 -> 0.8 s; its push 9.6 m/s as it was; the charged strike 20 as it was.
## Outside the loop (preset 3, the grab off): the strike whole, 20, its pause 1.2 -> 0.8.
func test_pneumo_s_numbers() -> bool:
	if not awaits_in(PERKS_PATH, EFFECTS, "rules 8m: «Пневмоудар» (game-developer's MetaPerks)"):
		return true
	_fresh(1000)
	await _setup(18060, {}, LOOP)
	var creep := await _enemy(&"creep", _ahead(1.5))
	for n in 3:
		if n > 0:
			await _bought(&"pneumo")
		await game_seconds(1.5)
		await _spend_the_charge()
		check(not drum.is_ready(), "control: the drum not charged")
		var got := await _strike_on(creep)
		check(not got.is_empty(), "control: «Пневмоудар» %d: the uncharged strike landed" % n)
		if got.is_empty():
			continue
		check_near(float(got["damage"]), PNEUMO_DAMAGE[n], "§8м «Пневмоудар» %d: the uncharged strike %.1f" % [n, PNEUMO_DAMAGE[n]], 0.01)
		check_near(float(got["push"]), STRIKE_PUSH * UNCHARGED, "§8м «Пневмоудар» %d: its push 9.6 m/s as it was" % n, 0.01)
		check_near(float(got["pause"]), PNEUMO_PAUSE[n], "§8м «Пневмоудар» %d: its pause %.1f s" % [n, PNEUMO_PAUSE[n]], 0.02)
	# The charged strike as it was.
	await game_seconds(1.5)
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(1)
	var charged := await _strike_on(creep)
	check(not charged.is_empty(), "control: the charged strike landed")
	if not charged.is_empty():
		check_near(float(charged["damage"]), STRIKE, "§8м «Пневмоудар» 2: the charged strike 20 as it was", 0.01)
	kill(creep)
	await finish()
	# Outside the loop: the pause only.
	await _setup(18061, {&"grab/enabled": 0.0})
	creep = await _enemy(&"creep", _ahead(1.5))
	var whole := await _strike_on(creep)
	check(not whole.is_empty(), "control: the strike outside the loop landed")
	if not whole.is_empty():
		check_near(float(whole["damage"]), STRIKE, "§8м «Пневмоудар» 2 outside the loop: the strike whole, 20", 0.01)
		check_near(float(whole["pause"]), PNEUMO_PAUSE[2], "§8м «Пневмоудар» 2 outside the loop: its pause 0.8 s", 0.02)
	kill(creep)
	await finish()
	_gone()
	return true


## The three punches of a series on a creep at `degrees` off the aim, 1.3 m away: which
## of them hit it.
func _series_on(degrees: float) -> Array[bool]:
	await game_seconds(1.0)
	place_player(_centre)
	aim(Vector3.RIGHT)
	var creep := await _enemy(&"creep", _ahead(1.3, degrees))
	var out: Array[bool] = []
	for i in 3:
		var from := enemy_hits.size()
		await tap(&"punch")
		await game_seconds(0.3)
		out.append(not hits_on(creep, from).is_empty())
	kill(creep)
	await physics_frames(2)
	return out


## The strike out of a dash on a creep at `degrees` off the aim, 1.3 m away (the dash and
## its lunge stand still here): whether it hit.
func _dash_strike_on(degrees: float) -> bool:
	await game_seconds(1.0)
	place_player(_centre)
	aim(Vector3.RIGHT)
	var creep := await _enemy(&"creep", _ahead(1.3, degrees))
	var from := enemy_hits.size()
	await tap(&"dash")
	var until := clock.now + 0.5
	while player.is_dashing() and clock.now < until:
		await physics_frames(1)
	await tap(&"punch")
	await game_seconds(0.4)
	var hit := false
	for got in hits_on(creep, from):
		hit = hit or got["tag"] == Fists.DASH_STRIKE_TAG
	kill(creep)
	await physics_frames(2)
	return hit


## «Серия» (tier 2): the third punch of a series strikes an arc of 180° (its own knob
## fists/finisher_arc_deg, 110 before), the first two and the strike out of a dash 110°: a
## creep at 70° - only the third with it, none without; at 100° none; at 30° all.
func test_series_180_for_the_third_only() -> bool:
	if not awaits_in(PERKS_PATH, EFFECTS, "rules 8m: «Серия» (game-developer's MetaPerks)"):
		return true
	_fresh(1000)
	_perks().call(&"open_tier", 2)
	await _setup(18070, {&"player/dash_speed": 0.0, &"player/dash_strike_lunge": 0.0})
	check_near(Tuning.f(&"fists/finisher_arc_deg", 0.0), ARC, "control: the third punch's arc 110 before")
	check_eq(await _series_on(70.0), [false, false, false] as Array[bool], "control: no «Серия» - a creep at 70° out of every punch")
	await _bought(&"series")
	check_near(Tuning.f(&"fists/finisher_arc_deg", 0.0), SERIES_ARC, "§8м «Серия»: fists/finisher_arc_deg 180")
	check_near(Tuning.f(&"fists/arc_deg", 0.0), ARC, "§8м «Серия»: fists/arc_deg 110 for the first two")
	check_eq(await _series_on(70.0), [false, false, true] as Array[bool], "§8м «Серия»: a creep at 70° - the third punch only")
	check_eq(await _series_on(100.0), [false, false, false] as Array[bool], "§8м «Серия»: at 100° none (half of 180 is 90)")
	check_eq(await _series_on(30.0), [true, true, true] as Array[bool], "control: at 30° all three")
	check(not await _dash_strike_on(70.0), "§8м «Серия»: the strike out of a dash 110° as it was - not at 70°")
	check(await _dash_strike_on(30.0), "control: the strike out of a dash at 30°")
	await finish()
	_gone()
	return true


## The seven off: meta/enabled 0 - as if nothing were bought; the reset - gone.
func test_the_seven_off_with_meta_enabled_0_and_the_reset() -> bool:
	if not awaits_in(PERKS_PATH, EFFECTS, "rules 8m: the effects off (game-developer's MetaPerks)"):
		return true
	_fresh(0, {&"armor": 4, &"servo": 3, &"pneumo": 2, &"series": 1, &"feed": 2, &"trail": 1, &"reorder": 1})
	await _setup(18080, {&"meta/enabled": 0.0})
	check_near(_max_armor(), 0.0, "§8м meta/enabled 0: no armour")
	check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL, "§8м meta/enabled 0: the interval 0.28")
	check_near(Tuning.f(&"strike/uncharged_cooldown", 0.0), 1.2, "§8м meta/enabled 0: the uncharged pause 1.2")
	check_near(Tuning.f(&"fists/finisher_arc_deg", 0.0), ARC, "§8м meta/enabled 0: the third punch 110°")
	await finish()
	_fresh(0, {&"armor": 4, &"servo": 3, &"pneumo": 2, &"series": 1})
	await _setup(18081)
	check_near(_max_armor(), 45.0, "control: «Броня» 4 laid: 45")
	check_near(Tuning.f(&"strike/uncharged_cooldown", 0.0), 0.8, "control: «Пневмоудар» 2 laid")
	_perks().call(&"reset")
	await _lay()
	check_near(_max_armor(), 0.0, "§8м the reset: no armour")
	check_near(Tuning.f(&"fists/interval", 0.0), INTERVAL, "§8м the reset: the interval 0.28")
	check_near(Tuning.f(&"strike/uncharged_cooldown", 0.0), 1.2, "§8м the reset: the uncharged pause 1.2")
	check_near(Tuning.f(&"fists/finisher_arc_deg", 0.0), ARC, "§8м the reset: the third punch 110°")
	await finish()
	_gone()
	return true


# --- 5: «Подпитка» -------------------------------------------------------------------------

## An enemy down: a creep spawned and killed.
func _down(scene: PackedScene = null) -> void:
	var enemy: Enemy = _placed(scene, _ahead(3.0, 90.0)) if scene != null else spawn(&"creep", _ahead(3.0, 90.0))
	await physics_frames(2)
	kill(enemy)
	await physics_frames(2)


## 5: every 15th enemy down a run heals 3 a step (6 at two), not past the most, the health
## only; a phantom of psychosis not counted (not a resident); meta/enabled 0 none.
func test_feed_every_15th_enemy() -> bool:
	if not awaits_in(DIRECTOR_PATH, FEED, "rules 8m.5: «Подпитка» (game-developer's RunDirector)"):
		return true
	_fresh(0, {&"feed": 1, &"armor": 1})
	await _setup(18090)
	await _refill()
	var max_hp := player.health.max_hp
	player.health.hp = max_hp - 20.0
	var source := await _enemy(&"creep", _ahead(4.0, 180.0))
	await _blow(5.0, source)
	check_near(_armor(), 10.0, "control: the armour 10")
	var counted := int(director.call(&"feed_kills"))
	var heals := healed.size()
	for i in FEED_KILLS - 1:
		await _down()
	check_eq(int(director.call(&"feed_kills")) - counted, FEED_KILLS - 1, "control: 14 down counted")
	check_eq(healed.size(), heals, "§8м.5 14 down: no heal")
	await _down(Phantom.scene(false))
	check_eq(int(director.call(&"feed_kills")) - counted, FEED_KILLS - 1, "§8м.5 a phantom of psychosis not counted (not a resident, f8c3991)")
	check_eq(healed.size(), heals, "§8м.5 so no heal for it")
	await _down()
	check_eq(Array(healed.slice(heals)), [FEED_HEAL], "§8м.5 the 15th: +3 (Events.player_healed)")
	check_near(player.health.hp, max_hp - 20.0 + FEED_HEAL, "§8м.5 the health +3")
	check_near(_armor(), 10.0, "§8м.2 the heal of «Подпитка» to the health only")
	MetaStore.set_steps(&"feed", 2)
	await _lay()
	player.health.hp = max_hp - 10.0
	heals = healed.size()
	for i in FEED_KILLS:
		await _down()
	check_eq(Array(healed.slice(heals)), [2.0 * FEED_HEAL], "§8м.5 «Подпитка» 2: the 30th +6")
	check_near(player.health.hp, max_hp - 10.0 + 2.0 * FEED_HEAL, "§8м.5 the health +6")
	player.health.hp = max_hp - 2.0
	heals = healed.size()
	for i in FEED_KILLS:
		await _down()
	check_eq(Array(healed.slice(heals)), [2.0], "§8м.5 the 45th: +6, not past the most - 2 healed")
	check_near(player.health.hp, max_hp, "§8м.5 the health at its most")
	kill(source)
	await finish()
	_fresh(0, {&"feed": 2})
	await _setup(18091, {&"meta/enabled": 0.0})
	player.health.hp = player.health.max_hp - 20.0
	heals = healed.size()
	for i in FEED_KILLS:
		await _down()
	check_eq(healed.size(), heals, "§8м.5 meta/enabled 0: the 15th heals nothing")
	await finish()
	_gone()
	return true


# --- 2, 5, 8: a tier walked -----------------------------------------------------------------

## The open door on to the next room: at a fork `prefer`'s path when it is offered.
func _next_door(prefer: StringName = &"") -> Door:
	var ways: Array[Door] = []
	for door in arena.get_doors():
		if door.is_open() and [Door.KIND_STAIRS, Door.KIND_VENT, Door.KIND_FLATS].has(door.kind):
			ways.append(door)
	for door in ways:
		if door.kind == prefer:
			return door
	if not ways.is_empty():
		return ways[0]
	for kind: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_REST]:
		var door := door_of(kind)
		if door != null:
			return door
	return null


## 2, 5, 8: a tier walked to the boss with «Броня» 1, «Подпитка», «Кулаки» 3, «Сервопривод» 3,
## «Карепин» and «Палов» twice in the run: in every room the armour dented, in the next
## one full at its start - a fighting room, a rest, the rest before the boss, the boss;
## «Подпитка» counts every enemy down through the rooms; the boss's door writes the run's
## multiplier (1.30, 1.44, 1.87), the meta's (1.20, 1.18, 1.42) and all (1.50, 1.70, 2.55).
func test_a_tier_walked_the_armour_full_in_every_room_and_the_boss_s_door() -> bool:
	if not awaits_in(HEALTH_PATH, ARMOR, "rules 8m.2: the armour in every room (game-developer's RunDirector)"):
		return true
	_fresh(0, {&"armor": 1, &"feed": 1, &"fists": 3, &"servo": 3})
	await start_main(18100, WALK)
	no_hit_stop()
	await physics_frames(3)
	for id: StringName in [&"karepin", &"karepin", &"reflex", &"reflex"]:
		director.grant_upgrade(id)
	var types: Array[String] = []
	var down := 0
	var feed := code_holds(FEED)
	for step in 30:
		var type := String(director.call(&"room_type"))
		types.append(type)
		check_near(_armor(), 15.0, "§8м.2 room %s (%s): the armour full at its start" % [room_label(), type])
		if type == "boss":
			break
		if director.state == RunDirector.State.FIGHT:
			var before := deaths.size()
			await clear_room(120.0)
			down += deaths.size() - before
			await physics_frames(5)
		if feed:
			check_eq(int(director.call(&"feed_kills")), down, "§8м.5 «Подпитка» counts through the rooms: %d down by %s" % [down, room_label()])
		await _blow(5.0)
		check_near(_armor(), 10.0, "control: the armour dented in %s" % room_label())
		await game_seconds(0.3)
		var door := _next_door()
		if door == null or not await walk_through(door.kind, 3.0):
			break
		await physics_frames(3)
	check(types.has("rest"), "control: the walk met a rest: %s" % [types])
	check(types.size() >= 2 and types[-1] == "boss" and types[-2] == "rest_boss", "control: the walk ended at the boss through the rest before her: %s" % [types])
	if code_holds(BOSS_DOOR):
		var tier: Dictionary = (main.get(&"run_log") as RunLog).snapshot().get("tier", {})
		var run_factors: Dictionary = tier.get("fists_at_boss", {})
		var meta_factors: Dictionary = tier.get("fists_at_boss_meta", {})
		var all: Dictionary = tier.get("fists_at_boss_all", {})
		var run_damage := 1.0 + 2.0 * KAREPIN
		var run_tempo := PALOV * PALOV
		var meta_damage := 1.0 + FISTS_3
		var meta_tempo := 1.0 + 3.0 * SERVO
		_factors(run_factors, run_damage, run_tempo, "§8м.8 the run's: «Карепин» x2 1.30, «Палов» x2 1.44")
		_factors(meta_factors, meta_damage, meta_tempo, "§8м.8 the meta's: «Кулаки» 3 1.20, «Сервопривод» 3 1.18")
		_factors(all, 1.0 + FISTS_3 + 2.0 * KAREPIN, meta_tempo * run_tempo, "§8м.8 all: 1.50 x 1.70 = 2.55 (35 -> 89, 7d3e70d)")
	else:
		pending("rules 8m.8: the boss's door's three multipliers - awaits `%s` in RunLog" % BOSS_DOOR)
	await finish()
	_gone()
	return true


func _factors(got: Dictionary, damage: float, tempo: float, label: String) -> void:
	check(not got.is_empty(), "%s: written" % label)
	check_near(float(got.get("damage", 0.0)), damage, "%s - damage %.2f" % [label, damage], 0.011)
	check_near(float(got.get("tempo", 0.0)), tempo, "%s - tempo %.3f" % [label, tempo], 0.011)
	check_near(float(got.get("product", 0.0)), damage * tempo, "%s - product %.3f" % [label, damage * tempo], 0.011)


## 2 (§8л.12): the vents' task «Пройди вентиляцию без урона» - damage to the armour is damage:
## a blow all in the armour in the run's first segment of the vents and the task stays
## undone; the next segment clean of it, done (a task once done is done for good, hence
## the blow in the first).
func test_the_vents_task_failed_by_the_armour() -> bool:
	if not awaits_in(TASKS_PATH, VENT, "rules 8m.2: the vents' task and the armour (game-developer's TeacherTasks)"):
		return true
	_fresh(0, {&"armor": 1, &"notebook": 2})
	for id: StringName in [&"lesson_armor", &"lesson_cursed", &"lesson_psy40"]:
		MetaStore.add_task_done(id)
	var done: Array[StringName] = []
	var on_done := func(id: StringName, _text: String) -> void: done.append(id)
	Events.connect(&"teacher_task_done", on_done)
	await start_main(18110, WALK)
	no_hit_stop()
	await physics_frames(3)
	var active: Array = load(TASKS_PATH).call(&"active_ids")
	check(active.has(&"drill_vent"), "control: the vents' task active: %s" % [active])
	# Each segment of the vents walked: [dented in it, the task done when it ended]. The run
	# may open on the vents' path (seed 18110 does): the first segment is judged too.
	var judged: Array = []
	var in_vent: bool = director.run.path == TierPlan.VENT
	var dented := false
	var paths := [Door.KIND_STAIRS, Door.KIND_VENT, Door.KIND_FLATS]
	for step in 40:
		var type := String(director.call(&"room_type"))
		if type == "boss":
			break
		var fight := director.state == RunDirector.State.FIGHT
		if in_vent and judged.is_empty() and not dented and fight:
			await _blow(5.0)
			check_near(_armor(), 10.0, "control: a blow all in the armour in the vents (%s)" % room_label())
			check_near(player.health.hp, player.health.max_hp, "control: the health untouched by it")
			dented = true
		if fight:
			await clear_room(120.0)
			await physics_frames(5)
		var door := _next_door(Door.KIND_VENT)
		if door == null:
			break
		var fork := paths.has(door.kind)
		if fork or type == "rest_boss":
			# A segment ends here: the vents' one is judged.
			if in_vent:
				judged.append([dented and judged.is_empty(), done.has(&"drill_vent")])
			in_vent = fork and door.kind == Door.KIND_VENT
		if not await walk_through(door.kind, 3.0):
			break
		await physics_frames(3)
	check(not judged.is_empty() and bool(judged[0][0]), "control: a segment of the vents walked with a blow in the armour: %s" % [judged])
	if not judged.is_empty():
		check(not bool(judged[0][1]), "§8м.2 a blow all in the armour in the vents: the task undone, the armour's damage is damage")
	if judged.size() >= 2:
		check(bool(judged[1][1]), "control: the next segment of the vents clean - the task done")
	else:
		pending("control: no second segment of the vents on seed 18110 (%s)" % [judged])
	Events.disconnect(&"teacher_task_done", on_done)
	await finish()
	_gone()
	return true


# --- 4: «Шлейф» ----------------------------------------------------------------------------

func _trail() -> Node:
	return director.call(&"trail") as Node


func _strips() -> Array:
	var trail := _trail()
	return trail.call(&"strips") if trail != null else []


## A dash along +X from the centre; the game time it ended.
func _dash() -> float:
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(1)
	await tap(&"dash")
	var until := clock.now + 0.5
	while player.is_dashing() and clock.now < until:
		await physics_frames(1)
	return clock.now


## 4: a dash leaves a teal strip 1.2 m wide along its way for 1 s; an enemy on it is half as
## fast for 1.5 s, not renewed though it stands on the strip while it lives; 2 s after
## that no new strip takes it; one 1.6 m off the way, an elite and the boss never; one that
## steps on the strip 0.7 s after the dash slowed, 1.2 s after not; each charge its strip.
func test_the_trail_slows_by_half_for_1_5_s() -> bool:
	if not awaits_text(TRAIL, "rules 8m.4: «Шлейф» (game-developer2's MetaTrail)"):
		return true
	_fresh(0, {&"trail": 1})
	await _setup(18120, {&"player/dash_charges": 2.0})
	var on_way := await _enemy(&"creep", _ahead(1.75))
	var aside := await _enemy(&"creep", _ahead(1.75) + Vector3.BACK * 1.6)
	var elite := await _enemy(&"creep", _ahead(1.0) + Vector3.FORWARD * 0.2, true)
	var late := await _enemy(&"creep", _ahead(4.0, 180.0))
	var later := await _enemy(&"creep", _ahead(4.0, 140.0))
	check(bool(elite.get(&"is_elite")), "control: an elite creep")
	var ended := await _dash()
	await physics_frames(1)
	check_eq(_strips().size(), 1, "§8м.4 the dash left a strip")
	if not _strips().is_empty():
		var strip: Node = _strips()[0]
		check_near(float(strip.get(&"width")), TRAIL_WIDTH, "§8м.4 its width 1.2 m")
		check_near(float(strip.get(&"life")), TRAIL_LIFE, "§8м.4 it lives 1 s")
		var colour: Color = (strip.get(&"material_override") as StandardMaterial3D).albedo_color
		check(Color(colour, 1.0).is_equal_approx(Color(Palette.HERO, 1.0)), "§8м.4 teal, the hero's trace (§8г.15): %s" % colour)
	check(on_way.is_slowed() and is_equal_approx(on_way.pace(), TRAIL_SLOW), "§8м.4 the enemy on the way half as fast: %.2f" % on_way.pace())
	check(not aside.is_slowed(), "§8м.4 one 1.6 m off the way: not (0.6 + its body 0.4)")
	check(not elite.is_slowed(), "§8м.4 no elite (f8c3991)")
	await game_seconds(0.7 - (clock.now - ended))
	late.global_position = _ahead(1.2)
	await physics_frames(3)
	check(late.is_slowed(), "§8м.4 one that steps on the strip 0.7 s after the dash: slowed")
	await game_seconds(1.2 - (clock.now - ended))
	later.global_position = _ahead(2.4)
	await physics_frames(3)
	check(not later.is_slowed(), "§8м.4 1.2 s after: the strip gone, not slowed")
	check(_strips().is_empty(), "§8м.4 the strip gone after 1 s")
	await game_seconds(1.25 - (clock.now - ended))
	check(on_way.is_slowed(), "§8м.4 1.25 s after the dash still slowed")
	await game_seconds(1.6 - (clock.now - ended))
	check(not on_way.is_slowed(), "§8м.4 1.6 s after: free - the strip it stood on did not renew it (f8c3991)")
	var trail := _trail()
	var free_in := float(trail.call(&"free_in", on_way)) if trail != null else -1.0
	check(free_in > TRAIL_IMMUNE - 0.4 and free_in <= TRAIL_IMMUNE + 0.001, "§8м.4 2 s from the slow's end no new strip takes it: %.2f left" % free_in)
	await game_seconds(0.4)
	on_way.global_position = _ahead(1.75)
	await _dash()
	await physics_frames(2)
	check(not on_way.is_slowed(), "§8м.4 a new strip within those 2 s: not slowed")
	await game_seconds(2.2)
	on_way.global_position = _ahead(1.75)
	await _dash()
	await physics_frames(2)
	check(on_way.is_slowed(), "§8м.4 after them a new strip slows it again")
	# Each charge its strip.
	await game_seconds(1.5)
	await _dash()
	await _dash()
	await physics_frames(1)
	check_eq(_strips().size(), 2, "§8м.4 two dashes, two strips")
	# No boss.
	var boss: Node = load("res://enemies/boss.tscn").instantiate()
	var slows: Variant = trail.call(&"slows", boss) if trail != null else true
	check(not bool(slows), "§8м.4 no boss (f8c3991)")
	boss.free()
	for enemy: Enemy in [on_way, aside, elite, late, later]:
		kill(enemy)
	await finish()
	_fresh(0, {&"trail": 1})
	await _setup(18121, {&"meta/enabled": 0.0})
	await _dash()
	await physics_frames(1)
	check(_strips().is_empty(), "§8м meta/enabled 0: no strip")
	await finish()
	_gone()
	return true
