class_name MatchLauncher
extends Node
## Test tool, until there is a menu: opens or joins a match with what comes after "--" in
## the command line.
##   --host           opens a match
##   --join=ADDRESS   joins one
##   --lag=MS         what this PC sends takes this long to arrive
##   --bot            the player of this PC pulls the heavy crate by itself

## Reloading the room must not join again.
static var _done := false

@onready var _sync: RoomSync = owner.get_node("RoomSync")


func _ready() -> void:
	if _done or owner != get_tree().current_scene:
		return
	_done = true
	for argument in OS.get_cmdline_user_args():
		var value := argument.get_slice("=", 1)
		match argument.get_slice("=", 0):
			"--host":
				_report(_sync.host())
				get_window().title = "friendslop: anfitrião"
			"--join":
				_report(_sync.join(value))
				get_window().title = "friendslop: convidado"
			"--lag":
				_sync.outbox.lag = roundi(value.to_float() * Engine.physics_ticks_per_second / 1000)
			"--bot":
				_sync.joined.connect(_start_bot)


func _report(error: Error) -> void:
	if error != OK:
		push_error("Could not start the match: %s" % error_string(error))


func _start_bot() -> void:
	owner.add_child.call_deferred(
		PullBot.new(owner.get_node("Player"), owner.get_node("Props/HeavyCrate"))
	)
