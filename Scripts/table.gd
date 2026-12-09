extends Node2D
@onready var interactable: Area2D = $Interactable
var waiting: bool = false


func _ready() -> void:
	interactable.interact = _on_interact
	
func _on_interact():
	waiting = !waiting
	print("Order collected" if waiting else "Order served")
