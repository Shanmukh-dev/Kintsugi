extends Node2D

@onready var interact_label: Label = $InteractLabel
var current_interactions = []
var can_interact := true


func _process(_delta: float) -> void:
	if current_interactions and can_interact:
		current_interactions.sort_custom(_sort_interactions)
		
		if current_interactions[0].is_interactable:
			interact_label.text = current_interactions[0].interact_name
			interact_label.show()
		else:
			interact_label.hide()
	else:
		interact_label.hide()
		
func _sort_interactions(area1, area2):
	var area1_dist = global_position.distance_to(area1.global_position)
	var area2_dist = global_position.distance_to(area2.global_position)
	
	return area1_dist < area2_dist 


func _on_interactable_clicked(interactable: Area2D) -> void:
	if not can_interact or not interactable.is_interactable:
		return
	if interactable not in current_interactions:
		return

	can_interact = false
	await interactable.interact.call()
	can_interact = true


func _on_area_2d_area_entered(area: Area2D) -> void:
	print("entered area")
	current_interactions.push_back(area)
	if area.has_signal("clicked") and not area.clicked.is_connected(_on_interactable_clicked):
		area.clicked.connect(_on_interactable_clicked)


func _on_area_2d_area_exited(area: Area2D) -> void:
	current_interactions.erase(area)
	if area.has_signal("clicked") and area.clicked.is_connected(_on_interactable_clicked):
		area.clicked.disconnect(_on_interactable_clicked)
