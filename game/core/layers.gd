## 3D physics layer bits. Names match [layer_names] in project.godot.
class_name Layers
extends RefCounted

const WORLD := 1 << 0
const PLAYER_BODY := 1 << 1
const ENEMY_BODY := 1 << 2
const PLAYER_HURTBOX := 1 << 3
const ENEMY_HURTBOX := 1 << 4
const PICKUP := 1 << 5
## The edge of the lift shaft: always holds the player, an enemy only while it walks by itself.
const RAIL := 1 << 6
## The roof's edge where the parapet has a gap (§8ф.2): a wall for the hero alone, in a dash
## and a push too (he never falls off the house); enemies have it off their masks, so a flung
## one falls (§2.14).
const EDGE := 1 << 7

## Render layers (VisualInstance3D.layers, numbered from 1), the room's lights cull by them: the characters'
## (the floor spot paints layer 1 only, never a body) and the Host's copies' of the hero (rules §8яе.3).
const RENDER_CHARACTER := 2
const RENDER_COPY := 3
