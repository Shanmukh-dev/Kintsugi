extends Node
## Runs the game in order, following Data/story/flow.tres:
## dialogue scenes, chapters (each day: intro dialogue -> service -> ledger -> outro),
## the extra day when the jar is short, saving after every day, and the ending.
##
## Frontend screens call back into this:
##   dialogue screen  -> GameFlow.dialogue_finished()
##   ledger screen    -> GameFlow.ledger_finished(accepted_slower)
##   title screen     -> GameFlow.new_game() / GameFlow.continue_game()
##   end screen       -> GameFlow.quit_to_title()

enum Phase { NONE, DIALOGUE, DAY_INTRO, SERVICE, LEDGER, DAY_OUTRO, END }

const FLOW_PATH: String = "res://Data/story/flow.tres"
const TITLE_SCENE: String = "res://Scenes/ui/title.tscn"
const DIALOGUE_SCENE: String = "res://Scenes/ui/dialogue_screen.tscn"
const LEDGER_SCENE: String = "res://Scenes/ui/ledger_screen.tscn"
const END_SCENE: String = "res://Scenes/ui/end_screen.tscn"
## Extra days are this much more patient than the chapter's last day.
const EXTRA_DAY_PATIENCE: float = 1.25

signal phase_changed(phase: Phase)

var flow: StoryFlow
var phase: Phase = Phase.NONE
## The dialogue block the dialogue screen should play.
var current_dialogue_id: String = ""
## The last day's summary, for the ledger screen.
var last_summary: Dictionary = {}

var _running: bool = false
## When a level is run on its own (F6), the ledger returns to it.
var _standalone_level: String = ""


func _ready() -> void:
	flow = load(FLOW_PATH)
	Events.day_ended.connect(_on_day_ended)


func is_running() -> bool:
	return _running


# --- Starting ----------------------------------------------------------------------

func new_game() -> void:
	GameState.reset()
	_running = true
	if current_step() and current_step().type == StoryStep.Type.CHAPTER:
		GameState.start_chapter()
	_enter_step()


## Returns false if there is no save to continue.
func continue_game() -> bool:
	if not GameState.load_game():
		return false
	_running = true
	_enter_step()
	return true


func quit_to_title() -> void:
	_running = false
	_set_phase(Phase.NONE)
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)


# --- Where are we ------------------------------------------------------------------

func current_step() -> StoryStep:
	if flow == null or GameState.step_index >= flow.steps.size():
		return null
	return flow.steps[GameState.step_index]


func current_chapter() -> ChapterData:
	var step := current_step()
	return step.chapter if step and step.type == StoryStep.Type.CHAPTER else null


## The day being played. Past the chapter's last day, this is the extra day.
func current_day() -> DayData:
	var chapter := current_chapter()
	if chapter == null:
		return null
	if GameState.day_index < chapter.days.size():
		return chapter.days[GameState.day_index]
	if chapter.extra_day:
		return chapter.extra_day
	var extra: DayData = chapter.days.back().duplicate()
	extra.title = chapter.days.back().title + " (extra day)"
	extra.patience_mult *= EXTRA_DAY_PATIENCE
	extra.scripted = []
	extra.intro_dialogue = "extra_day_intro" if DialogueLibrary.has_block("extra_day_intro") else ""
	extra.outro_dialogue = ""
	return extra


func is_extra_day() -> bool:
	var chapter := current_chapter()
	return chapter != null and GameState.day_index >= chapter.days.size()


# --- Steps -------------------------------------------------------------------------

func _enter_step() -> void:
	var step := current_step()
	if step == null or step.type == StoryStep.Type.END:
		_go_to_end()
		return
	match step.type:
		StoryStep.Type.DIALOGUE:
			_play_dialogue(step.dialogue_id, Phase.DIALOGUE)
		StoryStep.Type.CHAPTER:
			_start_day_intro()


func _next_step() -> void:
	GameState.step_index += 1
	GameState.day_index = 0
	var step := current_step()
	if step and step.type == StoryStep.Type.CHAPTER:
		GameState.start_chapter()
	GameState.save_game()
	_enter_step()


func _start_day_intro() -> void:
	var day := current_day()
	if day.intro_dialogue.is_empty():
		_start_service()
	else:
		_play_dialogue(day.intro_dialogue, Phase.DAY_INTRO)


func _start_service() -> void:
	var day := current_day()
	var level: Node = day.level_scene.instantiate()
	var director := level.find_child("DayDirector") as DayDirector
	if director:
		director.day_data = day
	else:
		push_error("Level %s has no DayDirector node" % day.level_scene.resource_path)
	_set_phase(Phase.SERVICE)
	_swap_scene(level)


func _on_day_ended(summary: Dictionary) -> void:
	last_summary = summary
	if summary.get("offer_slower", false):
		GameState.slower_offered = true
	if not _running:
		var scene := get_tree().current_scene
		_standalone_level = scene.scene_file_path if scene else ""
	_set_phase(Phase.LEDGER)
	get_tree().change_scene_to_file.call_deferred(LEDGER_SCENE)


## Called by the ledger screen when the player continues.
func ledger_finished(accepted_slower: bool = false) -> void:
	if accepted_slower:
		GameState.accept_slower()
	if not _running:
		# Level was run on its own: play it again.
		if not _standalone_level.is_empty():
			get_tree().change_scene_to_file(_standalone_level)
		return
	var day := current_day()
	if day.outro_dialogue.is_empty():
		_after_day()
	else:
		_play_dialogue(day.outro_dialogue, Phase.DAY_OUTRO)


func _after_day() -> void:
	var chapter := current_chapter()
	GameState.day_index += 1
	if GameState.day_index < chapter.days.size():
		GameState.save_game()
		_start_day_intro()
		return
	var short := chapter.jar_goal > 0 and GameState.chapter_jar < chapter.jar_goal and not GameState.story_mode
	if short and not GameState.extra_day_used:
		GameState.extra_day_used = true
		GameState.day_index = chapter.days.size()
		GameState.save_game()
		_start_day_intro()
		return
	_next_step()


## Called by the dialogue screen when its block is over.
func dialogue_finished() -> void:
	match phase:
		Phase.DIALOGUE:
			_next_step()
		Phase.DAY_INTRO:
			_start_service()
		Phase.DAY_OUTRO:
			_after_day()
		_:
			pass  # Dialogue screen opened on its own (F6): nothing to do.


func _play_dialogue(dialogue_id: String, new_phase: Phase) -> void:
	current_dialogue_id = dialogue_id
	_set_phase(new_phase)
	get_tree().change_scene_to_file.call_deferred(DIALOGUE_SCENE)


func _go_to_end() -> void:
	_running = false
	GameState.delete_save()
	_set_phase(Phase.END)
	get_tree().change_scene_to_file.call_deferred(END_SCENE)


func _set_phase(new_phase: Phase) -> void:
	phase = new_phase
	phase_changed.emit(phase)


## Like change_scene_to_file, but with an already-configured instance.
func _swap_scene(new_scene: Node) -> void:
	var tree := get_tree()
	var old := tree.current_scene
	tree.root.add_child.call_deferred(new_scene)
	(func() -> void: tree.current_scene = new_scene).call_deferred()
	if old:
		old.queue_free()
