extends CanvasLayer
## Grey-box HUD: money, served and lost counts, and the open orders.
## Becomes the paper-slip order rail and handwritten ledger in layer 8.

@onready var money_label: Label = $MoneyLabel
@onready var orders_label: Label = $OrdersLabel

## table_id -> dish display name, for orders taken but not yet delivered.
var _open_orders: Dictionary = {}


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
	_refresh()


func _refresh() -> void:
	money_label.text = "%s    served %d    left %d" % [
		GameState.format_yen(GameState.money_today), GameState.served_happy, GameState.left_unhappy]
	var lines: Array[String] = ["Orders"]
	var ids := _open_orders.keys()
	ids.sort()
	for table_id in ids:
		lines.append("T%d  %s" % [table_id, _open_orders[table_id]])
	orders_label.text = "\n".join(lines) if ids.size() > 0 else ""
