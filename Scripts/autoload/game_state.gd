extends Node
## Everything that must survive between scenes and sessions: money, the savings jar,
## story choices, regulars, settings. Saved as JSON at the end of every day.

const SAVE_PATH: String = "user://save.json"
const SAVE_VERSION: int = 1

# --- Today (reset at the start of each day) ---------------------------------------
var money_today: int = 0
var served_happy: int = 0
var left_unhappy: int = 0
## Why customers left unhappy today, for Haru's end-of-day tip.
var leave_reasons: Dictionary = {}

# --- Progress (saved) --------------------------------------------------------------
## Index into the story flow, and the day within the current chapter.
var step_index: int = 0
var day_index: int = 0
## Yen in the jar for the current chapter (all days so far).
var chapter_jar: int = 0
## Yen earned over the whole game.
var lifetime_money: int = 0
## True once the current chapter's extra day has been added.
var extra_day_used: bool = false
## Story choices and flags from dialogue: name -> value (String).
var flags: Dictionary = {}
## Happy visits per regular id.
var regular_visits: Dictionary = {}
## Days in a row below the daily share of the jar goal (for Haru's "slower" offer).
var short_days_in_row: int = 0
## True once the "slower" offer was shown in this chapter.
var slower_offered: bool = false

# --- Settings (saved) --------------------------------------------------------------
## Story mode: no timers, customers never leave, the jar always counts as full.
var story_mode: bool = false
## Extra patience the player accepted from Haru's offer (0.0 to 0.3).
var patience_bonus: float = 0.0


func _ready() -> void:
	Events.customer_left.connect(_on_customer_left)


# --- Day -----------------------------------------------------------------------

func start_day() -> void:
	money_today = 0
	served_happy = 0
	left_unhappy = 0
	leave_reasons.clear()
	Events.money_changed.emit(money_today)


func add_money(amount: int) -> void:
	money_today += amount
	Events.money_changed.emit(money_today)


## Called by the DayDirector when a day ends. Moves today's money into the jar.
func end_day(daily_target: int) -> void:
	chapter_jar += money_today
	lifetime_money += money_today
	if daily_target > 0 and money_today < daily_target and not story_mode:
		short_days_in_row += 1
	else:
		short_days_in_row = 0


func record_regular_visit(regular_id: StringName) -> void:
	regular_visits[regular_id] = int(regular_visits.get(regular_id, 0)) + 1


func knows_regular(regular: RegularData) -> bool:
	return int(regular_visits.get(regular.id, 0)) >= RegularData.REMEMBER_AFTER_VISITS


func _on_customer_left(_table_id: int, happy: bool, reason: StringName) -> void:
	if happy:
		served_happy += 1
	else:
		left_unhappy += 1
		leave_reasons[reason] = int(leave_reasons.get(reason, 0)) + 1


func record_spill() -> void:
	leave_reasons[&"spill"] = int(leave_reasons.get(&"spill", 0)) + 1


# --- Chapters ------------------------------------------------------------------

func start_chapter() -> void:
	chapter_jar = 0
	day_index = 0
	extra_day_used = false
	slower_offered = false
	short_days_in_row = 0


## Haru's "Want to take it a bit slower?" — accepted from the ledger screen.
func accept_slower() -> void:
	patience_bonus = minf(patience_bonus + 0.1, 0.3)
	short_days_in_row = 0


func should_offer_slower() -> bool:
	return short_days_in_row >= 2 and not slower_offered and not story_mode


# --- Flags ---------------------------------------------------------------------

func set_flag(flag_name: String, value: String) -> void:
	flags[flag_name] = value


func get_flag(flag_name: String, default: String = "") -> String:
	return str(flags.get(flag_name, default))


# --- Save / load ---------------------------------------------------------------

func reset() -> void:
	start_day()
	step_index = 0
	day_index = 0
	chapter_jar = 0
	lifetime_money = 0
	extra_day_used = false
	flags.clear()
	regular_visits.clear()
	short_days_in_row = 0
	slower_offered = false
	patience_bonus = 0.0
	# story_mode is a setting: it survives New Game.


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"step_index": step_index,
		"day_index": day_index,
		"chapter_jar": chapter_jar,
		"lifetime_money": lifetime_money,
		"extra_day_used": extra_day_used,
		"flags": flags,
		"regular_visits": regular_visits,
		"short_days_in_row": short_days_in_row,
		"slower_offered": slower_offered,
		"story_mode": story_mode,
		"patience_bonus": patience_bonus,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))


## Returns false if there is no readable save.
func load_game() -> bool:
	if not has_save():
		return false
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return false
	step_index = int(data.get("step_index", 0))
	day_index = int(data.get("day_index", 0))
	chapter_jar = int(data.get("chapter_jar", 0))
	lifetime_money = int(data.get("lifetime_money", 0))
	extra_day_used = bool(data.get("extra_day_used", false))
	flags = data.get("flags", {})
	short_days_in_row = int(data.get("short_days_in_row", 0))
	slower_offered = bool(data.get("slower_offered", false))
	story_mode = bool(data.get("story_mode", false))
	patience_bonus = float(data.get("patience_bonus", 0.0))
	# JSON gives String keys; regular ids are StringNames in code.
	regular_visits.clear()
	var visits: Dictionary = data.get("regular_visits", {})
	for key in visits:
		regular_visits[StringName(key)] = int(visits[key])
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


## Formats yen with thousands separators: 12500 -> "¥12,500".
static func format_yen(amount: int) -> String:
	var digits := str(absi(amount))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if amount < 0 else "") + "¥" + digits + out
