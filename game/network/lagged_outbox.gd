class_name LaggedOutbox
extends RefCounted
## Test tool: holds what this PC sends for a while, to feel on a single PC what the game is
## like through the internet. With no lag, everything goes at once.

## The fast messages also vary by up to this part of the lag, like in the real internet.
const JITTER := 0.25


class Message:
	var due: int
	var send: Callable


## One way, in physics ticks.
var lag := 0
var _tick := 0
var _messages: Array[Message] = []


## [param in_order] is for the messages that must not pass ahead of each other.
func post(send: Callable, in_order: bool) -> void:
	if lag == 0:
		send.call()
		return
	var message := Message.new()
	message.due = _tick + lag + (0 if in_order else randi_range(0, ceili(lag * JITTER)))
	message.send = send
	_messages.append(message)


func step() -> void:
	_tick += 1
	var waiting: Array[Message] = []
	for message in _messages:
		if message.due <= _tick:
			message.send.call()
		else:
			waiting.append(message)
	_messages = waiting


func clear() -> void:
	_messages.clear()
