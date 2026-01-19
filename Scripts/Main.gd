extends Node2D

@onready var players_node = $Players
@onready var multiplayer_spawner = $MultiplayerSpawner

var player_scene = preload("res://Scenes/Player.tscn")

func _ready():
	multiplayer_spawner.spawn_function = _spawn_player_custom
	GameManager.phase_changed.connect(_on_phase_changed)

func request_spawn(spawn_pos, weapon_name):
	rpc_id(1, "server_queue_spawn", multiplayer.get_unique_id(), spawn_pos, weapon_name)

# 2. Server receives request and triggers the Spawner
@rpc("any_peer", "call_local", "reliable")
func server_queue_spawn(id, spawn_pos, weapon_name):
	if not multiplayer.is_server(): return
	if players_node.has_node(str(id)): return # Already exists
	
	multiplayer_spawner.spawn({
		"id": id,
		"pos": spawn_pos,
		"weapon": weapon_name,
		"color": NetworkManager.players.get(id, {}).get("color", 0) # Safety fallback
	})

func _spawn_player_custom(data):
	var new_player = player_scene.instantiate()
	
	new_player.name = str(data["id"])
	new_player.set_multiplayer_authority(data["id"]) 
	new_player.position = data["pos"]
	
	new_player.current_color_index = data["color"]
	new_player.current_weapon_name = data["weapon"]
	
	return new_player 

func start_building_phase():
	$GameUI/TeamSelectScreen.visible = false
	$GameUI/BuildingHUD.visible = true
	$BuildableMap.initialize_for_building()

func _on_phase_changed(new_phase):
	match new_phase:
		GameManager.GamePhase.LOADOUT:
			$BuildableMap.can_build = false
			$BuildableMap.tile_cursor.visible = false
			$GameUI.show_loadout_screen()
		GameManager.GamePhase.COMBAT:
			get_tree().call_group("Players", "enable_combat")
			$GameUI.show_combat_hud()
