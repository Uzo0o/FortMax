extends RigidBody2D

@export var current_color_index: int = 0:
	set(value):
		current_color_index = value
		update_sprite_color()
@export var current_weapon_name: String = "":
	set(value):
		current_weapon_name = value
		equip_weapon(value)
@export var health: int = 100:
	set(value):
		health = value
		print("Player ", name, " Health: ", health)
		if health <= 0:
			die()

# --- NODES ---
@onready var body_sprite = $BodySprite
@onready var hand_r = $AimPivot/RightHand
@onready var hand_l = $AimPivot/LeftHand
@onready var weapon_sprite = $AimPivot/WeaponSprite
@onready var aim_pivot = $AimPivot

# --- PRELOADS & VARS ---
var spear_projectile_scene = preload("res://Scenes/ProjectileSpear.tscn")
var can_shoot = true

func _ready():
	update_sprite_color()
	if current_weapon_name != "":
		equip_weapon(current_weapon_name)

func _process(delta):
	if not is_multiplayer_authority(): return
	
	var mouse_pos = get_global_mouse_position()
	aim_pivot.look_at(mouse_pos)
	# Flip logic to keep weapon upright
	if mouse_pos.x < global_position.x:
		aim_pivot.scale.y = -1
	else:
		aim_pivot.scale.y = 1

func _unhandled_input(event):
	if not is_multiplayer_authority(): return
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			shoot()

func shoot():
	if not can_shoot: return
	
	if current_weapon_name == "Spear":
		rpc("fire_spear", get_global_mouse_position())

@rpc("call_local", "reliable")
func fire_spear(target_pos):
	var spear = spear_projectile_scene.instantiate()
	spear.global_position = weapon_sprite.global_position
	spear.shooter_id = name
	get_tree().current_scene.add_child(spear)
	spear.add_collision_exception_with(self)
	
	var direction = (target_pos - weapon_sprite.global_position).normalized()
	spear.apply_central_impulse(direction * 1000)
	
	weapon_sprite.visible = false
	can_shoot = false
	await get_tree().create_timer(1.0).timeout
	can_shoot = true
	weapon_sprite.visible = true

func equip_weapon(weapon_name: String):
	if weapon_sprite == null or weapon_name == "": return
	
	# READ FROM GLOBAL DB
	var data = GameData.get_weapon_data(weapon_name)
	
	weapon_sprite.texture = data["texture"]
	weapon_sprite.position = data["weapon_pos"]
	weapon_sprite.scale = data["weapon_scale"]
	weapon_sprite.rotation_degrees = data["weapon_rotation"]
	
	hand_r.position = data["right_hand_pos"]
	hand_l.visible = data["left_hand_visible"]
	if data["left_hand_visible"]:
		hand_l.position = data["left_hand_pos"]

func update_sprite_color():
	if body_sprite == null: return
	var data = GameData.get_color_data(current_color_index)
	
	body_sprite.texture = data["body"]
	hand_r.texture = data["hand"]
	hand_l.texture = data["hand"]

@rpc("any_peer", "call_local") # Allow other peers to say "I hit you"
func apply_damage(amount):
	# SECURITY: Only the Server is allowed to change Health
	if not multiplayer.is_server(): return
	
	health -= amount
	# The 'health' setter automatically runs on the Server.
	# But we need to sync this change to clients!
	# Since 'health' is in the MultiplayerSynchronizer (we will add it next), 
	# it updates automatically.

func die():
	print("Player Died!")
	# For now, just reload the scene or respawn
	queue_free() # Despawn
