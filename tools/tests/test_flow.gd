extends TestBase
## The whole game, start to finish, through GameFlow: every dialogue scene, every day,
## every ledger, the extra day, saving, Continue, and the ending.
## A bot reads dialogue (picks the last option at choices), and ends each service day
## early with a chosen amount of money, so the test takes about a minute.

## Money earned per day, in play order. Chapter 1's goal is ¥4,000 over 2 days:
## 500 + 500 leaves it short, so the extra day must appear; it earns 3,500.
const MONEY_PER_DAY: Array[int] = [500, 500, 3500, 5000, 5000, 0]

var visited: Array[String] = []
var days_played: Array[String] = []


func run() -> void:
	print("\n== Full game flow (title to ending)")
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.delete_save()
	GameFlow.new_game()
	var day_number := 0
	var continue_tested := false
	var start := Time.get_ticks_msec()
	while GameFlow.phase != GameFlow.Phase.END and Time.get_ticks_msec() - start < 240000:
		await get_tree().process_frame
		var current := get_tree().current_scene
		if current == null:
			continue
		match GameFlow.phase:
			GameFlow.Phase.DIALOGUE, GameFlow.Phase.DAY_INTRO, GameFlow.Phase.DAY_OUTRO:
				var box = current.get("_box")
				if box == null:
					continue
				var runner: DialogueRunner = box.runner
				if not runner.is_running:
					continue
				if visited.is_empty() or visited.back() != runner.dialogue_id:
					visited.append(runner.dialogue_id)
				if runner.is_waiting_for_choice():
					runner.choose(runner.current_options().size() - 1)
				else:
					runner.advance()
			GameFlow.Phase.SERVICE:
				var director := current.find_child("DayDirector") as DayDirector
				if director == null or not director.is_open or director.is_finished:
					continue
				days_played.append(String(director.day_data.id) + (" (extra)" if GameFlow.is_extra_day() else ""))
				await get_tree().process_frame
				GameState.money_today = MONEY_PER_DAY[mini(day_number, MONEY_PER_DAY.size() - 1)]
				day_number += 1
				director._finish()
			GameFlow.Phase.LEDGER:
				if not current.has_method("_unhandled_input") or current.get("_summary") == null:
					continue
				if not continue_tested and days_played.size() == 1:
					continue_tested = true
					await _check_continue()
				GameFlow.ledger_finished(false)
				await get_tree().process_frame

	check("reached the ending", GameFlow.phase == GameFlow.Phase.END)
	var expected_dialogue := ["prologue_lobby", "prologue_izakaya", "prologue_street", "ch1_day1_intro", "ch1_day2_intro",
		"ch1_day2_outro", "extra_day_intro", "draft_1", "ch2_day1_intro", "ch2_day2_intro", "ch2_day2_outro",
		"draft_2", "montage", "last_day_intro", "epilogue"]
	check("dialogue in the right order\n        got %s" % str(visited), visited == expected_dialogue)
	var expected_days := ["ch1_day1", "ch1_day2", "ch1_day2 (extra)", "ch2_day1", "ch2_day2", "last_day"]
	check("days in the right order, extra day after a short chapter 1\n        got %s" % str(days_played), days_played == expected_days)
	check("choices were recorded", GameState.get_flag("cross_street") == "no" and not GameState.get_flag("draft_1_text").is_empty())
	check("money reached the lifetime total (¥%d)" % GameState.lifetime_money, GameState.lifetime_money == 14500)
	check("save deleted at the end, so Continue is hidden", not GameState.has_save())
	await wait_seconds(0.3)
	process_mode = Node.PROCESS_MODE_INHERIT


## After the first ledger: the save on disk must resume at the right place.
func _check_continue() -> void:
	# The ledger saves only when it's left, so check the save made at chapter start.
	check("a save exists during the game", GameState.has_save())
	var data = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	check("save points at chapter 1 (step %d)" % int(data.step_index), int(data.step_index) == 3)
