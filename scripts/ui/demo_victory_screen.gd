extends CanvasLayer

## ECLIPSE: Echoes of the Forgotten
## Milestone 6: Demo Victory & Summary Overlay

signal victory_closed()

const TITLE_SCENE_PATH: String = "res://scenes/ui/title_screen.tscn"

@onready var _stats_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/StatsLabel
@onready var _continue_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/ContinueButton
@onready var _title_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/TitleButton
@onready var _quit_btn: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Buttons/QuitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 115
	visible = false

	_continue_btn.pressed.connect(close_victory)
	_title_btn.pressed.connect(_on_return_to_title)
	_quit_btn.pressed.connect(_on_quit)


func show_victory() -> void:
	visible = true
	var tree := get_tree()
	if tree:
		tree.paused = true
	_populate_stats()
	_continue_btn.grab_focus()


func close_victory() -> void:
	visible = false
	var tree := get_tree()
	if tree:
		tree.paused = false
	victory_closed.emit()


func _populate_stats() -> void:
	var rooms_count := 0
	var shards := 0
	var relics := 0
	if is_inside_tree():
		var gm := get_node_or_null("/root/GameManager")
		if gm and "player_data" in gm and gm.player_data:
			rooms_count = gm.player_data.visited_rooms.size()
			shards = gm.player_data.currency
			relics = gm.player_data.collected_items.size()
	if _stats_label:
		_stats_label.text = "Rooms Discovered: %d / 4  |  Stygian Shards: %d  |  Items/Relics: %d" % [
			rooms_count, shards, relics
		]


func _on_return_to_title() -> void:
	close_victory()
	get_tree().change_scene_to_file(TITLE_SCENE_PATH)


func _on_quit() -> void:
	var tree := get_tree()
	if tree:
		tree.paused = false
		tree.quit()
