class_name ChapterData
extends Resource
## A chapter: its days and the savings-jar goal that must be reached over all of them.
## A bad day can be made up on a later day; if the jar is still short after the last
## day, extra_day is played once (it should be a little gentler).

@export var id: StringName
@export var title: String = ""
@export var days: Array[DayData] = []
## Yen the jar should hold by the end of the chapter. 0 = no goal (e.g. the last day).
@export_range(0, 1000000, 100, "suffix:¥") var jar_goal: int = 0
## Played once if the jar is short after the last day. Empty = repeat the last day, gentler.
@export var extra_day: DayData
