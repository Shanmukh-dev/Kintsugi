class_name TestBase
extends Node
## Shared helpers for the automated tests. Each test extends this and implements run().

var failures: int = 0
var scene: Node


func run() -> void:
	pass


func check(label: String, ok: bool) -> void:
	print(("  PASS  " if ok else "  FAIL  ") + label)
	if not ok:
		failures += 1


func wait_until(condition: Callable, timeout: float) -> bool:
	var start := Time.get_ticks_msec()
	while not condition.call():
		if Time.get_ticks_msec() - start > timeout * 1000.0:
			return false
		await get_tree().process_frame
	return true


func wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Loads a level as the current scene. day_path optionally overrides its DayData.
func load_level(path: String, day_path: String = "") -> Node:
	if scene and is_instance_valid(scene):
		scene.queue_free()
		await get_tree().process_frame
	GameState.reset()
	scene = load(path).instantiate()
	if not day_path.is_empty():
		(scene.find_child("DayDirector") as DayDirector).day_data = load(day_path)
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	return scene


func unload_level() -> void:
	if scene and is_instance_valid(scene):
		scene.queue_free()
	scene = null
	get_tree().paused = false
	for group in ["customers", "kids", "puddles"]:
		for n in get_tree().get_nodes_in_group(group):
			n.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Walks the player with the real movement keys, around tables via the bottom lane.
func walk_to(player: Player, target: Vector2) -> void:
	const LANE_Y := 320.0
	if absf(player.global_position.x - target.x) > 8.0:
		await _walk_straight(player, Vector2(player.global_position.x, LANE_Y))
		await _walk_straight(player, Vector2(target.x, LANE_Y))
	await _walk_straight(player, target)


func _walk_straight(player: Player, target: Vector2) -> void:
	var start := Time.get_ticks_msec()
	while player.global_position.distance_to(target) > 4.0 and Time.get_ticks_msec() - start < 8000:
		var direction := player.global_position.direction_to(target)
		_set_action("Right", direction.x > 0.3)
		_set_action("Left", direction.x < -0.3)
		_set_action("Down", direction.y > 0.3)
		_set_action("Up", direction.y < -0.3)
		await get_tree().physics_frame
	for action in ["Right", "Left", "Down", "Up"]:
		_set_action(action, false)
	for i in 10:
		await get_tree().physics_frame


func _set_action(action: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame
