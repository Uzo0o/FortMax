extends Node

const PORT = 8080
const MAX_CLIENTS = 4

var peer = ENetMultiplayerPeer.new()

var players = {}
var ready_players = {}

var my_username = "Player"
var my_color_index = 0

signal player_list_updated
signal phase_changed(new_phase_name)

func _ready():
	randomize()
	# Allow the server to tell clients to load the game scene
	multiplayer.peer_connected.connect(_on_player_connected)
	multiplayer.peer_disconnected.connect(_on_player_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_ok)
	multiplayer.connection_failed.connect(_on_connected_fail)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

# --- HOSTING ---
func host_game(username_input: String):
	peer.create_server(PORT, MAX_CLIENTS)
	multiplayer.multiplayer_peer = peer
	
	my_username = username_input
	my_color_index = randi() % 4 # Random color (0 to 3)
	
	# Add myself to the list
	add_player_to_list(1, my_username, my_color_index)
	print("Hosting created. Waiting for players...")
	
	# Load the game immediately for the host
	load_game_scene()

# --- JOINING ---
func join_game(ip_address: String, username_input: String):
	peer.create_client(ip_address, PORT)
	multiplayer.multiplayer_peer = peer
	
	my_username = username_input
	my_color_index = randi() % 4 # Pick my random color
	print("Joining " + ip_address + "...")

# --- CALLBACKS ---

# Client side: We successfully connected to the server!
func _on_connected_ok():
	print("Connected to server!")
	# Send my info to the server so they know who I am
	rpc_id(1, "register_player", multiplayer.get_unique_id(), my_username, my_color_index)
	load_game_scene()

func _on_connected_fail():
	print("Connection failed.")
	multiplayer.multiplayer_peer = null

func _on_server_disconnected():
	print("Server kicked us.")
	multiplayer.multiplayer_peer = null
	get_tree().change_scene_to_file("res://Scenes/Menu.tscn") # Go back to menu

# Server side: A player connected, but we don't know their name yet
func _on_player_connected(id):
	print("Player connected: ", id)

func _on_player_disconnected(id):
	print("Player disconnected: ", id)
	if players.has(id):
		players.erase(id)

# --- DATA SYNC ---

# 1. New player tells Server: "Here is my info"
@rpc("any_peer", "reliable")
func register_player(new_id, new_name, new_color):
	# Add them to the server's list
	add_player_to_list(new_id, new_name, new_color)
	
	# If I am the server, I need to tell EVERYONE about this new player
	if multiplayer.is_server():
		# 1. Tell the new player about existing players
		for id in players:
			rpc_id(new_id, "register_player", id, players[id].name, players[id].color)
		
		# 2. Tell existing players about the new player
		rpc("register_player", new_id, new_name, new_color)

func add_player_to_list(id, name, color):
	players[id] = { 
		"name": name, 
		"color": color,
		"team": 0 
	}
	print("Player List Updated: ", players)
	emit_signal("player_list_updated")

func load_game_scene():
	get_tree().change_scene_to_file("res://Scenes/Main.tscn")

@rpc("any_peer", "call_local")
func request_switch_team(team_index):
	if not multiplayer.is_server(): return
	var id = multiplayer.get_remote_sender_id()
	
	if id == 0:
		id = multiplayer.get_unique_id() 
	print("Server received team switch request from: ", id)
	if players.has(id):
		rpc("sync_team_change", id, team_index)

@rpc("call_local", "reliable")
func sync_team_change(id, new_team):
	if players.has(id):
		players[id]["team"] = new_team
		emit_signal("player_list_updated")

@rpc("call_local", "reliable")
func start_game_building_phase():
	var main = get_tree().current_scene
	if main.has_method("start_building_phase"):
		main.start_building_phase()

@rpc("any_peer", "call_local")
func signal_ready():
	var id = multiplayer.get_remote_sender_id()
	if id == 0: id = multiplayer.get_unique_id()
	ready_players[id] = true
	print("Player ", id, " is READY. Total: ", ready_players.size(), "/", players.size())
	
	if multiplayer.is_server():
		if ready_players.size() >= players.size():
			print("All players ready! Advancing phase...")
			GameManager.advance_to_next_phase()
			ready_players.clear()

@rpc("call_local", "reliable")
func move_to_next_phase():
	ready_players.clear()
	emit_signal("phase_changed", "NEXT") 
