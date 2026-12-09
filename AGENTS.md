# Project Structure

```text
Kintsugi/
├── project.godot          Godot 4.7 config: 640x360 pixel-perfect, autoloads, input (WASD, E/click, Q)
├── Assets/Tiles/          Floor tiles (PNG)
├── Data/                  DishData and CustomerType .tres files (balancing)
├── Prefabs/               player, Table, customer, kitchen, drink_station, wash_tub, hud
├── Scenes/                main.tscn (Ch1 grey box), greybox_4_tables.tscn, Interaction_Component/
├── Scripts/               player, table, customer, kitchen, drink_station, wash_tub, hud, test_spawner
│   ├── autoload/          events.gd (signal bus), game_state.gd (money, day, counts)
│   ├── data/              dish_data.gd, customer_type.gd
│   └── Interaction_Component/interactable.gd
└── tools/                 test_runner.tscn (automated play-through), screenshot.tscn
```

- Systems talk through the `Events` signal bus, not direct calls.
- Every usable object has an `Interactable` child and fills in its `interact`, `can_use`, `get_prompt` (and optionally `bow`) callables.
- Run `godot --headless --path . res://tools/test_runner.tscn` after changes; it must print `ALL PASSED`.
