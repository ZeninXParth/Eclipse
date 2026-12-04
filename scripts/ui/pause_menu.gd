extends CanvasLayer

## ECLIPSE: Echoes of the Forgotten
## Milestone 6: In-Game Pause & Settings Overlay (BUG-05)

signal pause_toggled(is_paused: bool)

var is_open: bool = false

@onready var _root_panel: PanelContainer = $CenterContainer/PanelContainer
@onready var _resume_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/ResumeButton
@onready var _bench_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/BenchButton
@onready var _fullscreen_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/FullscreenButton
@onready var _quit_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/QuitButton
@onready var _master_slider: HSlider = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AudioSliders/MasterRow/MasterSlider
@onready var _bgm_slider: HSlider = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AudioSliders/BGMRow/BGMSlider
@onready var _sfx_slider: HSlider = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/AudioSliders/SFXRow/SFXSlider


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110
	visible = false

	_resume_btn.pressed.connect(close_pause)
	_bench_btn.pressed.connect(_on_restart_at_bench)
	_fullscreen_btn.pressed.connect(_on_toggle_fullscreen)
	_quit_btn.pressed.connect(_on_quit)

	_master_slider.value_changed.connect(func(v: float): _set_volume("Master", v))
	_bgm_slider.value_changed.connect(func(v: float): _set_volume("BGM", v))
	_sfx_slider.value_changed.connect(func(v: float): _set_volume("SFX", v))

	_sync_sliders_from_buses()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var gm = get_node_or_null("/root/GameManager")
		if gm and "is_transitioning" in gm and gm.is_transitioning:
			return
		toggle_pause()
		get_viewport().set_input_as_handled()


func toggle_pause() -> void:
	if is_open:
		close_pause()
	else:
		open_pause()


func open_pause() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	_sync_sliders_from_buses()
	var tree := get_tree()
	if tree:
		tree.paused = true
	if _resume_btn:
		_resume_btn.grab_focus()
	pause_toggled.emit(true)


func close_pause() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	var tree := get_tree()
	if tree:
		tree.paused = false
	pause_toggled.emit(false)


func _sync_sliders_from_buses() -> void:
	if not is_inside_tree():
		return
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("get_bus_volume_linear"):
		_master_slider.set_value_no_signal(am.get_bus_volume_linear("Master"))
		_bgm_slider.set_value_no_signal(am.get_bus_volume_linear("BGM"))
		_sfx_slider.set_value_no_signal(am.get_bus_volume_linear("SFX"))


func _set_volume(bus_name: String, linear: float) -> void:
	if not is_inside_tree():
		return
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_bus_volume_linear"):
		am.set_bus_volume_linear(bus_name, linear)


func _on_restart_at_bench() -> void:
	close_pause()
	if not is_inside_tree():
		return
	var gm = get_node_or_null("/root/GameManager")
	if gm and gm.has_method("respawn_at_last_bench"):
		gm.respawn_at_last_bench()


func _on_toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		_fullscreen_btn.text = "Display: Windowed"
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_fullscreen_btn.text = "Display: Fullscreen"


func _on_quit() -> void:
	var tree := get_tree()
	if tree:
		tree.paused = false
		tree.quit()
