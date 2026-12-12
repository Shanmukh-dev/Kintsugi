class_name TestSpawner
extends Node
## Temporary layer-4 spawner: seats a random customer at a free table every few
## seconds. Layer 5 replaces it with a DayDirector (day timer, rush waves, ledger).

@export var customer_scene: PackedScene
@export var menu: Array[DishData] = []
@export var customer_types: Array[CustomerType] = []
## Where customers walk in from and leave to.
@export var entrance: Marker2D
## Customers are added here (should be y-sorted with tables and the player).
@export var customers_root: Node2D
@export_range(0.5, 30.0, 0.5, "suffix:s") var first_delay: float = 1.5
@export_range(0.5, 30.0, 0.5, "suffix:s") var min_gap: float = 4.0
@export_range(0.5, 30.0, 0.5, "suffix:s") var max_gap: float = 9.0

var _time_to_next: float = 0.0


func _ready() -> void:
	_time_to_next = first_delay


func _process(delta: float) -> void:
	_time_to_next -= delta
	if _time_to_next > 0.0:
		return
	var free_tables := get_tree().get_nodes_in_group("tables").filter(
		func(t: Table) -> bool: return t.is_free())
	if free_tables.is_empty():
		_time_to_next = 1.0  # Try again soon.
		return
	spawn_at(free_tables.pick_random())
	_time_to_next = randf_range(min_gap, max_gap)


## Seats a customer at this table. Pass a dish to force the order (useful for tests).
func spawn_at(table: Table, dish: DishData = null) -> Customer:
	var customer: Customer = customer_scene.instantiate()
	customer.setup(customer_types.pick_random(), dish if dish else menu.pick_random(),
		entrance.global_position, table)
	table.seat_customer(customer)
	customers_root.add_child(customer)
	return customer
