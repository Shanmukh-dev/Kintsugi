extends TestBase
## Layers 5, 6, 7, 10: dialogue, data integrity, saving, Haru, the day director,
## story mode, Remember, spills and the mop, and the in-level dialogue overlay.


func run() -> void:
	if OS.get_cmdline_user_args().has("overlay"):
		await _test_overlay()
		return
	print("\n== Dialogue format and runner")
	_test_dialogue()
	print("\n== Data integrity")
	_test_data()
	print("\n== Save and load")
	_test_save()
	print("\n== Haru's ledger voice")
	_test_haru()
	print("\n== A whole day, sped up (nobody serves)")
	await _test_day()
	print("\n== Story mode")
	await _test_story_mode()
	print("\n== Regulars and Remember")
	await _test_remember()
	print("\n== Running kids, spills and the mop")
	await _test_spill()
	print("\n== In-level dialogue (Michiko's order)")
	await _test_overlay()


func _test_dialogue() -> void:
	GameState.reset()
	DialogueLibrary.parse_text("""
=== t_block
@bg room
Haru: Hello, {name}.
Just narration: with a colon later.
? pick
- First option = one
- Second option = two
[if pick=two] Haru: You picked two.
[if pick!=two] Haru: Not two.
@set done yes
Haru: You said "{pick_text}".
""", "test")
	GameState.set_flag("name", "Tetsuo")
	var runner := DialogueRunner.new()
	var lines: Array[String] = []
	var backgrounds: Array[String] = []
	var finished := [false]
	runner.line_shown.connect(func(speaker: String, text: String) -> void: lines.append("%s|%s" % [speaker, text]))
	runner.background_changed.connect(func(key: String) -> void: backgrounds.append(key))
	runner.finished.connect(func(_id: String) -> void: finished[0] = true)
	runner.start("t_block")
	check("background command", backgrounds == ["room"])
	check("first line with {flag} filled", lines == ["Haru|Hello, Tetsuo."])
	runner.advance()
	check("narration with a later colon has no speaker", lines.back() == "|Just narration: with a colon later.")
	runner.advance()
	check("choice waits for an answer", runner.is_waiting_for_choice() and runner.current_options().size() == 2)
	runner.advance()
	check("advance does nothing during a choice", runner.is_waiting_for_choice())
	runner.choose(1)
	check("choice stored as flag and text", GameState.get_flag("pick") == "two" and GameState.get_flag("pick_text") == "Second option")
	check("matching [if] line shown, other skipped", lines.back() == "Haru|You picked two.")
	runner.advance()
	check("@set ran and quoted choice text", GameState.get_flag("done") == "yes" and lines.back() == "Haru|You said \"Second option\".")
	runner.advance()
	check("runner finished", finished[0] and not runner.is_running)
	var missing := DialogueRunner.new()
	var missing_done := [false]
	missing.finished.connect(func(_id: String) -> void: missing_done[0] = true)
	missing.start("does_not_exist")
	check("missing block still finishes (no hang)", missing_done[0])


func _test_data() -> void:
	DialogueLibrary.reload()
	var flow: StoryFlow = load(GameFlow.FLOW_PATH)
	var needed: Array[String] = []
	for step in flow.steps:
		if step.type == StoryStep.Type.DIALOGUE:
			needed.append(step.dialogue_id)
		elif step.type == StoryStep.Type.CHAPTER:
			check("chapter %s has days" % step.chapter.id, not step.chapter.days.is_empty())
			for day in step.chapter.days:
				for id in [day.intro_dialogue, day.outro_dialogue]:
					if not id.is_empty():
						needed.append(id)
				for visit in day.scripted:
					check("%s: scripted visit has a regular" % day.id, visit.regular != null)
					if not visit.order_dialogue.is_empty():
						needed.append(visit.order_dialogue)
				check("%s has a level with a DayDirector" % day.id,
					day.level_scene != null and day.level_scene.instantiate().find_child("DayDirector") != null)
				check("%s menu not empty" % day.id, not day.menu.is_empty())
				if not day.customer_types.is_empty():
					check("%s has an arrivals curve" % day.id, day.arrivals != null)
	var missing := needed.filter(func(id: String) -> bool: return not DialogueLibrary.has_block(id))
	check("every dialogue block in the running order exists %s" % ("" if missing.is_empty() else str(missing)), missing.is_empty())
	check("flow ends with END", flow.steps.back().type == StoryStep.Type.END)
	for regular_path in DirAccess.get_files_at("res://Data/regulars"):
		if regular_path.ends_with(".tres"):
			var regular: RegularData = load("res://Data/regulars/" + regular_path)
			check("regular %s has a usual order" % regular.id, regular.usual != null)


