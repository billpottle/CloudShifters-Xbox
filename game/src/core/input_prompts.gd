extends Node

signal mode_changed(using_controller: bool)

const CONTROLLER_MOTION_THRESHOLD := 0.25
const MOUSE_MOTION_THRESHOLD := 2.0

var using_controller := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	using_controller = not Input.get_connected_joypads().is_empty()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _input(event: InputEvent) -> void:
	observe_event(event)


func observe_event(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		if event.pressed:
			set_controller_mode(true)
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) >= CONTROLLER_MOTION_THRESHOLD:
			set_controller_mode(true)
	elif event is InputEventKey:
		if event.pressed and not event.echo:
			set_controller_mode(false)
	elif event is InputEventMouseButton:
		if event.pressed:
			set_controller_mode(false)
	elif event is InputEventMouseMotion:
		if event.relative.length() >= MOUSE_MOTION_THRESHOLD:
			set_controller_mode(false)


func set_controller_mode(value: bool) -> void:
	if using_controller == value:
		return
	using_controller = value
	mode_changed.emit(using_controller)


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if connected:
		set_controller_mode(true)
	elif Input.get_connected_joypads().is_empty():
		set_controller_mode(false)
