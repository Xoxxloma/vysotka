## Task 71: the typist (tier 3's shooter; design.md §8ям, п. 5: a burst of letters
## from her typewriter, then a pause to change the ribbon) on her own model
## (assets/characters/typist: the typewriter on her belt, her right hand on its
## keys, the left holding the paper's frame). Her attack is the model's
## Typist_Typing (2 s: the keys and the carriage, a pause); a burst is attack() of
## its typing part, the aim a windup() to its first key. She runs on the boss
## trio's warden's run, her arms on the machine.
class_name TypistLook
extends Tier3Look

const TYPING_CLIP := "Typist_Typing"


func _run_path() -> String:
	return RUN_WARDEN


func _own_attack() -> String:
	return TYPING_CLIP
