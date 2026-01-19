extends RigidBody2D

var damage = GameData.weapon_stats["Spear"]["damage"]
var shooter_id = 0

func _ready():
	# FIX: Do NOT disable physics here. Everyone needs to see it fly.
	pass

func _process(delta):
	# Align the spear texture to point in the direction it is moving
	if linear_velocity.length() > 10: # Only rotate if moving
		rotation = linear_velocity.angle()

func _on_body_entered(body):
	# LOGIC GUARD: Only the Server decides who gets hurt.
	# The client sees the spear hit, but ignores the damage logic.
	if not multiplayer.is_server(): return 
	
	if body.has_method("apply_damage"):
		# Don't hit yourself (redundant safety check)
		if str(body.name) == str(shooter_id): return 
		
		body.apply_damage(damage)
		queue_free()
	
	elif body is TileMapLayer:
		queue_free()
