class_name TargetManager
extends Node2D

@export var starting_target: PackedScene


func _ready() -> void:
	add_to_group("target_manager")

	for marker in get_children():
		if marker is Marker2D:
			var target: target_data = starting_target.instantiate()
			add_child(target)
			target.position = marker.position
