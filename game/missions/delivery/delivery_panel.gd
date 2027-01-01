class_name DeliveryPanel
extends CanvasLayer
## Asks each player to confirm the [ClientDelivery], wherever they are and over any window
## (EN2-A, EN3-A), and tells why it was canceled.

## For how long, in seconds, the reason stays on the screen.
const NOTICE_TIME := 4.0

var _notice_left := 0.0

@onready var _title: Label = $Panel/Rows/Title
@onready var _text: Label = $Panel/Rows/Text
@onready var _count: Label = $Panel/Rows/Count
@onready var _keys: Control = $Panel/Rows/Keys
@onready var _confirm_tip: Control = $Panel/Rows/Keys/Confirm
@onready var _delivery: ClientDelivery = owner.get_node("ClientDelivery")
@onready var _room_sync: RoomSync = owner.get_node("RoomSync")


func _ready() -> void:
	visible = false
	_delivery.canceled.connect(_show_reason)


func _process(delta: float) -> void:
	_notice_left = maxf(_notice_left - delta, 0.0)
	visible = _delivery.is_asking or _notice_left > 0.0
	_count.visible = _delivery.is_asking
	_keys.visible = _delivery.is_asking
	if not _delivery.is_asking:
		return
	_notice_left = 0.0
	var has_confirmed := _delivery.has_confirmed()
	_confirm_tip.visible = not has_confirmed
	_title.text = "Enviar ao cliente?"
	_text.text = "Esperando os outros…" if has_confirmed else "A chance é uma só!"
	# Alone, before any connection, there are no names.
	var players := maxi(_room_sync.names.size(), 1)
	_count.text = (
		"%d de %d confirmaram · %d s"
		% [_delivery.votes.size(), players, ceili(_delivery.time_left)]
	)


## Comes after the player in the tree, so it gets the keys first.
func _unhandled_input(event: InputEvent) -> void:
	if not _delivery.is_asking:
		return
	for action: StringName in [&"confirm_delivery", &"refuse_delivery"]:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			_delivery.answer(action == &"confirm_delivery")


func _show_reason(reason: ClientDelivery.Reason, who: int) -> void:
	_notice_left = NOTICE_TIME
	_title.text = "Envio cancelado"
	match reason:
		ClientDelivery.Reason.REFUSED:
			_text.text = "%s recusou." % _room_sync.names.get(who, "Alguém")
		ClientDelivery.Reason.TIME_OVER:
			_text.text = "Nem todos confirmaram a tempo."
		ClientDelivery.Reason.CHANGED:
			_text.text = "Alguém mudou as cenas."
