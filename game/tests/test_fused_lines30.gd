## Rules §8як.9 with tasks 30.3 and 41 (the author, cadf11f: the fused static at
## his machine, no rails): where the fused stand - Workshops.fused_lines, the
## lines along the row of machines he grew into on its aisle side - and his spots
## on them (Workshops.fused_spots). dev2's diagnosis of the author's run (seed
## 891722): the kits along the walls had left no wall line a free 6 m, no spot
## in any room of the «Цех» and «Склад» paths; now every lathe hall and foundry
## lays a line and a spot. (Moved from test_fused_rail27 with the rails' end.)
extends TestCase


func test_the_workshops_lay_their_lines_and_one_fused_a_line() -> bool:
	var rooms := 0
	var spotted := 0
	var halls := {}
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_FLATS]:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			for mirrored: bool in [false, true]:
				for seed in 4:
					var layout := RoomTemplates.make(id, mirrored, null, seed)
					Workshops.lay(layout, 3, seed, false)
					var machines := Workshops.fused_machines(layout)
					if machines.is_empty():
						continue
					rooms += 1
					var label := "%s%s s%d" % [id, " mirrored" if mirrored else "", seed]
					var lines := Workshops.fused_lines(layout)
					check(lines.size() % 2 == 0 and lines.size() <= Workshops.FUSED_LINE_MOST * 2, "%s: 0-%d lines, by pairs" % [label, Workshops.FUSED_LINE_MOST])
					for index in range(0, lines.size(), 2):
						var from := lines[index]
						var to := lines[index + 1]
						check(from.distance_to(to) >= Workshops.FUSED_LINE_MIN - 0.01, "%s: a line %.1f m long" % [label, from.distance_to(to)])
						var along := true
						var fits := true
						var free_out := [0, 0]
						var out_way := (to - from).orthogonal().normalized()
						for step in 11:
							var at := from.lerp(to, step / 10.0)
							fits = fits and Workshops._line_fits(layout, at)
							var near := INF
							for rect in machines:
								near = minf(near, Assemblies.apart(Rect2(at, Vector2.ZERO), rect))
							along = along and near <= Workshops.FUSED_LINE_ALONG + 0.01
							for side in 2:
								for ahead in Workshops.FUSED_LINE_FRONT:
									if Workshops._bare_free(layout, at + out_way * (ahead if side == 0 else -ahead), 0.3):
										free_out[side] += 1
						check(fits, "%s: his floor free all along %s-%s" % [label, from, to])
						check(Geometry2D.get_closest_point_to_segment(layout.player_spawn, from, to).distance_to(layout.player_spawn) >= Workshops.FUSED_LINE_FROM_SPAWN - 0.01, "%s: the line off the hero's way in" % label)
						check(along, "%s: along his machines all along %s-%s" % [label, from, to])
						var share := float(maxi(free_out[0], free_out[1])) / (11.0 * Workshops.FUSED_LINE_FRONT.size())
						check(share >= Workshops.FUSED_LINE_FRONT_FREE - 0.1, "%s: on the aisle's side (its floor out free): %.2f" % [label, share])
						for proxy in MeatProxies.of(layout):
							var centre := layout.obstacles[proxy].get_center()
							check(Geometry2D.get_closest_point_to_segment(centre, from, to).distance_to(centre) >= Workshops.FUSED_CLEAR, "%s: no meat proxy on the line" % label)
					var rng := RandomNumberGenerator.new()
					rng.seed = seed
					var spots := Workshops.fused_spots(layout, 3, rng)
					check(spots.size() <= lines.size() / 2, "%s: one a line" % label)
					var taken := {}
					for spot in spots:
						check(spot.distance_to(layout.player_spawn) >= Workshops.FUSED_FROM_SPAWN, "%s: off the hero's way in" % label)
						var on := -1
						for index in range(0, lines.size(), 2):
							if Geometry2D.get_closest_point_to_segment(spot, lines[index], lines[index + 1]).distance_to(spot) < 0.05:
								on = index
						check(on >= 0 and not taken.has(on), "%s: each on a line of his own" % label)
						taken[on] = true
						for other in spots:
							check(other == spot or other.distance_to(spot) >= Workshops.FUSED_APART, "%s: apart" % label)
					spotted += spots.size()
					if id in [&"t2_lathe_hall", &"t2_foundry"]:
						check(not lines.is_empty() and not spots.is_empty(), "task 30.3 %s: a line and a spot (lines %s)" % [label, lines])
						halls[id] = true
	check(halls.size() == 2, "control: the lathe hall and the foundry seen: %s" % [halls.keys()])
	check(rooms >= 24 and spotted >= 24, "control: rooms with machines %d, fused on lines %d" % [rooms, spotted])
	return true
