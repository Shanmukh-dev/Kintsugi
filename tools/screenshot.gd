extends Node
## Dev helper: runs a level for a few seconds, serves one table, and saves screenshots.
##   godot --path . res://tools/screenshot.tscn -- <level path> <output folder>

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var level: String = args[0] if args.size() > 0 else "res://Scenes/main.tscn"
	var out: String = args[1] if args.size() > 1 else "user://"
	var scene: Node = load(level).instantiate()
	get_tree().root.add_child.call_deferred(scene)
	await get_tree().create_timer(7.0).timeout
	var player: Player = scene.get_node("World/Player")
	var table: Table = scene.get_node("World/Table1")
	player.global_position = table.global_position + Vector2(0, 26)
	await get_tree().create_timer(0.3).timeout
	_save(out + "/shot_1.png")
	await get_tree().create_timer(6.0).timeout
	_save(out + "/shot_2.png")
	get_tree().quit()


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
