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

<kbd>F5</kbd> starts at the title screen and plays the whole game in order.
To test one room quickly, open `Scenes/levels/truck_2_tables.tscn` or
`Scenes/levels/cafe_4_tables.tscn` and press <kbd>F6</kbd>: it plays a full day,
shows the ledger, then starts the day again.

Art, UI and sound plug in without touching game logic: see **INTEGRATION.md**.

## Controls

| Action | Keyboard |
| --- | --- |
| Move left | <kbd>A</kbd> or <kbd>Left Arrow</kbd> |
| Move right | <kbd>D</kbd> or <kbd>Right Arrow</kbd> |
| Move up | <kbd>W</kbd> or <kbd>Up Arrow</kbd> |
| Move down | <kbd>S</kbd> or <kbd>Down Arrow</kbd> |
| Interact (take order, pick up, serve, clear, pour, drop dishes) | <kbd>E</kbd> or left-click the object |
| Bow (gives a waiting customer back 30% patience, once per mood) | <kbd>Q</kbd> |
| Remember a regular's usual order (after 2 happy visits) | <kbd>R</kbd> |
| Continue dialogue / choose / confirm menus | <kbd>E</kbd>, <kbd>Space</kbd>, <kbd>Enter</kbd> or click; <kbd>W</kbd>/<kbd>S</kbd> to move between choices |

## How to play the grey box

1. A customer walks in and sits. The ring above them is their patience; `!` means they want to order.
2. Walk up and press <kbd>E</kbd> to take the order. Food goes to the kitchen; iced tea goes to the tea station, where you pour it yourself.
3. Cooked plates appear on the counter in front of the kitchen with their table number. Pick them up (you carry 2).
4. Serve the plate at its table. The customer eats, pays (more tip if they were happier) and leaves dirty dishes.
5. Clear the table and drop the dishes in the wash tub.
6. If a ring runs out, the customer walks out without paying. Food you were carrying for them turns into dirty dishes.

## Automated tests

110 checks: the serving loop (pressing the real keys), dialogue, saving, Haru's tips,
a full sped-up day, story mode, Remember, spills and the mop, Michiko's in-level
dialogue, and a full play-through from New Game to the ending card.

```bash
godot --headless --path . res://tools/test_runner.tscn             # everything, about 3 minutes
godot --headless --path . res://tools/test_runner.tscn -- systems  # only one file: loop, systems or flow
```

It ends with `ALL PASSED` (exit code 0) or lists what failed. Run it before every push.

## Balancing without code

- Dishes: `Data/dishes/*.tres` (price, cook time, colour, drink or food).
- Customer types: `Data/customers/*.tres` (patience, pay, eating time).
- Timers and tips: constants at the top of `Scripts/customer.gd`.
- Days (length, rush curve, menu, regulars, kids, story visits): `Data/days/*.tres`.
- Chapters (which days, savings-jar goal): `Data/chapters/*.tres`.
- Regulars (usual order, what they say): `Data/regulars/*.tres`.
- Story text: `Data/dialogue/*.txt` (format explained in `00_README_format.txt`).
- The whole running order: `Data/story/flow.tres`.

## Project Structure

```text
Kintsugi/
├── .godot/                 # Local Godot editor/cache files; ignored by Git
├── Assets/Tiles/           # Floor tiles (PNG)
├── Data/                   # Dish and customer .tres files (balancing)
├── Audio/                  # Planned music and sound effects
├── Prefabs/                # Reusable scene prefabs
├── Scenes/                 # Main and gameplay scenes
├── Scripts/                # GDScript source files
├── Shaders/                # Planned shader resources
├── tools/                  # Automated test and screenshot helpers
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

Base resolution is 640 x 360, scaled by whole numbers (2x window by default, 3x on 1080p). Tiles are 32 x 32 px, characters 32 x 48 px. Always save pixel art as PNG, never JPEG.

The rest (animation frame sizes, export settings) is not decided yet.

Until these decisions are finalized:

- Do not assume a specific sprite or texture size.
- Do not scale pixel-art assets without documenting the intended display scale.
- Keep source assets separate from generated or exported files.
- Record final dimensions and animation conventions here before production art begins.
