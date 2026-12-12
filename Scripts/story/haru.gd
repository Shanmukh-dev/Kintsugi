class_name Haru
extends RefCounted
## Haru's end-of-day voice: lanterns and one useful tip, picked from what actually
## went wrong. Written to encourage, never to scold. Writers: edit the lines here.

const TIPS := {
	&"order": [
		"People waited a long time before anyone took their order. A quick bow buys time when you're busy.",
		"Greet new tables first, even if you can't serve them yet. Q to bow, remember?",
	],
	&"food": [
		"The counter got crowded. Grab plates on your way past.",
		"Food sat waiting today. Try picking up two plates at once.",
	],
	&"spill": [
		"Those kids again! Walk around them when your hands are full.",
		"A spill costs more than a detour. Mind the little ones.",
	],
}

const PRAISE := [
	"Everyone left smiling today. Dad would have liked you.",
	"Not one unhappy face. How do you do that?",
	"Good day. Same again tomorrow?",
]

const STORY_MODE_LINES := [
	"Another good day. Thank you, Tetsuo.",
]


## 1 to 3 lanterns from the share of customers who left happy.
static func lanterns(served: int, left: int) -> int:
	var total := served + left
	if total == 0:
		return 1
	var share := served / float(total)
	if share >= 0.9:
		return 3
	if share >= 0.7:
		return 2
	return 1


## One tip for the most common problem today, or praise if there was none.
static func end_of_day_tip(summary: Dictionary) -> String:
	if summary.get("story_mode", false):
		return STORY_MODE_LINES.pick_random()
	var reasons: Dictionary = summary.get("reasons", {})
	var worst: StringName = &""
	var worst_count := 0
	for reason in reasons:
		if int(reasons[reason]) > worst_count and TIPS.has(reason):
			worst = reason
			worst_count = int(reasons[reason])
	if worst_count == 0:
		return PRAISE.pick_random()
	return TIPS[worst].pick_random()
