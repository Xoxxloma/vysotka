## The dress of tier 2's places, the workshops (TierDress; docs/levels/tier2.md, rules §8с, §8ял.9): their floor kept
## in order, the flats' cut the store's bays, the lifts' loads the workshops', the kits' overlays, no collapse fence.
## No class_name: TierDef.WORKS_DRESS.
extends TierDress

## A workshop's place - not the ventilation's (its own rules: no railings, RoomLayout.railings false).
func floor_in_order(layout: RoomLayout) -> bool:
	return layout.railings and not Workshops.TUNNEL_FORMS.has(PlaceKit.form_of(layout.id))


## Rules §8с.13: the store's bays.
func cut_store() -> bool:
	return true


func lift_works() -> bool:
	return true


## Its trench has its steel edge and rails (EnvTargets), no fence.
func fences_collapse() -> bool:
	return false


func takes_overlays() -> bool:
	return true
