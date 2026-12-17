extends Node
## Global signal bus. Systems emit and listen here instead of calling each other,
## so gameplay (backend) and screens/art (frontend) stay independent.
## Frontend code should only need these signals plus GameState and GameFlow.

# --- Service -------------------------------------------------------------------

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
## A carried item fell (the player bumped into a running child).
signal spill(table_id: int, dish: DishData, at: Vector2)
## A puddle was mopped up.
signal puddle_mopped(at: Vector2)
## The player sent a regular's usual order with Remember (R).
signal regular_remembered(regular_id: StringName)
## A customer says something. Frontend: show a speech bubble over them.
signal bark(speaker: Node2D, text: String)

# --- Day -----------------------------------------------------------------------

signal day_started(day: DayData)
## In-game clock, once per in-game minute.
signal clock_changed(hour: int, minute: int)
## Closing time: no new customers; the day ends when the last one leaves.
signal day_closing()
## The day is over. summary: see DayDirector.build_summary() for the keys.
signal day_ended(summary: Dictionary)

# --- Story ---------------------------------------------------------------------

## Something in a level wants a dialogue played over it (e.g. Michiko's order).
## The in-level DialogueOverlay plays it and emits dialogue_overlay_finished.
signal dialogue_requested(dialogue_id: String)
signal dialogue_overlay_finished(dialogue_id: String)
