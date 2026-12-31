## The drum's shots as a screen draws them (DrumLive.stock): how many it holds at the most, how many are ready and how
## far the next ones are charged. The drum's own shot and the spare ones (§8яс.11) stand in one row: the ready ones,
## the one charging, and the spare one that waits half charged while the drum's own recharges.
## No class_name: DrumLive.STOCK.
extends RefCounted

var most: int = 1
var ready: int = 0
## The share of the first shot not ready, 0..1.
var fill: float = 0.0
## The share of the one after it: it stands till the drum's own is ready.
var held: float = 0.0


## The spare shots put to the drum's own: `spare_most` places, `spare` of them ready, the next one `share` charged.
func add_spares(spare_most: int, spare: int, share: float) -> void:
	if ready > 0:
		fill = share
	else:
		held = share
	most += spare_most
	ready += spare
