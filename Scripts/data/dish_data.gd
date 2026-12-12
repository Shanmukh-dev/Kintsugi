class_name DishData
extends Resource
## One menu item. Edit the .tres files in Data/dishes to balance the game without code.

@export var id: StringName
@export var display_name: String = ""
## Shown in grey-box mode until real food sprites exist.
@export var color: Color = Color.WHITE
## Seconds on a burner. Ignored for drinks.
@export_range(0.5, 30.0, 0.5, "suffix:s") var cook_time: float = 4.0
@export_range(0, 10000, 10, "suffix:¥") var price: int = 500
## Drinks are poured by the player at the drinks station instead of cooked.
@export var is_drink: bool = false