func _test_save() -> void:
	GameState.reset()
	GameState.step_index = 5
	GameState.day_index = 1
	GameState.chapter_jar = 4321
	GameState.set_flag("draft_1", "honest")
	GameState.record_regular_visit(&"goro")
	GameState.record_regular_visit(&"goro")
	GameState.story_mode = true
	GameState.save_game()
	GameState.reset()
	GameState.story_mode = false
	check("save file exists", GameState.has_save())
	check("load succeeds", GameState.load_game())
	check("progress restored", GameState.step_index == 5 and GameState.day_index == 1 and GameState.chapter_jar == 4321)
	check("flags restored", GameState.get_flag("draft_1") == "honest")
	check("regular visits restored (keys usable as ids)", GameState.knows_regular(load("res://Data/regulars/goro.tres")))
	check("story mode setting restored", GameState.story_mode)
	GameState.story_mode = false
	GameState.delete_save()
	check("delete save", not GameState.has_save())
	GameState.reset()


func _test_haru() -> void:
	check("3 lanterns at 90%+ happy", Haru.lanterns(9, 1) == 3)
	check("2 lanterns at 70%+", Haru.lanterns(7, 3) == 2)
	check("1 lantern below that", Haru.lanterns(2, 5) == 1)
	var tip := Haru.end_of_day_tip({"reasons": {&"food": 3, &"order": 1}})
	check("tip targets the most common problem (food)", Haru.TIPS[&"food"].has(tip))
	tip = Haru.end_of_day_tip({"reasons": {}})
	check("no problems -> praise", Haru.PRAISE.has(tip))


func _test_day() -> void:
	var day: DayData = load("res://Data/days/ch1_day1.tres").duplicate()
	day.duration = 40.0
	day.arrivals = day.arrivals.duplicate()
	for i in day.arrivals.point_count:
		day.arrivals.set_point_value(i, 9.0)
	await load_level("res://Scenes/levels/truck_2_tables.tscn")
	var director: DayDirector = scene.get_node("DayDirector")
	director.day_data = day
	director.is_open = false
	director.elapsed = 0.0
	director._last_minute = -1
	director._start_day()
	var times: Array[String] = []
	var closing := [false]
	var summary := {}
	var on_clock := func(h: int, m: int) -> void: times.append("%02d:%02d" % [h, m])
	var on_closing := func() -> void: closing[0] = true
	var on_end := func(s: Dictionary) -> void: summary.merge(s)
	Events.clock_changed.connect(on_clock)
	Events.day_closing.connect(on_closing)
	Events.day_ended.connect(on_end)
	await wait_until(func() -> bool: return not summary.is_empty(), 90.0)
	Events.clock_changed.disconnect(on_clock)
	Events.day_closing.disconnect(on_closing)
	Events.day_ended.disconnect(on_end)
	check("clock starts at opening", not times.is_empty() and times[0] == "11:00")
	check("clock reaches the evening (last %s)" % (times.back() if not times.is_empty() else "-"), not times.is_empty() and times.back() >= "19:30")
	check("closing time announced", closing[0])
	check("day ended after the last customer left", not summary.is_empty())
	check("Goro's scripted visit happened", director._pending_scripted.is_empty())
	check("customers came and left unserved (left %d)" % int(summary.get("left", 0)), int(summary.get("left", 0)) >= 2 and int(summary.get("served", 0)) == 0)
	check("summary has ledger keys", summary.has_all(["title", "money", "lanterns", "hint", "jar", "short_by", "offer_slower"]))
	check("Haru's tip is about orders", Haru.TIPS[&"order"].has(summary.get("hint", "")))
	check("adaptive difficulty eased off (ease %.2f)" % director.ease, director.ease > 0.0)
	check("tray capacity set from the day", (scene.get_node("World/Player") as Player).tray_capacity == day.tray_capacity)
	await unload_level()


func _test_story_mode() -> void:
	await load_level("res://Scenes/levels/truck_2_tables.tscn")
	GameState.story_mode = true
	var director: DayDirector = scene.get_node("DayDirector")
	director.set_process(false)
	var c := director.spawn_at(scene.get_node("World/Table1"))
	await wait_until(func() -> bool: return c.state == Customer.State.WAITING_ORDER, 15.0)
	await wait_seconds(14.0)
	check("in story mode, a waiting customer never leaves", c.state == Customer.State.WAITING_ORDER)
	check("no bow needed in story mode", not c.can_be_bowed_to(null))
	GameState.story_mode = false
	await unload_level()


