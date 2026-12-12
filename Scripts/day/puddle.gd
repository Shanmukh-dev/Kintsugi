class_name Puddle
extends Node2D
## Left behind by a spill. Slows anyone walking through it until it is mopped.
## Tetsuo mops fast: he spent a year cleaning hotel floors.

const MOP_TIME: float = 1.0
const SLOW_MULTIPLIER: float = 0.5
const RADIUS: float = 9.0

@onready var interactable: Interactable = $Interactable
@onready var slow_area: Area2D = $SlowArea

var _mopping: float = -1.0


func _ready() -> void:
	add_to_group("puddles")
	interactable.interact_name = "Mop"
	interactable.interact = _on_mop
	slow_area.body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			(body as Player).speed_multiplier = SLOW_MULTIPLIER)
	slow_area.body_exited.connect(func(body: Node2D) -> void:
		if body is Player:
			(body as Player).speed_multiplier = 1.0)


func _on_mop(player: Player) -> void:
	_mopping = 0.0
	var tween := create_tween()
	tween.tween_property(self, "_mopping", 1.0, MOP_TIME)
	await tween.finished
	player.speed_multiplier = 1.0
	Events.puddle_mopped.emit(global_position)
	queue_free()


func _process(_delta: float) -> void:
	if _mopping >= 0.0:
		queue_redraw()


func _draw() -> void:
	var shrink := 1.0 - maxf(_mopping, 0.0)
	draw_circle(Vector2.ZERO, RADIUS * shrink, Color(0.55, 0.7, 0.85, 0.7))
