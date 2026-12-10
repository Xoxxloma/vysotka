## The wave's entry (game-developer2's find on build task-34): the spot under a
## body - one pair of pictures a colour (CharacterVisual._spot_textures), not two
## made and sent to the card for each body as it steps in.
extends TestCase


func test_the_spot_pictures_shared() -> bool:
	var red := CharacterVisual._spot_texture(CharacterVisual.SPOT_COLOR_ENEMY)
	check(red != null and red == CharacterVisual._spot_texture(CharacterVisual.SPOT_COLOR_ENEMY), "one picture a colour, every body's")
	check(red != CharacterVisual._spot_texture(CharacterVisual.SPOT_COLOR_ENEMY, true), "its glow its own")
	check(red != CharacterVisual._spot_texture(CharacterVisual.SPOT_COLOR_ELITE), "another colour its own")
	return true
