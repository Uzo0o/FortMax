extends CanvasLayer

signal building_finished
signal weapon_selected(weapon_name)

@onready var building_hud = $BuildingHUD
@onready var loadout_screen = $LoadoutScreen
@onready var team_select_screen = $TeamSelectScreen
@onready var list_left = $TeamSelectScreen/LeftTeamPanel/ListLeft
@onready var list_right = $TeamSelectScreen/RightTeamPanel/ListRight
@onready var btn_start = $TeamSelectScreen/BtnStartGame

func _ready():
	$BuildingHUD.visible = false
	$LoadoutScreen.visible = false
	team_select_screen.visible = true
	
	$BuildingHUD/BtnFinishBuild.pressed.connect(_on_finish_build)
	$LoadoutScreen/HBoxContainer/BtnSpear.pressed.connect(func(): _on_weapon_picked("Spear"))
	$LoadoutScreen/HBoxContainer/BtnPistol.pressed.connect(func(): _on_weapon_picked("Pistol"))
	$TeamSelectScreen/LeftTeamPanel/BtnJoinLeft.pressed.connect(func(): _on_join_team(0))
	$TeamSelectScreen/RightTeamPanel/BtnJoinRight.pressed.connect(func(): _on_join_team(1))
	btn_start.pressed.connect(_on_start_pressed)
	NetworkManager.player_list_updated.connect(refresh_team_lists)
	
	if not multiplayer.is_server():
		btn_start.visible = false
		
	refresh_team_lists()

func _on_finish_build():
	# Hide build button, show weapon choice
	building_hud.visible = false
	loadout_screen.visible = true
	emit_signal("building_finished")

func _on_weapon_picked(weapon_name):
	# Hide everything, now we are ready to spawn
	loadout_screen.visible = false
	emit_signal("weapon_selected", weapon_name)

func _on_join_team(team_index):
	NetworkManager.rpc_id(1, "request_switch_team", team_index)

func _on_start_pressed():
	if multiplayer.is_server():
		NetworkManager.rpc("start_game_building_phase")

func refresh_team_lists():
	for child in list_left.get_children():
		child.queue_free()
	for child in list_right.get_children():
		child.queue_free()
	
	for id in NetworkManager.players:
		var p = NetworkManager.players[id]
		var team = p.get("team", 0)
		var text = p["name"] + " (ID: " + str(id) + ")"
		
		var new_label = Label.new()
		new_label.text = text
		new_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if team == 0:
			list_left.add_child(new_label)
		else:
			list_right.add_child(new_label)
