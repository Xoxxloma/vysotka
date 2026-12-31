## The story's live state in the tree as the shelter and the interface read it (§8яд.7, §8н.8): a film of the
## story on the screen, the summary plate open. StoryDirector (story/story_director.gd) is it and overrides both;
## the shelter's talk, the ally's menu and the fight cursor name this contract, not the director. The defaults are
## no film and no plate. No class_name: preload("res://core/story_live.gd").
extends Node

const SELF := preload("res://core/story_live.gd")


## A film of the story on the screen now (a comic, a scene, a death's decay, the credits).
func in_film() -> bool:
	return false


## The summary plate is open now.
func plate_open() -> bool:
	return false


## A film on the screen in `tree`: one of the story's, or one of Groups.FILMS; false with neither.
static func film_in(tree: SceneTree) -> bool:
	if tree != null and tree.get_node_count_in_group(Groups.FILMS) > 0:
		return true
	var live := _in(tree)
	return live != null and live.in_film()


## The summary plate open in `tree`; false with no story there.
static func plate_open_in(tree: SceneTree) -> bool:
	var live := _in(tree)
	return live != null and live.plate_open()


static func _in(tree: SceneTree) -> SELF:
	return tree.get_first_node_in_group(Groups.STORY_DIRECTOR) as SELF if tree != null else null
