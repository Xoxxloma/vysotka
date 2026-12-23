## The roof's gap into the light (§8х.10): an empty node in its middle the roof's choice finds by its name
## (RoofRoom.LIGHT_GAP_NODE). A room thing (RoomThings.ROOF_LIGHT_GAP) the roof lays; its entry empty.
extends RoomThing


func lay(_layout: RoomLayout, _entry: Dictionary) -> void:
	name = RoofRoom.LIGHT_GAP_NODE
	position = Vector3(RoofRoom.LIGHT_GAP.get_center().x, 0.0, RoofRoom.LIGHT_GAP.get_center().y)
