extends Node
## Global signal bus. Systems emit and listen here instead of calling each other,
## so the kitchen, tables, HUD and (later) the day director stay independent.

## A waiter took an order at a table. Drinks go to the drinks station, food to the kitchen.
signal order_taken(table_id: int, dish: DishData)
## A dish finished cooking and is waiting on the pass.
signal dish_ready(table_id: int, dish: DishData)
## A dish reached its table.
signal dish_delivered(table_id: int, dish: DishData)
## A customer paid. amount includes the tip.
signal customer_paid(table_id: int, amount: int, tip: int)
## A customer left. happy is false if they ran out of patience.
## reason is &"order" (nobody took the order), &"food" (food too slow) or &"" when happy.
signal customer_left(table_id: int, happy: bool, reason: StringName)
## Today's money changed.
signal money_changed(money_today: int)
