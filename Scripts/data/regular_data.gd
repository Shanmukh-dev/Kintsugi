class_name RegularData
extends CustomerType
## A named regular. Works like a CustomerType (patience, pay, colour) plus a usual
## order and a few lines. After REMEMBER_AFTER_VISITS happy visits, the player can
## press R to send their usual order without asking.

const REMEMBER_AFTER_VISITS: int = 2

## What they always order.
@export var usual: DishData
## One of these is said (shown in a bubble) when their food arrives.
@export var lines: PackedStringArray = []
## Said when the player remembers their usual order.
@export var remembered_line: String = "You remembered!"
