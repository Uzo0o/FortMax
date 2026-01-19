extends Control

@onready var ip_input = $IpInput
@onready var user_input =  $UsernameInput

func _ready():
	$"Host Game".pressed.connect(_on_host_pressed)
	$"Join Game".pressed.connect(_on_join_pressed)
	# BtnQuit logic remains the same

func _on_host_pressed():
	var name = user_input.text
	if name == "": name = "Host"
	NetworkManager.host_game(name)

func _on_join_pressed():
	var ip = ip_input.text
	var name = user_input.text
	if ip == "": ip = "127.0.0.1" # Default to localhost
	if name == "": name = "Client"
	
	NetworkManager.join_game(ip, name)
