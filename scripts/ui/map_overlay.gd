extends CanvasLayer

## ECLIPSE: Echoes of the Forgotten
## Milestone 6: Stylized Parchment Map Overlay
## Displays visited rooms, interconnections, benches, boss arena, and ability altars.

signal map_toggled(is_open: bool)

const ROOM_NODES := [
	{
		"id": "forgotten_entrance",
		"path": "res://scenes/levels/forgotten_entrance.tscn",
		"label": "Forgotten Entrance",
		"rect": Rect2(80, 170, 170, 80),
		"color": Color(0.24, 0.28, 0.38, 1.0),
		"tag": "Bench & Relic Vendor",
	},
	{
		"id": "sunken_archive",
		"path": "res://scenes/levels/sunken_archive.tscn",
		"label": "Sunken Archive",
		"rect": Rect2(300, 170, 190, 120),
		"color": Color(0.22, 0.25, 0.34, 1.0),
		"tag": "Enemies & Hazards",
	},
	{
		"id": "ancient_chamber",
		"path": "res://scenes/levels/ancient_chamber.tscn",
		"label": "Ancient Chamber",
		"rect": Rect2(540, 200, 180, 90),
		"color": Color(0.36, 0.16, 0.22, 1.0),
		"tag": "Boss: Archive Warden",
	},
	{
		"id": "celestial_sanctuary",
		"path": "res://scenes/levels/celestial_sanctuary.tscn",
		"label": "Celestial Sanctuary",
		"rect": Rect2(770, 160, 170, 100),
		"color": Color(0.26, 0.20, 0.40, 1.0),
		"tag": "Bench & Lunar Wings",
	},
]

const CONNECTIONS := [
	[Vector2(250, 210), Vector2(300, 210)],
	[Vector2(490, 240), Vector2(540, 240)],
	[Vector2(720, 235), Vector2(770, 210)],
]

var is_open: bool = false

@onready var _map_canvas: Control = $CenterContainer/ParchmentPanel/MarginContainer/VBoxContainer/MapCanvas
@onready var _status_label: Label = $CenterContainer/ParchmentPanel/MarginContainer/VBoxContainer/StatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 105
	visible = false
	if _map_canvas:
		_map_canvas.draw.connect(_on_map_canvas_draw)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		var pm := get_node_or_null("/root/PauseMenu") if is_inside_tree() else null
		if pm and "is_open" in pm and pm.is_open:
			return
		toggle_map()
		get_viewport().set_input_as_handled()


func toggle_map() -> void:
	if is_open:
		close_map()
	else:
		open_map()


func open_map() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	_refresh_map()
	map_toggled.emit(true)


func close_map() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	map_toggled.emit(false)


func _refresh_map() -> void:
	if _status_label:
		var visited := _get_visited_rooms()
		var shards := _get_currency()
		_status_label.text = "Rooms Discovered: %d / %d   |   Stygian Shards: %d   |   [M / Tab] Close" % [
			mini(visited.size(), ROOM_NODES.size()),
			ROOM_NODES.size(),
			shards,
		]
	if _map_canvas:
		_map_canvas.queue_redraw()


func _get_visited_rooms() -> Array:
	if not is_inside_tree():
		return []
	var gm = get_node_or_null("/root/GameManager")
	if gm and "player_data" in gm and gm.player_data:
		return gm.player_data.visited_rooms
	return []


func _get_currency() -> int:
	if not is_inside_tree():
		return 0
	var gm = get_node_or_null("/root/GameManager")
	if gm and "player_data" in gm and gm.player_data:
		return gm.player_data.currency
	return 0


func _get_current_room_path() -> String:
	if not is_inside_tree() or get_tree().current_scene == null:
		return ""
	return get_tree().current_scene.scene_file_path


func _on_map_canvas_draw() -> void:
	if _map_canvas == null:
		return
	var visited := _get_visited_rooms()
	var current_path := _get_current_room_path()
	var font := ThemeDB.fallback_font

	# Draw parchment grid lines
	for gx in range(40, 980, 40):
		_map_canvas.draw_line(Vector2(gx, 10), Vector2(gx, 390), Color(0.55, 0.45, 0.30, 0.12), 1.0)
	for gy in range(20, 390, 40):
		_map_canvas.draw_line(Vector2(20, gy), Vector2(980, gy), Color(0.55, 0.45, 0.30, 0.12), 1.0)

	# Draw connections
	for conn in CONNECTIONS:
		_map_canvas.draw_line(conn[0], conn[1], Color(0.75, 0.65, 0.45, 0.75), 4.0)

	# Draw rooms
	for room in ROOM_NODES:
		var rect: Rect2 = room["rect"]
		var room_path: String = room["path"]
		var is_current := (current_path == room_path)
		var is_visited := is_current or visited.has(room_path) or visited.has(room["id"])

		var fill_color: Color = room["color"] if is_visited else Color(0.14, 0.12, 0.12, 0.45)
		var border_color := Color(0.38, 0.90, 1.0, 1.0) if is_current else (Color(0.82, 0.72, 0.48, 0.9) if is_visited else Color(0.4, 0.35, 0.3, 0.4))

		_map_canvas.draw_rect(rect, fill_color, true)
		_map_canvas.draw_rect(rect, border_color, false, 3.0 if is_current else 2.0)

		if font:
			var title: String = room["label"] if is_visited else "???"
			_map_canvas.draw_string(font, rect.position + Vector2(10, 26), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.92, 0.85, 1.0))
			if is_visited:
				_map_canvas.draw_string(font, rect.position + Vector2(10, 48), room["tag"], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.76, 0.72, 0.85, 0.9))

		if is_current:
			var marker_pos := rect.get_center() + Vector2(0, 18)
			_map_canvas.draw_circle(marker_pos, 7.0, Color(0.38, 0.90, 1.0, 1.0))
			_map_canvas.draw_circle(marker_pos, 11.0, Color(0.38, 0.90, 1.0, 0.35))
