class_name Interactable
extends Area2D
## Something the player can use: a table, the pass, the drinks station, the wash tub.
## The owner fills in the Callables below. The player's InteractingComponent picks
## the nearest usable one and runs it on E, or on a mouse click on this area.

signal clicked(interactable: Interactable)

## Fallback prompt when get_prompt is not set.
@export var interact_name: String = ""
@export var is_interactable: bool = true

## Runs the action. Receives the Player. May await: the player is frozen until it returns.
var interact: Callable = func(_player: Player) -> void: pass
## Optional. (player) -> bool. Can this player use it right now?
var can_use: Callable = Callable()
## Optional. (player) -> String. Prompt shown above the player.
var get_prompt: Callable = Callable()
## Optional. (player) -> void. Called when the player bows nearby.
var bow: Callable = Callable()
## Optional. (player) -> bool. Would a bow do anything right now?
var can_bow: Callable = Callable()
## Optional. (player) -> void. Called on Remember (R): send a regular's usual order.
var remember: Callable = Callable()
## Optional. (player) -> bool. Would Remember do anything right now?
var can_remember: Callable = Callable()


func is_usable_by(player: Player) -> bool:
	if not is_interactable:
		return false
	if can_use.is_valid():
		return can_use.call(player)
	return true


func prompt_for(player: Player) -> String:
	if get_prompt.is_valid():
		return get_prompt.call(player)
	return interact_name


func is_bowable_by(player: Player) -> bool:
	if not bow.is_valid():
		return false
	if can_bow.is_valid():
		return can_bow.call(player)
	return true


func is_rememberable_by(player: Player) -> bool:
	return remember.is_valid() and can_remember.is_valid() and can_remember.call(player)


func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	# Mouse clicks only. The keyboard key is handled by the InteractingComponent,
	# because Area2D input events only receive pointer events.
	if event is InputEventMouseButton and event.is_action_pressed("ClickInteract") and is_interactable:
		get_viewport().set_input_as_handled()
		clicked.emit(self)
