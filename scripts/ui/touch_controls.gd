class_name TouchControls
extends CanvasLayer
## On-screen driving controls for phones and tablets. Every button simulates the same InputMap
## action the keyboard and gamepad use, so the car, cameras and UI need no special cases.
## The layer sits below the UI (10) and is only shown while driving.

const UIApi := preload("res://scripts/ui/ui_api.gd")

const BTN := 84.0
const GAP := 10.0
const ACTIONS: Array[StringName] = [
	&"steer_left", &"steer_right", &"throttle", &"brake",
	&"handbrake", &"camera_next", &"reset_car", &"pause",
]
const LABELS: Array[String] = ["◀", "▶", "GAS", "BRAKE", "HB", "CAM", "RST", "II"]

var _root: Control
var _buttons: Dictionary = {}


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _touch_device():
		visible = false
		return
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	for i in ACTIONS.size():
		_make_button(ACTIONS[i], LABELS[i])
	_layout()
	var game := UIApi.game()
	game.state_changed.connect(_on_state)
	game.paused_changed.connect(_on_paused)
	get_viewport().size_changed.connect(_layout)
	_refresh()


static func _touch_device() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


func _make_button(action: StringName, text: String) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var base := StyleBoxFlat.new()
	base.bg_color = Color(0.10, 0.11, 0.14, 0.46)
	base.border_color = Color(0.98, 0.94, 0.86, 0.55)
	base.set_border_width_all(2)
	base.set_corner_radius_all(40)
	base.content_margin_left = 0.0
	base.content_margin_right = 0.0
	base.content_margin_top = 0.0
	base.content_margin_bottom = 0.0
	var down := base.duplicate() as StyleBoxFlat
	down.bg_color = Color(0.98, 0.78, 0.32, 0.68)
	down.border_color = Color(1.0, 0.92, 0.72, 0.9)
	for style_name in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(style_name, base)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_font_size_override("font_size", 15)
	b.button_down.connect(_press.bind(action))
	b.button_up.connect(_release.bind(action))
	_root.add_child(b)
	_buttons[action] = b


func _press(action: StringName) -> void:
	Input.action_press(action, 1.0)


func _release(action: StringName) -> void:
	Input.action_release(action)


func _on_state(_new_state: int, _old_state: int) -> void:
	_refresh()


func _on_paused(_paused: bool) -> void:
	_refresh()


func _refresh() -> void:
	if _root == null:
		return
	var game := UIApi.game()
	var s := int(game.state)
	var driving := s == UIApi.state("RACING") or s == UIApi.state("FREE_ROAM") \
			or s == UIApi.state("LIAISON") or s == UIApi.state("COUNTDOWN")
	_root.visible = driving and not bool(game.paused)
	# A state change can hide a button while the finger is still down: never leave a pedal stuck.
	if not _root.visible:
		for a in ACTIONS:
			_release(a)


func _layout() -> void:
	if _root == null:
		return
	var view := get_viewport_rect().size
	var safe := Rect2i()
	if DisplayServer.has_method("get_display_safe_area"):
		safe = DisplayServer.get_display_safe_area()
	var left := float(safe.position.x)
	var top := float(safe.position.y)
	var right := maxf(0.0, view.x - float(safe.position.x + safe.size.x))
	var bottom := maxf(0.0, view.y - float(safe.position.y + safe.size.y))
	var k := clampf(minf(view.x / 1280.0, view.y / 720.0), 0.7, 1.2)
	var s := BTN * k
	var gap := GAP * k
	var pad := 18.0 * k
	var base_y := view.y - bottom - pad - s

	_place(&"steer_left", Vector2(left + pad, base_y), s)
	_place(&"steer_right", Vector2(left + pad + s + gap, base_y), s)
	_place(&"throttle", Vector2(view.x - right - pad - s, base_y), s)
	_place(&"brake", Vector2(view.x - right - pad - 2.0 * s - gap, base_y), s)

	var small := s * 0.68
	_place(&"handbrake", Vector2(left + pad + (s - small) * 0.5, base_y - small - gap), small)
	_place(&"camera_next", Vector2(view.x - right - pad - small, base_y - small - gap), small)
	_place(&"reset_car", Vector2(view.x - right - pad - 2.0 * small - gap, base_y - small - gap), small)
	_place(&"pause", Vector2(view.x * 0.5 - small * 0.5, top + pad), small)


func _place(action: StringName, pos: Vector2, s: float) -> void:
	var b: Button = _buttons.get(action) as Button
	if b == null:
		return
	b.custom_minimum_size = Vector2(s, s)
	b.size = Vector2(s, s)
	b.position = pos
