class_name DebugOverlay
## Boot-progress overlay — visible on screen independent of 3D, shaders, cameras,
## physics or the transition layer. Remove before release.
extends CanvasLayer

var _label: Label
var _lines: PackedStringArray = []
static var _instance: Node = null


func _ready() -> void:
	_instance = self
	layer = 127  # above everything
	process_mode = Node.PROCESS_MODE_ALWAYS

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.72)
	bg.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bg.size = Vector2(820, 440)
	bg.position = Vector2(16, 16)
	add_child(bg)

	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_label.position = Vector2(24, 24)
	_label.size = Vector2(800, 420)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color(1, 1, 0.4))
	add_child(_label)

	log_line("DEBUG OVERLAY ACTIVE")
	log_line("OS: " + OS.get_name())
	log_line("Mobile: " + str(OS.has_feature("mobile")))
	log_line("Android: " + str(OS.has_feature("android")))
	log_line("Renderer: " + str(ProjectSettings.get_setting(
		"rendering/renderer/rendering_method", "unknown")))
	log_line("Renderer mobile: " + str(ProjectSettings.get_setting(
		"rendering/renderer/rendering_method.mobile", "not set")))
	log_line("Screen: " + str(DisplayServer.screen_get_size()))
	log_line("Window: " + str(DisplayServer.window_get_size()))
	log_line("Waiting for boot...")


static func log_line(text: String) -> void:
	if _instance == null:
		return
	var overlay := _instance as DebugOverlay
	if overlay == null or not is_instance_valid(overlay):
		return
	overlay._lines.append(text)
	if overlay._lines.size() > 12:
		overlay._lines.remove_at(0)
	overlay._label.text = "\n".join(overlay._lines)
	print("[DBG] ", text)
