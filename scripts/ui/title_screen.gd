extends Control

## ECLIPSE: Echoes of the Forgotten
## Milestone 6: Title Screen
## Entry point for New Game, Continue from save, Settings, and Quit.

const FIRST_ROOM_PATH: String = "res://scenes/levels/forgotten_entrance.tscn"

@onready var _new_game_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/NewGameButton
@onready var _continue_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/ContinueButton
@onready var _settings_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/SettingsButton
@onready var _quit_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/QuitButton


func _ready() -> void:
	_new_game_btn.pressed.connect(_on_new_game)
	_continue_btn.pressed.connect(_on_continue)
	_settings_btn.pressed.connect(_on_settings)
	_quit_btn.pressed.connect(_on_quit)

	var has_save := FileAccess.file_exists("user://save_slot_1.res")
	_continue_btn.disabled = not has_save

	if has_save:
		_continue_btn.grab_focus()
	else:
		_new_game_btn.grab_focus()


func _on_new_game() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		if am.has_method("play_sfx"):
			am.play_sfx("ui_click")
		if am.has_method("play_bgm"):
			am.play_bgm("bgm_horror")

	var gm := get_node_or_null("/root/GameManager")
	if gm:
		var pd_script := load("res://scripts/core/player_data.gd")
		if pd_script:
			gm.player_data = pd_script.new()
		if gm.has_method("change_room"):
			gm.change_room(FIRST_ROOM_PATH, "Bench_Entrance", Vector2.ZERO, false, false)
			return

	get_tree().change_scene_to_file(FIRST_ROOM_PATH)


func _on_continue() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		if am.has_method("play_sfx"):
			am.play_sfx("ui_click")
		if am.has_method("play_bgm"):
			am.play_bgm("bgm_horror")

	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("load_game"):
		gm.load_game()
		var room_path: String = gm.player_data.respawn_room_path if gm.player_data else FIRST_ROOM_PATH
		var gate_id: String = gm.player_data.respawn_gate_id if gm.player_data else "Bench_Entrance"
		gm.change_room(room_path, gate_id, Vector2.ZERO, false, false)
		return

	get_tree().change_scene_to_file(FIRST_ROOM_PATH)


func _on_settings() -> void:
	var pm := get_node_or_null("/root/PauseMenu")
	if pm and pm.has_method("open_pause"):
		pm.open_pause()


func _on_quit() -> void:
	get_tree().quit()
