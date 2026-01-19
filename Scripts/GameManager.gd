extends Node

enum GamePhase {
	LOBBY,
	BUILDING,
	LOADOUT,
	COMBAT,
	GAME_OVER
}

var current_phase = GamePhase.LOBBY
signal phase_changed(new_phase)

var players_data = {}

func change_phase(new_phase):
	if not multiplayer.is_server(): return
	
	current_phase = new_phase
	rpc("sync_phase", new_phase)

@rpc("call_local","reliable")
func sync_phase(new_phase):
	current_phase = new_phase
	print("Game Phase changed to: ", GamePhase.keys()[new_phase])

func register_player(id,color_idx):
	players_data[id] = {
		"color": color_idx,
		"weapon": "Pistol",
		"ready": false
	}

@rpc("any_peer", "call_local")
func select_weapon(weapon_name):
	var id = multiplayer.get_remote_sender_id()
	if players_data.has(id):
		if GameData.weapon_stats.has(weapon_name):
			players_data[id]["weapon"] = weapon_name
			print("Player ", id, " chose ", weapon_name)

func advance_to_next_phase():
	if not multiplayer.is_server(): return
	var next_phase = current_phase
	
	match current_phase:
		GamePhase.BUILDING:
			next_phase = GamePhase.LOADOUT
		GamePhase.LOADOUT:
			next_phase = GamePhase.COMBAT
		GamePhase.COMBAT:
			next_phase = GamePhase.GAME_OVER 
	rpc("sync_phase_change", next_phase)

@rpc("call_local", "reliable")
func sync_phase_change(new_phase):
	current_phase = new_phase
	print("--- PHASE CHANGED TO: ", GamePhase.keys()[new_phase], " ---")
	emit_signal("phase_changed", new_phase)
