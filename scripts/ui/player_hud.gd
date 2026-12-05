extends CanvasLayer

## ECLIPSE: Echoes of the Forgotten
## Milestone 6: Stylized Player HUD
## Displays Health Masks, Soul Vessel, Stygian Shards, and subtle control prompts.

var _tracked_player: Node = null

@onready var _masks_label: Label = $TopLeftPanel/MarginContainer/VBoxContainer/MasksLabel
@onready var _soul_bar: ProgressBar = $TopLeftPanel/MarginContainer/VBoxContainer/SoulRow/SoulBar
@onready var _shards_label: Label = $TopLeftPanel/MarginContainer/VBoxContainer/ShardsLabel


func _ready() -> void:
	layer = 50
	visible = false


func _process(_delta: float) -> void:
	if not is_inside_tree():
		return
	var scene := get_tree().current_scene
	if scene == null or scene.name == "TitleScreen":
		visible = false
		return

	var player := _find_player(scene)
	if player == null:
		visible = false
		return

	visible = true
	_update_display(player)


func _find_player(scene: Node) -> Node:
	if is_instance_valid(_tracked_player) and _tracked_player.get_parent() == scene:
		return _tracked_player
	if "player" in scene and scene.player != null:
		_tracked_player = scene.player
	else:
		_tracked_player = scene.get_node_or_null("Player")
	return _tracked_player


func _update_display(player: Node) -> void:
	var hp := 5
	var max_hp := 5
	if "health_component" in player and player.health_component != null:
		hp = player.health_component.current_health
		max_hp = player.health_component.max_health

	if _masks_label:
		var filled := "◆ ".repeat(maxi(hp, 0))
		var empty := "◇ ".repeat(maxi(max_hp - hp, 0))
		_masks_label.text = "MASKS  %s%s" % [filled, empty]

	if _soul_bar and "soul" in player and "max_soul" in player:
		_soul_bar.max_value = maxf(float(player.max_soul), 1.0)
		_soul_bar.value = float(player.soul)

	var shards := 0
	var gm := get_node_or_null("/root/GameManager")
	if gm and "player_data" in gm and gm.player_data != null:
		shards = gm.player_data.currency
	if _shards_label:
		_shards_label.text = "SHARDS  %d" % shards
