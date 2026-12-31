extends Node
## The first scene of the game: only opens the title screen, behind the loading screen.


func _ready() -> void:
	LoadingScreen.open(get_tree(), Session.TITLE_SCREEN)