func _test_remember() -> void:
	await load_level("res://Scenes/levels/truck_2_tables.tscn")
	var director: DayDirector = scene.get_node("DayDirector")
	director.set_process(false)
	var player: Player = scene.get_node("World/Player")
	var table: Table = scene.get_node("World/Table1")
	var goro: RegularData = load("res://Data/regulars/goro.tres")
	var onigiri: DishData = load("res://Data/dishes/onigiri.tres")
	var c := director.spawn_at(table, onigiri, goro)
	await wait_until(func() -> bool: return c.state == Customer.State.WAITING_ORDER, 15.0)
	await walk_to(player, table.global_position + Vector2(0, 26))
	check("a new regular can't be remembered yet", not c.can_be_remembered(player))
	await press("Remember")
	check("R does nothing for a stranger", c.state == Customer.State.WAITING_ORDER)
	GameState.record_regular_visit(&"goro")
	GameState.record_regular_visit(&"goro")
	check("after 2 visits the prompt mentions R", c.prompt_for(player).contains("R"))
	await press("Remember")
	check("R sends the usual instantly", c.state == Customer.State.WAITING_FOOD and c.was_remembered)
	check("usual order is curry, not what was asked", c.order.id == &"curry")
	await unload_level()


func _test_spill() -> void:
	await load_level("res://Scenes/levels/cafe_4_tables.tscn")
	var director: DayDirector = scene.get_node("DayDirector")
	director.set_process(false)
	var player: Player = scene.get_node("World/Player")
	var kitchen: Kitchen = scene.get_node("World/Kitchen")
	var curry: DishData = load("res://Data/dishes/curry.tres")
	player.add_dish(curry, 3)
	var kid: Kid = load("res://Prefabs/kid.tscn").instantiate()
	kid.position = player.global_position
	kid.exit_position = Vector2(660, 330)
	scene.get_node("World").add_child(kid)
	await wait_until(func() -> bool: return not player.has_dish_for_table(3), 3.0)
	check("running into a kid spilled the plate", not player.has_dish_for_table(3))
	check("kitchen re-cooks it at the front of the queue", not kitchen.queue.is_empty() and kitchen.queue[0].table_id == 3 \
		or kitchen.cooking.any(func(j: Dictionary) -> bool: return j.table_id == 3))
	check("spill recorded for Haru's tip", GameState.leave_reasons.get(&"spill", 0) == 1)
	var puddles := get_tree().get_nodes_in_group("puddles")
	check("a puddle appeared", puddles.size() == 1)
	if puddles.is_empty():
		await unload_level()
		return
	kid.queue_free()
	var puddle: Puddle = puddles[0]
	await walk_to(player, Vector2(player.global_position.x + 30, player.global_position.y))
	await walk_to(player, puddle.global_position + Vector2(0, 3))
	check("standing in the puddle slows Tetsuo", player.speed_multiplier < 1.0)
	await press("ClickInteract")
	var puddle_ref: WeakRef = weakref(puddle)
	await wait_until(func() -> bool: return puddle_ref.get_ref() == null, 3.0)
	check("mopped (prompt was Mop)", puddle_ref.get_ref() == null)
	check("speed back to normal", player.speed_multiplier == 1.0)
	await unload_level()


func _test_overlay() -> void:
	await load_level("res://Scenes/levels/cafe_4_tables.tscn", "res://Data/days/last_day.tres")
	process_mode = Node.PROCESS_MODE_ALWAYS
	var director: DayDirector = scene.get_node("DayDirector")
	director.set_process(false)
	GameState.set_flag("draft_1_text", "I'm sorry I wasn't there.")
	var player: Player = scene.get_node("World/Player")
	var table: Table = scene.get_node("World/Table3")  # Reachable from the bottom lane.
	var michiko: RegularData = load("res://Data/regulars/michiko.tres")
	var c := director.spawn_at(table, null, michiko)
	c.order = michiko.usual
	c.order_dialogue = "last_day_michiko_order"
	await wait_until(func() -> bool: return c.state == Customer.State.WAITING_ORDER, 15.0)
	check("last day: no patience timer", not c.timers_enabled)
	await walk_to(player, table.global_position + Vector2(0, 26))
	await press("ClickInteract")
	await wait_until(func() -> bool: return get_tree().paused, 2.0)
	check("taking Michiko's order opens dialogue and pauses the level", get_tree().paused)
	var overlay = get_tree().get_first_node_in_group("dialogue_overlay")
	var runner: DialogueRunner = overlay._box.runner
	var lines: Array[String] = []
	runner.line_shown.connect(func(_s: String, t: String) -> void: lines.append(t))
	var guard := 0
	while runner.is_running and not runner.is_waiting_for_choice() and guard < 20:
		runner.advance()
		guard += 1
	check("draft line quoted back", lines.any(func(t: String) -> bool: return t.contains("I'm sorry I wasn't there.")))
	runner.choose(1)
	while runner.is_running and guard < 40:
		runner.advance()
		guard += 1
	await wait_until(func() -> bool: return not get_tree().paused, 2.0)
	check("choice saved: remembered the carrots", GameState.get_flag("michiko_order") == "remembered")
	check("level unpaused, order sent", not get_tree().paused and c.state == Customer.State.WAITING_FOOD)
	process_mode = Node.PROCESS_MODE_INHERIT
	await unload_level()
