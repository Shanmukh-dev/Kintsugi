extends Node2D
## Lives on the player. Tracks interactables in reach, shows a prompt for the nearest
## usable one, runs it on E (or a mouse click on it) and bows on Q.

@onready var interact_label: Label = $InteractLabel

var current_interactions: Array[Interactable] = []
var can_interact: bool = true
var player: Player


func _ready() -> void:
	player = get_parent() as Player
	interact_label.hide()


func _process(_delta: float) -> void:
	var target := get_target()
	if target and can_interact:
		interact_label.text = target.prompt_for(player)
		interact_label.show()
	else:
		interact_label.hide()


## The nearest interactable in reach that the player can use right now.
func get_target() -> Interactable:
	return _nearest(func(i: Interactable) -> bool: return i.is_usable_by(player))


## The nearest interactable in reach where Remember (R) would work.
func get_remember_target() -> Interactable:
	return _nearest(func(i: Interactable) -> bool: return i.is_rememberable_by(player))


## The nearest interactable in reach where a bow would help.
func get_bow_target() -> Interactable:
	return _nearest(func(i: Interactable) -> bool: return i.is_bowable_by(player))


func _nearest(filter: Callable) -> Interactable:
	var best: Interactable = null
	var best_distance := INF
	for interactable in current_interactions:
		if not is_instance_valid(interactable) or not filter.call(interactable):
			continue
		var distance := global_position.distance_squared_to(interactable.global_position)
		if distance < best_distance:
			best = interactable
			best_distance = distance
	return best


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		return  # Mouse clicks arrive through Interactable.clicked instead.
	if event.is_action_pressed("ClickInteract"):
		var target := get_target()
		if target:
			get_viewport().set_input_as_handled()
			run_interaction(target)
	elif event.is_action_pressed("Bow"):
		get_viewport().set_input_as_handled()
		try_bow()
	elif event.is_action_pressed("Remember"):
		var target := get_remember_target()
		if target and can_interact:
			get_viewport().set_input_as_handled()
			target.remember.call(player)


func try_bow() -> void:
	if not can_interact or player.is_bowing():
		return
	player.play_bow()
	var target := get_bow_target()
	if target:
		target.bow.call(player)


func run_interaction(target: Interactable) -> void:
	if not can_interact:
		return
	can_interact = false
	player.is_busy = true
	await target.interact.call(player)
	player.is_busy = false
	can_interact = true


func _on_interactable_clicked(interactable: Interactable) -> void:
	if interactable in current_interactions and interactable.is_usable_by(player):
		run_interaction(interactable)


func _on_area_2d_area_entered(area: Area2D) -> void:
	var interactable := area as Interactable
	if interactable == null or interactable in current_interactions:
		return
	current_interactions.push_back(interactable)
	if not interactable.clicked.is_connected(_on_interactable_clicked):
		interactable.clicked.connect(_on_interactable_clicked)


func _on_area_2d_area_exited(area: Area2D) -> void:
	var interactable := area as Interactable
	if interactable == null:
		return
	current_interactions.erase(interactable)
	if interactable.clicked.is_connected(_on_interactable_clicked):
		interactable.clicked.disconnect(_on_interactable_clicked)
