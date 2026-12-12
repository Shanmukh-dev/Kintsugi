extends Node
## Everything that must survive between scenes: money, day, counts.
## Saving to disk comes in layer 6.

var day: int = 1
var money_today: int = 0
## The savings jar for the current chapter (carry-over lands in layer 6).
var jar_total: int = 0
var served_happy: int = 0
var left_unhappy: int = 0
## Why customers left unhappy today, for Haru's end-of-day tip (layer 10).
var leave_reasons: Dictionary = {}


func _ready() -> void:
	Events.customer_left.connect(_on_customer_left)


func add_money(amount: int) -> void:
	money_today += amount
	Events.money_changed.emit(money_today)


func start_new_day() -> void:
	jar_total += money_today
	money_today = 0
	served_happy = 0
	left_unhappy = 0
	leave_reasons.clear()
	day += 1
	Events.money_changed.emit(money_today)


func _on_customer_left(_table_id: int, happy: bool, reason: StringName) -> void:
	if happy:
		served_happy += 1
	else:
		left_unhappy += 1
		leave_reasons[reason] = leave_reasons.get(reason, 0) + 1


## Formats yen with thousands separators: 12500 -> "¥12,500".
static func format_yen(amount: int) -> String:
	var digits := str(absi(amount))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if amount < 0 else "") + "¥" + digits + out
