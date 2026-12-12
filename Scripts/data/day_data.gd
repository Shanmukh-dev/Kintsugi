class_name DayData
extends Resource
## One working day. Every number that shapes a day lives here, so balancing
## happens in the .tres files under Data/days, not in code.

@export var id: StringName
## Shown on the ledger, e.g. "Chapter 1 · Day 1".
@export var title: String = ""
## The room this day is played in.
@export var level_scene: PackedScene

@export_group("Clock")
## Real seconds from opening to closing.
@export_range(10.0, 900.0, 5.0, "suffix:s") var duration: float = 240.0
@export_range(0, 23) var open_hour: int = 11
@export_range(1, 24) var close_hour: int = 20

@export_group("Customers")
## Arrivals per minute across the day (x = 0 opening .. 1 closing). Shape the rushes here.
@export var arrivals: Curve
@export var menu: Array[DishData] = []
@export var customer_types: Array[CustomerType] = []
## Regulars who may drop in on their own, and how likely an arrival is one of them.
@export var regulars: Array[RegularData] = []
@export_range(0.0, 1.0, 0.05) var regular_chance: float = 0.25
## Story visits at fixed times.
@export var scripted: Array[ScriptedVisit] = []
## Multiplies all patience on this day (extra days use more than 1).
@export_range(0.3, 3.0, 0.05) var patience_mult: float = 1.0
## False on the last day: nobody runs out of patience.
@export var timers_enabled: bool = true
## If true, the day only closes once every scripted visit has happened.
@export var wait_for_scripted: bool = false

@export_group("Hazards")
## Children who run around the floor. Carrying plates into one spills the top plate.
@export_range(0, 4) var max_kids: int = 0
## Chance per second that a new child appears (when below max_kids).
@export_range(0.0, 1.0, 0.01) var kid_chance_per_second: float = 0.03

@export_group("Player")
@export_range(1, 6) var tray_capacity: int = 2

@export_group("Story")
## Dialogue played before the day starts and after the ledger. Empty = none.
@export var intro_dialogue: String = ""
@export var outro_dialogue: String = ""
