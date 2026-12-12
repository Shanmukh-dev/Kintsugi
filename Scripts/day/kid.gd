class_name Kid
extends Node2D
## A child running around the floor (Chapter 2 on). Bumping into one while carrying
## food spills the top plate. Runs between random points, then leaves.

const SPEED: float = 55.0
const HIT_RADIUS: float = 11.0
const HIT_COOLDOWN: float = 1.5

## Rectangle of the floor the kid may run in (set by the DayDirector).
var area: Rect2 = Rect2(90, 100, 460, 230)
var exit_position: Vector2
var lifetime: float = 12.0

var _target: Vector2
var _cooldown: float = 0.0
var _leaving: bool = false


func _ready() -> void:
	add_to_group("kids")
	_pick_target()


func _process(delta: float) -> void:
	lifetime -= delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	if lifetime <= 0.0 and not _leaving:
		_leaving = true
		_target = exit_position
	global_position = global_position.move_toward(_target, SPEED * delta)
	if global_position.distance_to(_target) < 2.0:
		if _leaving:
			queue_free()
			return
		_pick_target()
	_check_player()
	queue_redraw()


func _check_player() -> void:
	if _cooldown > 0.0:
		return
	for player in get_tree().get_nodes_in_group("player"):
		var p := player as Player
		if p and p.global_position.distance_to(global_position) < HIT_RADIUS and p.is_carrying_food():
			p.spill_top_dish()
			_cooldown = HIT_COOLDOWN


func _pick_target() -> void:
	_target = Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))


func _draw() -> void:
	draw_rect(Rect2(-3, -10, 6, 10), Color(0.95, 0.55, 0.35))
	draw_circle(Vector2(0, -12), 2.5, Color(0.93, 0.78, 0.65))
