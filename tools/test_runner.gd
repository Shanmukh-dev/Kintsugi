extends Node
## Runs every automated test and quits with exit code 0 (all passed) or 1.
##   godot --headless --path . res://tools/test_runner.tscn
## Takes about 3 minutes. Prints PASS/FAIL per check.

const TESTS: Array[String] = [
	"res://tools/tests/test_loop.gd",
	"res://tools/tests/test_systems.gd",
	"res://tools/tests/test_flow.gd",
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run_all.call_deferred()


func _enter_tree() -> void:
	# GameFlow changes scenes during the flow test; don't let it free the runner.
	(func() -> void: get_tree().current_scene = null).call_deferred()


func _run_all() -> void:
	var total_failures := 0
	# Optional filter: godot ... res://tools/test_runner.tscn -- systems
	var only: Array = Array(OS.get_cmdline_user_args())
	for path in TESTS:
		if not only.is_empty() and not only.any(func(name: String) -> bool: return path.contains(name)):
			continue
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			print("\n  FAIL  could not load %s (see the error above)" % path)
			total_failures += 1
			continue
		var test: TestBase = script.new()
		add_child(test)
		await test.run()
		total_failures += test.failures
		test.queue_free()
		await get_tree().process_frame
	GameState.delete_save()
	# Free leftover scenes so Godot doesn't print "leaked at exit" noise.
	get_tree().paused = false
	for child in get_tree().root.get_children():
		if child != self and not child.name in ["Events", "GameState", "GameFlow"]:
			child.queue_free()
	for i in 3:
		await get_tree().process_frame
	print("\n%s: %d check(s) failed" % ["FAIL" if total_failures else "ALL PASSED", total_failures])
	get_tree().quit(1 if total_failures else 0)
