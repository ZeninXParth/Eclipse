extends SceneTree

## ECLIPSE: Echoes of the Forgotten
## Milestone 6: Audio Subsystem & Pause Menu Verification Suite

const PlayerScene = preload("res://scenes/player/player.tscn")
const PlayerDataScript = preload("res://scripts/core/player_data.gd")
const RelicVendorScene = preload("res://scenes/objects/relic_vendor.tscn")
const TitleScreenScene = preload("res://scenes/ui/title_screen.tscn")
const DemoVictoryScene = preload("res://scenes/ui/demo_victory_screen.tscn")

var _total: int = 0
var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	await process_frame
	print("\n========================================================")
	print("  RUNNING ECLIPSE M6 AUDIO & PAUSE MENU SUITE")
	print("  Godot Engine: %s" % Engine.get_version_info().string)
	print("========================================================\n")

	_test_audio_manager()
	_test_pause_menu()
	_test_map_overlay()
	_test_relic_vendor()
	_test_title_victory_and_hud()

	print("\n========================================================")
	print("  M6 AUDIO & PAUSE MENU TEST RESULTS SUMMARY:")
	print("  Total Tests:  %d" % _total)
	print("  Passed:       %d" % _passed)
	print("  Failed:       %d" % _failed)
	if _failed == 0:
		print("  ALL M6 AUDIO & PAUSE TESTS PASSED SUCCESSFULLY!")
	else:
		print("  SOME M6 TESTS FAILED!")
	print("========================================================\n")
	quit(1 if _failed > 0 else 0)


func _assert(cond: bool, label: String) -> void:
	_total += 1
	if cond:
		_passed += 1
		print("  [PASS] %s" % label)
	else:
		_failed += 1
		print("  [FAIL] %s" % label)


func _test_audio_manager() -> void:
	print("--- Test Suite 1: AudioManager Buses, Streams & Player Hooks ---")
	var am = root.get_node_or_null("AudioManager")
	_assert(am != null, "AudioManager autoload present")
	if am == null:
		return

	_assert(AudioServer.get_bus_index("Master") != -1, "Master audio bus exists")
	_assert(AudioServer.get_bus_index("BGM") != -1, "BGM audio bus created")
	_assert(AudioServer.get_bus_index("SFX") != -1, "SFX audio bus created")
	_assert(AudioServer.get_bus_index("Ambience") != -1, "Ambience audio bus created")

	for key in ["bgm_horror", "impact_hit", "player_footsteps", "player_death", "gate_open", "jump", "slash", "dash", "pogo", "focus_heal"]:
		_assert(am.has_stream(key), "Audio stream loaded/synthesized: %s" % key)

	am.set_bus_volume_linear("SFX", 0.5)
	_assert(absf(am.get_bus_volume_linear("SFX") - 0.5) < 0.05, "SFX bus volume set to 0.5")
	am.set_bus_volume_linear("SFX", 0.0)
	_assert(am.get_bus_volume_linear("SFX") == 0.0, "SFX bus muted at 0.0")
	am.set_bus_volume_linear("SFX", 1.0)

	var sfx_player = am.play_sfx("slash", 0.05)
	_assert(sfx_player != null, "play_sfx returns AudioStreamPlayer")
	_assert(sfx_player.pitch_scale >= 0.95 and sfx_player.pitch_scale <= 1.05, "play_sfx pitch jitter within +-5%")

	var player := PlayerScene.instantiate()
	root.add_child(player)
	am.connect_player(player)
	_assert(player.jumped.get_connections().size() > 0, "AudioManager connected to player.jumped")
	_assert(player.attack_initiated.get_connections().size() > 0, "AudioManager connected to player.attack_initiated")

	player.queue_free()


