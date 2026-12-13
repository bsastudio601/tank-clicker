class_name target_data
extends Area2D

# EXAMPLE
# play_sfx(sounds: Array[AudioStream], volume_db: float = 0.0)
# spawn_debris(at: Vector2, amount: int = 5)

@export_category("target info")
@export var target_name: String = "Wood Target"
@export var health_max: float = 250

@export_category("effects")
@export var hit_sfx: Array[AudioStream] = []
@export var button_sfx: Array[AudioStream] = []
@export var debris_textures: Array[Texture2D] = []

@export_category("build button")
@export var build_button_text: String = "Build Target"
@export var build_cooldown: float = 2.0

@onready var health_bar: TextureProgressBar = $TextureProgressBar
@onready var build_button: Button = $BuildButton
@onready var target_image: Sprite2D = $Sprite2D

var health: float
var is_dead: bool = false


func _ready() -> void:
	add_to_group("target")

	target_image.show()
	health = health_max
	health_bar.max_value = health_max
	health_bar.value = health

	build_button.text = build_button_text
	build_button.hide()
	build_button.pressed.connect(_on_build_pressed)
	
	spawn_debris(Vector2.ZERO, 30)
	play_sfx(hit_sfx, -5.0)


func take_damage(shell: shell_data) -> void:
	if is_dead:
		return

	play_sfx(hit_sfx, -5.0)
	spawn_debris(to_local(shell.global_position))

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
	remove_from_group("target")

	play_sfx(hit_sfx)
	spawn_debris(Vector2.ZERO, 60)
	print(target_name, " destroyed")

	# Stop shells from hitting the dead target, but keep it in the tree for its button.
	set_deferred("monitorable", false)
	target_image.hide()
	health_bar.hide()
	build_button.disabled = false
	build_button.show()

	if not _any_target_alive():
		_set_tanks_firing(false)


func _on_build_pressed() -> void:
	play_sfx(button_sfx, 2.0)
	build_button.hide()
	build_button.disabled = true

	# Fill the bar over the build time, then replace this target.
	health_bar.value = 0
	health_bar.show()
	var fill := create_tween()
	fill.tween_property(health_bar, "value", health_max, build_cooldown)
	fill.tween_callback(_rebuild)


func _rebuild() -> void:
	# Spawn a fresh copy of this target in the same spot, then remove this one.
	var fresh: target_data = load(scene_file_path).instantiate()
	get_parent().add_child(fresh)
	fresh.position = position
	queue_free()
	
	_set_tanks_firing(true)
	
	
func _any_target_alive() -> bool:
	for t in get_tree().get_nodes_in_group("target"):
		if is_instance_valid(t) and not t.is_dead:
			return true
	return false


func _set_tanks_firing(active: bool) -> void:
	var tank_manager = get_tree().get_first_node_in_group("tank_manager")
	if tank_manager == null:
		return
	if active:
		tank_manager.start_firing()
	else:
		tank_manager.stop_firing()


func play_sfx(sounds: Array[AudioStream], volume_db: float = 0.0  ) -> void:
	if sounds.is_empty():
		return
	var player := AudioStreamPlayer2D.new()
	player.stream = sounds.pick_random()
	player.volume_db = volume_db
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func spawn_debris(at: Vector2, amount: int = 5) -> void:
	var par := CPUParticles2D.new()
	par.one_shot = true
	par.explosiveness = 1.0
	par.amount = amount
	par.lifetime = 0.5
	par.position = at
	par.spread = 180.0
	par.initial_velocity_min = 100.0
	par.initial_velocity_max = 200.0
	par.gravity = Vector2(0, 400)
	par.scale_amount_min = 0.5
	par.scale_amount_max = 1.0
	if not debris_textures.is_empty():
		par.texture = debris_textures.pick_random()
	par.emitting = true
	add_child(par)
	get_tree().create_timer(par.lifetime + 0.2).timeout.connect(par.queue_free)
