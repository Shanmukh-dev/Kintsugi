class_name DialogueLibrary
extends RefCounted
## Reads every Data/dialogue/*.txt file. Writers work only in those text files.
##
## FORMAT
##   # A comment.
##   === block_id                 Starts a block. GameFlow and levels refer to block ids.
##   @bg izakaya_night            Background / still image key for the screen.
##   Shige: Tetsu? Is that you?   A line: "Name: text". Names are 1-3 Capitalised Words
##                                (Mrs. Sato). A line without a name is narration.
##   ? cross_street               A choice. The answer is stored in the flag "cross_street".
##   - Cross the street. = yes    Options: "text = value". The chosen text is also stored
##   - Keep walking. = no         in "cross_street_text", so later lines can quote it.
##   @set met_haru yes            Sets a flag.
##   [if cross_street=yes] Haru: Are you here about the sign?
##   [if cross_street!=yes] ...   Any line, choice, @bg or @set can start with a condition.
##   I wrote: "{draft_1_text}"    {flag} inserts a flag's value.
##
## Export note: add *.txt to "Filters to export non-resource files" in each export preset.

const DIALOGUE_DIR: String = "res://Data/dialogue/"

static var _blocks: Dictionary = {}
static var _loaded: bool = false


## Commands for a block, or an empty array (and an error) if it doesn't exist.
static func get_block(block_id: String) -> Array:
	_ensure_loaded()
	if not _blocks.has(block_id):
		push_error("Dialogue block not found: %s" % block_id)
		return []
	return _blocks[block_id]


static func has_block(block_id: String) -> bool:
	_ensure_loaded()
	return _blocks.has(block_id)


static func block_ids() -> Array:
	_ensure_loaded()
	return _blocks.keys()


## Forces a re-read (useful while writing).
static func reload() -> void:
	_loaded = false
	_blocks.clear()
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var dir := DirAccess.open(DIALOGUE_DIR)
	if dir == null:
		push_error("No dialogue folder at %s" % DIALOGUE_DIR)
		return
	for file_name in dir.get_files():
		if file_name.ends_with(".txt"):
			parse_text(FileAccess.get_file_as_string(DIALOGUE_DIR + file_name), file_name)


## Parses dialogue text and adds its blocks. Public so tests can feed text directly.
static func parse_text(text: String, source: String = "text") -> void:
	var speaker_regex := RegEx.create_from_string("^((?:[A-Z][A-Za-z0-9.'\\-]*)(?: [A-Z][A-Za-z0-9.'\\-]*){0,2}):\\s*(.*)$")
	var condition_regex := RegEx.create_from_string("^\\[if\\s+([A-Za-z0-9_]+)\\s*(!=|=)\\s*([^\\]]*)\\]\\s*(.*)$")
	var current: Array = []
	var current_id := ""
	var line_number := 0
	for raw_line in text.split("\n"):
		line_number += 1
		var line := raw_line.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("==="):
			current_id = line.substr(3).strip_edges()
			current = []
			_blocks[current_id] = current
			continue
		if current_id.is_empty():
			push_warning("%s:%d is outside any === block" % [source, line_number])
			continue

		var condition = null
		var match_if := condition_regex.search(line)
		if match_if:
			condition = {"flag": match_if.get_string(1), "op": match_if.get_string(2),
				"value": match_if.get_string(3).strip_edges()}
			line = match_if.get_string(4).strip_edges()

		if line.begins_with("- "):
			# An option belongs to the choice just above it.
			var last: Dictionary = current.back() if not current.is_empty() else {}
			if last.get("type", "") != "choice":
				push_warning("%s:%d option without a ? choice above it" % [source, line_number])
				continue
			var option := line.substr(2)
			var eq := option.rfind("=")
			var option_text := option.substr(0, eq).strip_edges() if eq >= 0 else option.strip_edges()
			var option_value := option.substr(eq + 1).strip_edges() if eq >= 0 else option_text
			last.options.append({"text": option_text, "value": option_value})
		elif line.begins_with("? "):
			current.append({"type": "choice", "flag": line.substr(2).strip_edges(), "options": [], "if": condition})
		elif line.begins_with("@bg "):
			current.append({"type": "bg", "key": line.substr(4).strip_edges(), "if": condition})
		elif line.begins_with("@set "):
			var parts := line.substr(5).strip_edges().split(" ", false, 1)
			current.append({"type": "set", "flag": parts[0], "value": parts[1] if parts.size() > 1 else "yes", "if": condition})
		else:
			var speaker := ""
			var words := line
			var match_speaker := speaker_regex.search(line)
			if match_speaker:
				speaker = match_speaker.get_string(1)
				words = match_speaker.get_string(2)
			current.append({"type": "line", "speaker": speaker, "text": words, "if": condition})
