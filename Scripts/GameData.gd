extends Node

var colors = {
	0: { "body": preload("res://Assets/Sprites/character_squarePurple.png"), "hand": preload("res://Assets/Sprites/character_handPurple.png") },
	1: { "body": preload("res://Assets/Sprites/character_squareRed.png"),    "hand": preload("res://Assets/Sprites/character_handRed.png") },
	2: { "body": preload("res://Assets/Sprites/character_squareYellow.png"), "hand": preload("res://Assets/Sprites/character_handYellow.png") },
	3: { "body": preload("res://Assets/Sprites/character_squareGreen.png"),  "hand": preload("res://Assets/Sprites/character_handGreen.png") }
}

var weapon_stats = {
	"Pistol": {
		"texture": preload("res://assets/Sprites/item_blaster.png"),
		"two_handed": false,
		"right_hand_pos": Vector2(25, 5),
		"left_hand_visible": false,
		"weapon_pos": Vector2(40, 0),
		"weapon_scale": Vector2(0.4, 0.4),
		"weapon_rotation": 0.0
	},
	"Spear": {
		"texture": preload("res://assets/Sprites/item_spear.png"),
		"two_handed": true,
		"right_hand_pos": Vector2(30, -45),
		"left_hand_pos": Vector2(0, -60),
		"left_hand_visible": true,
		"weapon_pos": Vector2(25, -45),
		"weapon_scale": Vector2(0.5, 0.5),
		"weapon_rotation": 90.0,
		"damage": 20,
	}
}
var max_health = 100

func get_color_data(index: int):
	return colors.get(index, colors[0]) 

func get_weapon_data(name: String):
	return weapon_stats.get(name, weapon_stats["Pistol"])
