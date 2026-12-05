class_name CelestialSanctuary
extends RoomBase

## ECLIPSE: Echoes of the Forgotten
## Milestone 5: The Celestial Sanctuary
## Serene gothic oasis past the Ancient Chamber. Houses the Bench_Sanctuary checkpoint,
## the Altar of the Lunar Wings (Double Jump ability pickup), and an ability-gated
## upper gallery sheltering a secret Mask Shard collectible.

const AbilityPickupScript = preload("res://scripts/world/ability_pickup.gd")
const BenchCheckpointScript = preload("res://scripts/world/bench_checkpoint.gd")
const DemoVictoryScene = preload("res://scenes/ui/demo_victory_screen.tscn")

@export_group("Sanctuary Components")
@export var bench: Node2D
@export var wings_pickup: AbilityPickup
@export var mask_shard_pickup: AbilityPickup

var _victory_screen: CanvasLayer = null


func _ready() -> void:
	room_id = "celestial_sanctuary"
	room_name = "The Celestial Sanctuary"
	limit_left = -100
	limit_right = 1600
	limit_top = -200
	limit_bottom = 800
	respawn_y_threshold = 900.0
	default_spawn_point = Vector2(160, 520)
	
	super._ready()
	_setup_sanctuary_references()


func _setup_sanctuary_references() -> void:
	if bench == null:
		bench = get_node_or_null("Bench_Sanctuary")
	if wings_pickup == null:
		wings_pickup = get_node_or_null("AbilityPickup_Wings") as AbilityPickup
	if mask_shard_pickup == null:
		mask_shard_pickup = get_node_or_null("AbilityPickup_MaskShard") as AbilityPickup
	if mask_shard_pickup and not mask_shard_pickup.collected.is_connected(_on_mask_shard_collected):
		mask_shard_pickup.collected.connect(_on_mask_shard_collected)


func _on_mask_shard_collected(_pickup_id: String, _pickup_type: int) -> void:
	if _victory_screen == null:
		_victory_screen = DemoVictoryScene.instantiate()
		add_child(_victory_screen)
	if is_inside_tree():
		await get_tree().create_timer(0.8).timeout
	if is_instance_valid(_victory_screen) and _victory_screen.has_method("show_victory"):
		_victory_screen.show_victory()
