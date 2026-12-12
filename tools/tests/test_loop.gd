extends TestBase
## Layers 1-4: serves customers end to end by pressing the real keys.

var player: Player
var kitchen: Kitchen
var drinks: DrinkStation
var wash: WashTub
var director: DayDirector
var component: Node


func run() -> void:
	print("\n== Serving loop (layers 1-4)")
	await load_level("res://Scenes/levels/truck_2_tables.tscn")
	player = scene.get_node("World/Player")
	kitchen = scene.get_node("World/Kitchen")
	drinks = scene.get_node("World/DrinkStation")
	wash = scene.get_node("World/WashTub")
	director = scene.get_node("DayDirector")
	component = player.get_node("InteractingComponent")
	director.set_process(false)  # We seat customers by hand.
	var t1: Table = scene.get_node("World/Table1")
	var t2: Table = scene.get_node("World/Table2")
	var curry: DishData = load("res://Data/dishes/curry.tres")
	var tea: DishData = load("res://Data/dishes/barley_tea.tres")
	var neighbour: CustomerType = load("res://Data/customers/neighbour.tres")

	# Full loop for food, using the real E key.
	var c1 := director.spawn_at(t1, curry)
	c1.type = neighbour
	check("customer starts arriving", c1.state == Customer.State.ARRIVING)
	await wait_until(func() -> bool: return c1.state == Customer.State.WAITING_ORDER, 15.0)
	check("customer sits and waits for order", c1.state == Customer.State.WAITING_ORDER)
	await walk_to(player, t1.global_position + Vector2(0, 26))
	check("prompt says Take order", component.get_target() != null and component.get_target().prompt_for(player) == "Take order")
	await press("ClickInteract")
	await wait_until(func() -> bool: return c1.state == Customer.State.WAITING_FOOD, 3.0)
	check("order taken with E", c1.state == Customer.State.WAITING_FOOD)
	await wait_until(func() -> bool: return kitchen.pass_plates.size() == 1, 10.0)
	check("kitchen cooked curry onto the pass", kitchen.pass_plates.size() == 1)
	await walk_to(player, kitchen.global_position + Vector2(0, 44))
	await press("ClickInteract")
	await wait_until(func() -> bool: return player.has_dish_for_table(1), 2.0)
	check("picked up plate for table 1", player.has_dish_for_table(1))
	await walk_to(player, t1.global_position + Vector2(0, 26))
	await press("ClickInteract")
	await wait_until(func() -> bool: return c1.state == Customer.State.EATING, 2.0)
	check("delivered, customer eating", c1.state == Customer.State.EATING)
	await wait_until(func() -> bool: return GameState.money_today > 0, 15.0)
	check("customer paid ¥600 plus mood tip (got %d)" % GameState.money_today, GameState.money_today >= 600)
	await wait_until(func() -> bool: return t1.state == Table.State.DIRTY, 2.0)
	await press("ClickInteract")
	await wait_until(func() -> bool: return player.has_dirty(), 2.0)
	check("cleared the table", player.has_dirty() and t1.state == Table.State.FREE)
	await walk_to(player, wash.global_position + Vector2(0, 32))
	await press("ClickInteract")
	await wait_until(func() -> bool: return not player.has_dirty(), 2.0)
	check("dropped dishes in the wash tub", not player.has_dirty())

	# Drinks are poured by the player.
	var c2 := director.spawn_at(t2, tea)
	await wait_until(func() -> bool: return c2.state == Customer.State.WAITING_ORDER, 15.0)
	await walk_to(player, t2.global_position + Vector2(0, 26))
	await press("ClickInteract")
	await wait_until(func() -> bool: return c2.state == Customer.State.WAITING_FOOD, 3.0)
	check("tea order went to the tea station", drinks.pending.size() == 1 and kitchen.queue.is_empty())
	await walk_to(player, drinks.global_position + Vector2(0, 32))
	await press("ClickInteract")
	await wait_until(func() -> bool: return player.has_dish_for_table(2), 4.0)
	check("poured tea", player.has_dish_for_table(2))
	await walk_to(player, t2.global_position + Vector2(0, 26))
	await press("ClickInteract")
	await wait_until(func() -> bool: return c2.state == Customer.State.EATING, 2.0)
	check("tea delivered", c2.state == Customer.State.EATING)

	# Bow restores patience once per mood step.
	await wait_until(func() -> bool: return t1.is_free(), 10.0)
	var c3 := director.spawn_at(t1, curry)
	await wait_until(func() -> bool: return c3.state == Customer.State.WAITING_ORDER, 15.0)
	await walk_to(player, t1.global_position + Vector2(0, 26))
	await wait_seconds(1.0)
	var before := c3.patience
	var mood_before := c3.mood()
	await press("Bow")
	check("bow restored patience (%.1f -> %.1f)" % [before, c3.patience], c3.patience > before + 1.0)
	check("that mood's bow is used up", c3._bowed_moods.has(mood_before))

	# Walk-out: nobody takes the order.
	await walk_to(player, Vector2(320, 320))
	var left_before := GameState.left_unhappy
	await wait_until(func() -> bool: return c3.state == Customer.State.LEAVING, 30.0)
	check("impatient customer left", c3.state == Customer.State.LEAVING)
	check("counted as left unhappy, reason 'order'", GameState.left_unhappy == left_before + 1 and GameState.leave_reasons.get(&"order", 0) >= 1)
	check("table free again (not dirty)", t1.state == Table.State.FREE)
	await unload_level()
