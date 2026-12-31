class_name OptionsBox
extends VBoxContainer
## What the player sets in the main menu and in the room (ME5-A): the volume, the voice in the
## clips and the full screen. Each change counts at once, and the game remembers it.

@onready var _volume: HSlider = $Volume/Bar
@onready var _voice: CheckButton = $Voice
@onready var _fullscreen: CheckButton = $Fullscreen


func _ready() -> void:
	_volume.value_changed.connect(_change_volume)
	_volume.drag_ended.connect(func(_changed: bool) -> void: Session.settings.save())
	_voice.toggled.connect(_change_voice)
	_fullscreen.toggled.connect(_change_fullscreen)


func refresh() -> void:
	_volume.set_value_no_signal(Session.settings.volume)
	_voice.set_pressed_no_signal(Session.settings.uses_microphone)
	_fullscreen.set_pressed_no_signal(Session.settings.is_fullscreen)


## Heard at once, because the game goes on behind the menu.
func _change_volume(volume: float) -> void:
	Session.settings.volume = volume
	Session.settings.apply_volume()


## Also in the middle of a recording: the microphone goes on or off at once.
func _change_voice(is_on: bool) -> void:
	Session.settings.uses_microphone = is_on
	Session.settings.save()


func _change_fullscreen(is_on: bool) -> void:
	Session.settings.is_fullscreen = is_on
	Session.settings.apply_fullscreen()
	Session.settings.save()
