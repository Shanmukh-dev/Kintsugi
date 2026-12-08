class_name Player
extends CharacterBody2D
## Top-down 8-directional player controller with configurable speed,
## acceleration, deceleration, and normalized diagonal movement.

@export_group("Movement")
## Maximum movement speed in pixels per second.
@export_range(0.0, 2000.0, 5.0, "or_greater", "suffix:px/s")
var max_speed: float = 300.0
## Rate at which the player reaches max_speed (pixels per second^2).
@export_range(0.0, 10000.0, 10.0, "or_greater", "suffix:px/s²")
var acceleration: float = 2000.0
## Rate at which the player slows to a stop when no input is held (pixels per second^2).
@export_range(0.0, 10000.0, 10.0, "or_greater", "suffix:px/s²")
var deceleration: float = 2400.0

@export_group("Input Actions")
## Action names from Project Settings -> Input Map.
## Defaults to Godot's built-in UI actions so movement works out of the box.
@export var move_left_action: StringName = &"ui_left"
@export var move_right_action: StringName = &"ui_right"
@export var move_up_action: StringName = &"ui_up"
@export var move_down_action: StringName = &"ui_down"

## Last non-zero normalized movement direction (useful for facing/animations).
var facing_direction: Vector2 = Vector2.DOWN


func _ready() -> void:
	# Floating mode treats all walls uniformly instead of applying platformer floor/ceiling logic.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func _physics_process(delta: float) -> void:
	var input_direction := _get_input_direction()

	if input_direction != Vector2.ZERO:
		facing_direction = input_direction.normalized()
		var target_velocity := input_direction * max_speed
		velocity = velocity.move_toward(target_velocity, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)

	move_and_slide()


func _get_input_direction() -> Vector2:
	# Input.get_vector() automatically normalizes diagonal inputs (length > 1.0)
	# while preserving analog stick deadzones and partial tilt magnitudes.
	var direction := Input.get_vector(
		move_left_action,
		move_right_action,
		move_up_action,
		move_down_action
	)
	return direction.limit_length(1.0)
