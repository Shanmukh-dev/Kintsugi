# Kintsugi

Kintsugi is a 2D game about a broken man searching for a new purpose in life and becoming a hotel waiter. He later retires from the hotel, having served his purpose. This project is a personal one-week development challenge.

The game is built with Godot 4.7 and targets Windows and web platforms.

## Getting Started

### Requirements

- Godot 4.7

### Run the Project

1. Open `project.godot` in Godot.
2. Open the main scene or press <kbd>F6</kbd> to run the current scene.
3. Press <kbd>F5</kbd> to run the full project.

The current main scene is `Scenes/mian.tscn`.

## Controls

| Action | Keyboard |
| --- | --- |
| Move left | <kbd>A</kbd> or <kbd>Left Arrow</kbd> |
| Move right | <kbd>D</kbd> or <kbd>Right Arrow</kbd> |
| Move up | <kbd>W</kbd> or <kbd>Up Arrow</kbd> |
| Move down | <kbd>S</kbd> or <kbd>Down Arrow</kbd> |

## Project Structure

```text
Kintsugi/
├── .godot/                 # Local Godot editor/cache files; ignored by Git
├── Assets/                 # Planned shared game assets
├── Audio/                  # Planned music and sound effects
├── Prefabs/                # Reusable scene prefabs
├── Scenes/                 # Main and gameplay scenes
├── Scripts/                # GDScript source files
├── Shaders/                # Planned shader resources
├── AGENTS.md
├── README.md
├── icon.svg
├── icon.svg.import
├── project.godot
├── .editorconfig
├── .gitattributes
└── .gitignore
```

Folder purposes:

- `Assets/`: source and organized shared visual assets.
- `Audio/`: music, ambient audio, and sound effects.
- `Prefabs/`: reusable `.tscn` scenes, such as characters and objects.
- `Scenes/`: complete scenes and level scenes.
- `Scripts/`: GDScript classes and helper scripts.
- `Shaders/`: shader and visual-effect resources.

The `Assets/`, `Audio/`, and `Shaders/` folders are reserved for future project content and may be empty until those systems are added.

## Naming Conventions

### Files and Folders

- Use `snake_case` for folders, scripts, scenes, and asset filenames.
- Use `.gd` for GDScript files.
- Use `.tscn` for Godot scenes.
- Use descriptive, lowercase, underscored names, such as `player_controller.gd` or `hotel_lobby.tscn`.
- Keep filenames and their primary script or scene concept closely aligned.

### Scripts and Code

- Use `PascalCase` for GDScript class names and `class_name` declarations.
- Use `snake_case` for variables, functions, properties, signals, and local names.
- Prefix private helper functions with `_`.
- Use `UPPER_Snake_Case` for constants.
- Use exported variables for values that should be configurable in the Godot Inspector.

Example:

```gdscript
class_name HotelGuest

const MAX_DIALOGUE_OPTIONS: int = 4

@export var walk_speed: float = 300.0
var is_waiting: bool = false

func start_dialogue() -> void:
    _update_waiting_state()

func _update_waiting_state() -> void:
    is_waiting = true
```

### Scene Nodes

- Use `PascalCase` for node names.
- Name nodes by their role or purpose, such as `PlayerSprite`, `CollisionShape`, or `HotelCamera`.
- Avoid generic names where a more descriptive name clarifies the scene hierarchy.
- Attach scripts at the smallest appropriate scene level.

## Art and Asset Specification

Pixel-art dimensions, sprite sizes, texture sizes, base resolution, collision scales, animation frame sizes, and export settings have not been decided yet.

Until these decisions are finalized:

- Do not assume a specific sprite or texture size.
- Do not scale pixel-art assets without documenting the intended display scale.
- Keep source assets separate from generated or exported files.
- Record final dimensions and animation conventions here before production art begins.
