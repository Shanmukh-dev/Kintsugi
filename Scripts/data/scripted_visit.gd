class_name ScriptedVisit
extends Resource
## A customer who must appear on a day at a set time: a story beat such as
## Goro reporting on the tower, or Michiko on the last day.

## When in the day they arrive, from 0.0 (opening) to 1.0 (closing).
@export_range(0.0, 1.0, 0.01) var at_fraction: float = 0.5
@export var regular: RegularData
## Leave empty to order the regular's usual.
@export var dish: DishData
## Prefer this table (0 = any free table). They wait until a table is free.
@export var table_id: int = 0
## Dialogue played when the player takes their order (in-level overlay). Empty = none.
@export var order_dialogue: String = ""
## Said in a bubble when their food arrives. Empty = one of the regular's lines.
@export var bark: String = ""
