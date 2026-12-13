class_name target_data
extends Area2D

signal target_destroyed
signal build_requested

@export_category("target info")
@export var target_name: String = "Wood Target"
@export var health_max: float = 250

@export_category("effects")
@export var hit_sfx: Array[AudioStream] = []

@export_category("build button")
@export var build_button_text: String = "Build Target"

@onready var health_bar: TextureProgressBar = $TextureProgressBar
@onready var build_button: Button = $BuildButton
@onready var target_image: Sprite2D = $Sprite2D

var health: float
var is_dead: bool = false


func _ready() -> void:
	
	target_image.show()
	
	health = health_max
	health_bar.max_value = health_max
	health_bar.value = health

	build_button.text = build_button_text
	build_button.hide()
	build_button.pressed.connect(func() -> void: build_requested.emit())

func play_hit_sfx() -> void:
	if hit_sfx.is_empty():
		print("no sound selected")
		return
	var player := AudioStreamPlayer2D.new()
	player.stream = hit_sfx.pick_random()
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
	
func take_damage(shell: shell_data) -> void:
	if is_dead:
		return
	play_hit_sfx()


	health -= shell.hit_damage
	health_bar.value = health

	print(target_name, " HP: ", health)

	for stat in shell.rewards:
		print(stat, " +", shell.rewards[stat])

	if health <= 0:
		die()


func die() -> void:
	if is_dead:
		return
	is_dead = true
	
	print(target_name, " destroyed")

	# Stop shells from hitting the dead target, but keep it in the tree for its button.
	set_deferred("monitorable", false)
	target_image.hide()
	health_bar.hide()
	build_button.show()

	target_destroyed.emit()
