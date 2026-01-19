extends TileMapLayer

@onready var main_level = get_parent()
@onready var tile_cursor = $TileCursor

# --- CONFIGURATION ---
var my_team_id = 0 
var can_build = false
var selected_weapon = ""
var is_placing_player = false

# Block Definitions
var BlockType : Vector2i = Vector2i(5,5) # Default Brick
var Brick = Vector2i(5,5)
var Crate = Vector2i(4,5)

func _ready():
	var ui = main_level.get_node("GameUI")
	ui.building_finished.connect(func(): can_build = false)
	ui.weapon_selected.connect(_on_weapon_selected)
	
	var my_id = multiplayer.get_unique_id()
	if NetworkManager.players.has(my_id):
		my_team_id = NetworkManager.players[my_id].get("color", 0) % 2

func initialize_for_building():
	var my_id = multiplayer.get_unique_id()
	if NetworkManager.players.has(my_id):
		my_team_id = NetworkManager.players[my_id]["team"]
		print("Game Started. I am Team: ", my_team_id)
	can_build = true

func _process(delta):
	if not tile_cursor: return
	tile_cursor.visible = can_build
	if can_build:
		var mouse_pos = get_global_mouse_position()
		var grid_pos = local_to_map(to_local(mouse_pos))
		tile_cursor.position = map_to_local(grid_pos)
		if is_allowed_to_build(grid_pos, my_team_id):
			tile_cursor.modulate = Color(1, 1, 1, 0.6)
		else:
			tile_cursor.modulate = Color(1, 0, 0, 0.6) 

func _unhandled_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if is_placing_player:
			var spawn_pos = get_global_mouse_position()
			if is_allowed_to_build(local_to_map(to_local(spawn_pos)), my_team_id):
				main_level.request_spawn(spawn_pos, selected_weapon)
				is_placing_player = false 
			else:
				print("Cannot spawn in enemy territory!")
		elif can_build:
			var mouse_pos = get_global_mouse_position()
			var grid_pos = local_to_map(to_local(mouse_pos))
			if get_cell_source_id(grid_pos) == -1:
				if is_allowed_to_build(grid_pos, my_team_id):
					rpc_id(1, "request_place_block", grid_pos, 1, BlockType)
				else:
					print("Cannot build outside your zone!")

func is_allowed_to_build(coords: Vector2i, team: int) -> bool:
	var x = coords.x
	var y = coords.y
	if team == 0:
		var in_main = (x >= 0 and x <= 8) and (y >= 0 and y <= 7)
		var in_extension = (x >= 0 and x <= 4) and (y >= 8 and y <= 9)
		return in_main or in_extension
	elif team == 1:
		var in_main = (x >= 10 and x <= 18) and (y >= 0 and y <= 7)
		var in_extension = (x >= 14 and x <= 18) and (y >= 8 and y <= 9)
		return in_main or in_extension
	return false

@rpc("any_peer", "call_local")
func request_place_block(pos, source_id, atlas_coord):
	if multiplayer.is_server():
		rpc("sync_place_block", pos, source_id, atlas_coord)

@rpc("authority", "call_local", "reliable")
func sync_place_block(pos, source_id, atlas_coord):
	set_cell(pos, source_id, atlas_coord)

func _on_weapon_selected(w_name):
	selected_weapon = w_name
	is_placing_player = true
	print("Weapon " + w_name + " selected. Click map to spawn.")

func update_my_team():
	var my_id = multiplayer.get_unique_id()
	if NetworkManager.players.has(my_id):
		my_team_id = NetworkManager.players[my_id]["team"]
		can_build = true
		print("I am on Team: ", my_team_id)

func _on_brick_pressed(): BlockType = Brick
func _on_crate_pressed(): BlockType = Crate
