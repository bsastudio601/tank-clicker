class_name TargetManager
extends Node2D

@export var starting_target: PackedScene

# Marker2D -> target_data currently in that slot
var targets: Dictionary = {}

func _ready() -> void:
	add_to_group("target_manager")

	for child in get_children():
		if child is Marker2D:
			spawn_target_at(child)

func spawn_target_at(spawn_point: Marker2D) -> void:
	if starting_target == null:
		push_error("no target selected")
		return

	var target: target_data = starting_target.instantiate()
	add_child(target)
	target.position = spawn_point.position
	target.target_destroyed.connect(_on_target_destroyed)
	target.build_requested.connect(_on_build_requested.bind(spawn_point))
	targets[spawn_point] = target

func _on_target_destroyed() -> void:
	if _any_alive():
		return
	_set_tanks_firing(false)

func _on_build_requested(spawn_point: Marker2D) -> void:
	var old_target: target_data = targets[spawn_point]
	old_target.queue_free()
	spawn_target_at(spawn_point)
	_set_tanks_firing(true)

func _any_alive() -> bool:
	for target in targets.values():
		if is_instance_valid(target) and not target.is_dead:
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
