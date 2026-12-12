extends CanvasLayer
## Grey-box HUD: money, clock, jar, served and lost counts, and the open orders.
## Becomes the paper-slip order rail and the truck clock in the art pass.

@onready var money_label: Label = $MoneyLabel
@onready var orders_label: Label = $OrdersLabel
@onready var clock_label: Label = $ClockLabel

## table_id -> dish display name, for orders taken but not yet delivered.
var _open_orders: Dictionary = {}
var _clock_text: String = ""
var _closing: bool = false


func _ready() -> void:
	Events.order_taken.connect(func(table_id: int, dish: DishData) -> void:
		_open_orders[table_id] = dish.display_name
		_refresh())
	Events.dish_delivered.connect(func(table_id: int, _dish: DishData) -> void:
		_open_orders.erase(table_id)
		_refresh())
	Events.customer_left.connect(func(table_id: int, _happy: bool, _reason: StringName) -> void:
		_open_orders.erase(table_id)
		_refresh.call_deferred())
	Events.money_changed.connect(func(_money: int) -> void: _refresh())
	Events.clock_changed.connect(func(hour: int, minute: int) -> void:
		_clock_text = "%02d:%02d" % [hour, minute]
		_refresh())
	Events.day_closing.connect(func() -> void:
		_closing = true
		_refresh())
	_refresh()


func _refresh() -> void:
	var jar := ""
	var chapter := GameFlow.current_chapter() if GameFlow.is_running() else null
	if chapter and chapter.jar_goal > 0:
		jar = "    jar %s / %s" % [GameState.format_yen(GameState.chapter_jar + GameState.money_today),
			GameState.format_yen(chapter.jar_goal)]
	money_label.text = "%s    served %d    left %d%s" % [
		GameState.format_yen(GameState.money_today), GameState.served_happy, GameState.left_unhappy, jar]
	clock_label.text = _clock_text + ("  closing" if _closing else "")
	var lines: Array[String] = ["Orders"]
	var ids := _open_orders.keys()
	ids.sort()
	for table_id in ids:
		lines.append("T%d  %s" % [table_id, _open_orders[table_id]])
	orders_label.text = "\n".join(lines) if ids.size() > 0 else ""
