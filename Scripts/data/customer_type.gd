class_name CustomerType
extends Resource
## A kind of customer. Edit the .tres files in Data/customers to balance them.

@export var id: StringName
@export var display_name: String = ""
## Grey-box body colour until real sprites exist.
@export var color: Color = Color.WHITE
## Multiplies both patience timers. Above 1 = more patient.
@export_range(0.2, 3.0, 0.05) var patience_mult: float = 1.0
## Multiplies the menu price they pay.
@export_range(0.2, 3.0, 0.05) var pay_mult: float = 1.0
@export_range(1.0, 30.0, 0.5, "suffix:s") var eat_time: float = 6.0
