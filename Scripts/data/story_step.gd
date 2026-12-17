class_name StoryStep
extends Resource
## One step of the game's running order (see Data/story/flow.tres).

enum Type { DIALOGUE, CHAPTER, END }

@export var type: Type = Type.DIALOGUE
## For DIALOGUE: the block name in Data/dialogue/*.txt (the text after ===).
@export var dialogue_id: String = ""
## For CHAPTER.
@export var chapter: ChapterData
