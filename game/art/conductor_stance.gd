## The Conductor's standing poses, each a clip of one still pose: a maestro stands straight on both feet, his hands
## alone move. No clip of a living man's idle: its weight goes from leg to leg, and with the hips pinned (the project's
## clips are) the feet skate under him. The poses are his own rest, some bones turned.
## No class_name: preload("res://art/conductor_stance.gd").
extends RefCounted

const STAND := "stand"
const DROOP := "droop"
## As he leaps and as he lands: his knees deep, his weight low.
const CROUCH := "crouch"
## Caught in the fallen chandelier: a long lunge into it.
const CAUGHT := "caught"
## Clip -> bone -> degrees off its rest (MixamoClip.still). The lean of his back is conductor_arms.gd's.
const POSES: Dictionary[String, Dictionary] = {
	STAND: {},
	DROOP: {
		"LeftUpLeg": Vector3(-13.0, 0.0, 0.0), "LeftLeg": Vector3(26.0, 0.0, 0.0), "LeftFoot": Vector3(-13.0, 0.0, 0.0),
		"RightUpLeg": Vector3(-13.0, 0.0, 0.0), "RightLeg": Vector3(26.0, 0.0, 0.0), "RightFoot": Vector3(-13.0, 0.0, 0.0),
		"Neck": Vector3(16.0, 0.0, 0.0), "Head": Vector3(20.0, 0.0, 0.0),
	},
	CROUCH: {
		"LeftUpLeg": Vector3(-62.0, 0.0, -14.0), "LeftLeg": Vector3(96.0, 0.0, 0.0), "LeftFoot": Vector3(-34.0, 0.0, 14.0),
		"RightUpLeg": Vector3(-38.0, 0.0, 14.0), "RightLeg": Vector3(82.0, 0.0, 0.0), "RightFoot": Vector3(-44.0, 0.0, -14.0),
	},
	CAUGHT: {
		"LeftUpLeg": Vector3(-68.0, 0.0, -6.0), "LeftLeg": Vector3(66.0, 0.0, 0.0), "LeftFoot": Vector3(2.0, 0.0, 6.0),
		"RightUpLeg": Vector3(34.0, 0.0, 6.0), "RightLeg": Vector3(20.0, 0.0, 0.0), "RightFoot": Vector3(-22.0, 0.0, -6.0),
	},
}


## The clip of `stance` for `skeleton`, `to_model` its space in the model's, its tracks named through `to_skeleton`.
static func clip_of(stance: String, skeleton: Skeleton3D, to_model: Transform3D, to_skeleton: NodePath) -> Animation:
	var turned: Dictionary[String, Vector3] = {}
	turned.assign(POSES[stance])
	return MixamoClip.still(skeleton, to_model, to_skeleton, turned)