func _test_pause_menu() -> void:
	print("\n--- Test Suite 2: PauseMenu Toggle & Tree Pause State ---")
	var pm = root.get_node_or_null("PauseMenu")
	_assert(pm != null, "PauseMenu autoload present")
	if pm == null:
		return

	_assert(pm.process_mode == Node.PROCESS_MODE_ALWAYS, "PauseMenu uses PROCESS_MODE_ALWAYS")
	_assert(not pm.visible, "PauseMenu starts hidden")
	_assert(not paused, "SceneTree starts unpaused")

	pm.open_pause()
	_assert(pm.visible and pm.is_open, "open_pause shows PauseMenu")
	_assert(paused, "open_pause pauses SceneTree")

	pm.close_pause()
	_assert(not pm.visible and not pm.is_open, "close_pause hides PauseMenu")
	_assert(not paused, "close_pause unpauses SceneTree")

	pm.toggle_pause()
	_assert(pm.is_open and paused, "toggle_pause opens and pauses")
	pm.toggle_pause()
	_assert(not pm.is_open and not paused, "toggle_pause closes and unpauses")


func _test_map_overlay() -> void:
	print("\n--- Test Suite 3: Parchment Map Overlay ---")
	var map_ui = root.get_node_or_null("MapOverlay")
	_assert(map_ui != null, "MapOverlay autoload present")
	if map_ui == null:
		return

	_assert(not map_ui.visible, "MapOverlay starts hidden")
	map_ui.open_map()
	_assert(map_ui.visible and map_ui.is_open, "open_map shows MapOverlay")
	map_ui.close_map()
	_assert(not map_ui.visible and not map_ui.is_open, "close_map hides MapOverlay")


func _test_relic_vendor() -> void:
	print("\n--- Test Suite 4: Stygian Relic Merchant ---")
	var vendor := RelicVendorScene.instantiate()
	root.add_child(vendor)

	var pd := PlayerDataScript.new()
	var player := PlayerScene.instantiate()
	root.add_child(player)

	# Insufficient shards should fail
	pd.currency = 30
	_assert(not vendor.purchase_relic("silver_rapier_extension", pd, player), "Cannot buy 50-shard relic with 30 shards")

	# Purchase all 4 relics
	pd.currency = 300
	_assert(vendor.purchase_relic("silver_rapier_extension", pd, player), "Purchased Silver Rapier Extension")
	_assert(absf(player.hitbox_reach_multiplier - 1.2) < 0.01, "Hitbox reach multiplier set to 1.2")
	_assert(not vendor.purchase_relic("silver_rapier_extension", pd, player), "Cannot buy same relic twice")

	_assert(vendor.purchase_relic("occult_pocket_watch", pd, player), "Purchased Occult Pocket Watch")
	_assert(absf(player.focus_charge_duration - 0.70) < 0.01, "Focus charge duration reduced to 0.70s")

	_assert(vendor.purchase_relic("celestial_aether_stone", pd, player), "Purchased Celestial Aether Stone")
	_assert(player.soul_per_hit == 15, "Soul per hit increased to 15")

	_assert(vendor.purchase_relic("lodestone_brooch", pd, player), "Purchased Lodestone Brooch")
	_assert(pd.currency == 35, "Remaining currency is 300 - (50+75+100+40) = 35")

	player.queue_free()
	vendor.queue_free()


func _test_title_victory_and_hud() -> void:
	print("\n--- Test Suite 5: TitleScreen, DemoVictoryScreen & PlayerHUD ---")
	var title := TitleScreenScene.instantiate()
	root.add_child(title)
	_assert(title != null, "TitleScreen instantiates cleanly")
	title.queue_free()

	var vic := DemoVictoryScene.instantiate()
	root.add_child(vic)
	_assert(not vic.visible, "DemoVictoryScreen starts hidden")
	vic.show_victory()
	_assert(vic.visible and paused, "show_victory displays overlay and pauses")
	vic.close_victory()
	_assert(not vic.visible and not paused, "close_victory hides overlay and unpauses")
	vic.queue_free()

	var hud = root.get_node_or_null("PlayerHUD")
	_assert(hud != null, "PlayerHUD autoload present")
