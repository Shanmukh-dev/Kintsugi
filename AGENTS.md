# Project Structure

```text
Kintsugi/
├── project.godot          640x360 pixel-perfect; autoloads Events, GameState, GameFlow; input WASD, E, Q, R
├── INTEGRATION.md         What art/UI/audio plug into (read before frontend work)
├── Assets/Tiles/          Floor tiles (PNG). Assets/Stills/<key>.png = dialogue backgrounds
├── Data/
│   ├── dishes/ customers/ regulars/    Menu, customer types, named regulars (.tres)
│   ├── days/ chapters/                 Day settings and chapter jar goals (.tres)
│   ├── story/flow.tres                 The whole game's running order
│   └── dialogue/*.txt                  Story text (plain-text format, see 00_README_format.txt)
├── Prefabs/               player, Table, customer, kitchen, drink_station, wash_tub, kid, puddle, hud, dialogue_overlay
├── Scenes/levels/         truck_2_tables.tscn, cafe_4_tables.tscn (each has a DayDirector node)
├── Scenes/ui/             title, dialogue_screen, ledger_screen, end_screen (grey-box)
├── Scripts/
│   ├── autoload/          events.gd (signal bus), game_state.gd (money, jar, flags, save), game_flow.gd (running order)
│   ├── day/               day_director.gd, kid.gd, puddle.gd
│   ├── story/             dialogue_library.gd, dialogue_runner.gd, haru.gd
│   ├── data/              Resource classes for everything in Data/
│   └── ui/                grey-box screens and helpers
└── tools/                 test_runner.tscn (+ tests/), screenshot helpers
```

- Backend talks through the `Events` signal bus; frontend only listens and reads.
- Every usable object has an `Interactable` child and fills in its callables.
- Run `godot --headless --path . res://tools/test_runner.tscn` after changes; it must print `ALL PASSED`.
