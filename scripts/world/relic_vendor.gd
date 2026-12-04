class_name RelicVendor
extends Area2D

## ECLIPSE: Echoes of the Forgotten
## Milestone 6: Stygian Relic Merchant ("Farm" Economy)
## Allows spending farmed Stygian Shards on permanent occult relics.

signal relic_purchased(relic_id: String, remaining_shards: int)
signal shop_toggled(is_open: bool)

const RELICS := [
	{
		"id": "silver_rapier_extension",
		"name": "Silver Rapier Extension",
		"cost": 50,
		"desc": "Expands Cane Sword hitbox reach by +20%.",
	},
	{
		"id": "occult_pocket_watch",
		"name": "Occult Pocket Watch",
		"cost": 75,
		"desc": "Reduces Focus Healing channel time from 0.85s to 0.70s.",
	},
	{
		"id": "celestial_aether_stone",
		"name": "Celestial Aether Stone",
		"cost": 100,
		"desc": "Increases Soul harvest from +11 to +15 per strike.",
	},
	{
		"id": "lodestone_brooch",
		"name": "Lodestone Brooch",
		"cost": 40,
		"desc": "Increases Stygian Shards earned from foes by +25%.",
	},
]

var _player_in_range: CharacterBody2D = null
var _shop_open: bool = false
var _shop_layer: CanvasLayer = null
var _shards_label: Label = null
var _buttons: Dictionary = {}


func _ready() -> void:
	collision_layer = 256 # Layer 9: Interactables
	collision_mask = 2    # Layer 2: Player
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_build_shop_ui()
	queue_redraw()


func _process(_delta: float) -> void:
	if _player_in_range and Input.is_action_just_pressed("interact"):
		toggle_shop()


func _draw() -> void:
	# Occult Relic Stand & Hooded Vendor Silhouette
	draw_rect(Rect2(-18, -42, 36, 42), Color(0.10, 0.09, 0.14, 1.0), true)
	draw_rect(Rect2(-18, -42, 36, 42), Color(0.58, 0.22, 0.86, 0.85), false, 2.0)
	# Hooded head
	draw_circle(Vector2(0, -52), 11.0, Color(0.08, 0.08, 0.12, 1.0))
	draw_circle(Vector2(0, -52), 11.0, Color(0.75, 0.65, 0.42, 0.8), false, 1.5)
	# Lantern glow
	draw_circle(Vector2(22, -26), 5.0, Color(0.38, 0.90, 1.0, 0.95))
	draw_circle(Vector2(22, -26), 11.0, Color(0.38, 0.90, 1.0, 0.25))


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.has_method("set_input_locked"):
		_player_in_range = body
		queue_redraw()


func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		close_shop()
		queue_redraw()


func toggle_shop() -> void:
	if _shop_open:
		close_shop()
	else:
		open_shop()


func open_shop() -> void:
	if _shop_open:
		return
	_shop_open = true
	if _shop_layer:
		_shop_layer.visible = true
	_refresh_shop_ui()
	shop_toggled.emit(true)


func close_shop() -> void:
	if not _shop_open:
		return
	_shop_open = false
	if _shop_layer:
		_shop_layer.visible = false
	shop_toggled.emit(false)


func purchase_relic(relic_id: String, player_data = null, player: Node = null) -> bool:
	var pd = player_data if player_data != null else _get_player_data()
	if pd == null:
		return false

	var relic := _find_relic(relic_id)
	if relic.is_empty():
		return false
	if pd.collected_items.has(relic_id):
		return false
	if not pd.spend_currency(int(relic["cost"])):
		return false

	pd.collected_items.append(relic_id)
	var target_player = player if player != null else _player_in_range
	if target_player:
		apply_relics_to_player(target_player, pd)

	_refresh_shop_ui()
	relic_purchased.emit(relic_id, pd.currency)
	return true


static func apply_relics_to_player(player: Node, player_data) -> void:
	if player == null or player_data == null:
		return
	var items: Array = player_data.collected_items if "collected_items" in player_data else []

	if items.has("silver_rapier_extension") and "hitbox_reach_multiplier" in player:
		player.hitbox_reach_multiplier = 1.2
	if items.has("occult_pocket_watch") and "focus_charge_duration" in player:
		player.focus_charge_duration = 0.70
	if items.has("celestial_aether_stone") and "soul_per_hit" in player:
		player.soul_per_hit = 15


func _find_relic(relic_id: String) -> Dictionary:
	for r in RELICS:
		if r["id"] == relic_id:
			return r
	return {}


func _get_player_data():
	if not is_inside_tree():
		return null
	var gm = get_node_or_null("/root/GameManager")
	if gm and "player_data" in gm:
		return gm.player_data
	return null


func _build_shop_ui() -> void:
	_shop_layer = CanvasLayer.new()
	_shop_layer.name = "RelicShopCanvas"
	_shop_layer.layer = 102
	_shop_layer.visible = false
	add_child(_shop_layer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shop_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.12, 0.95)
	style.border_color = Color(0.58, 0.22, 0.86, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "STYGIAN RELIC MERCHANT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_shards_label = Label.new()
	_shards_label.text = "Stygian Shards: 0"
	_shards_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_shards_label)

	for r in RELICS:
		var btn := Button.new()
		btn.text = "%s (%d Shards) — %s" % [r["name"], r["cost"], r["desc"]]
		var rid: String = r["id"]
		btn.pressed.connect(func(): purchase_relic(rid))
		vbox.add_child(btn)
		_buttons[rid] = btn

	var close_btn := Button.new()
	close_btn.text = "Close [E]"
	close_btn.pressed.connect(close_shop)
	vbox.add_child(close_btn)


func _refresh_shop_ui() -> void:
	var pd = _get_player_data()
	var shards: int = pd.currency if pd else 0
	if _shards_label:
		_shards_label.text = "Stygian Shards: %d" % shards
	for r in RELICS:
		var rid: String = r["id"]
		var btn: Button = _buttons.get(rid)
		if btn == null:
			continue
		var owned: bool = pd != null and pd.collected_items.has(rid)
		if owned:
			btn.text = "[OWNED] %s — %s" % [r["name"], r["desc"]]
			btn.disabled = true
		else:
			btn.text = "%s (%d Shards) — %s" % [r["name"], r["cost"], r["desc"]]
			btn.disabled = shards < int(r["cost"])
