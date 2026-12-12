extends Node
## Dev helper: saves screenshots of the grey-box screens.
##   godot --path . res://tools/ui_shots.tscn -- <output folder>

func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	(func() -> void: get_tree().current_scene = null).call_deferred()
	await get_tree().process_frame
	GameFlow.last_summary = {"title": "Chapter 1 · Day 2", "money": 1840, "tips": 260, "served": 6, "left": 2,
		"remembered": 1, "lanterns": 2, "jar": 2900, "jar_goal": 4000, "short_by": 160,
		"hint": Haru.TIPS[&"food"][0], "offer_slower": true}
	GameFlow.current_dialogue_id = "prologue_street"
	for screen in ["title", "dialogue_screen", "ledger_screen"]:
		var node: Node = load("res://Scenes/ui/%s.tscn" % screen).instantiate()
		get_tree().root.add_child(node)
		await get_tree().create_timer(2.5 if screen == "dialogue_screen" else 0.5).timeout
		if screen == "dialogue_screen":
			for i in 4:
				node._box.runner.advance()
			await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, screen])
		node.queue_free()
		await get_tree().process_frame
	get_tree().quit()
