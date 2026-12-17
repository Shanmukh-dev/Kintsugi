# Frontend integration guide

The game logic (backend) is finished and tested. Everything visual is grey-box and
can be replaced without touching game logic. This page lists exactly what the art,
UI and audio work plugs into.

**Rule:** frontend code only *listens* to `Events` signals and *reads*
`GameState` / `GameFlow`. It never changes money, timers or customers.

## 1. Sprites (replace the `_draw()` functions)

Each of these draws itself with rectangles in `_draw()`. To add art, add an
`AnimatedSprite2D` child to the prefab and delete (or empty) `_draw()`.

| Prefab | Script | State to show |
| --- | --- | --- |
| `Prefabs/player.tscn` | `Scripts/player.gd` | walk / idle (`velocity`, `facing_direction`), bow (`is_bowing()`), tray items (`tray`), busy (`is_busy`) |
| `Prefabs/customer.tscn` | `Scripts/customer.gd` | `state` (ARRIVING, WAITING_ORDER, ORDERING, WAITING_FOOD, EATING, LEAVING), `mood()`, patience ring (`patience / patience_max`), `type.color`, regular star (`is_regular()`) |
| `Prefabs/Table.tscn` | `Scripts/table.gd` | `state` (FREE, OCCUPIED, DIRTY), `table_id` |
| `Prefabs/kitchen.tscn` | `Scripts/kitchen.gd` | `cooking` (progress = 1 - time_left / cook_time), `pass_plates` |
| `Prefabs/drink_station.tscn`, `wash_tub.tscn` | | pour progress, pending drinks |
| `Prefabs/kid.tscn`, `puddle.tscn` | `Scripts/day/` | running child, puddle (shrinks while mopped) |

Sizes: 640 x 360 game, 32 x 32 tiles, characters 32 x 48, PNG only.

## 2. Stills and backgrounds

The dialogue screen shows `res://Assets/Stills/<key>.png` automatically when the
file exists (640 x 360). Until then it prints the key. Keys used in the script:

`hotel_lobby_night` `park_morning` `izakaya` `street_night` `truck_morning`
`truck_evening` `truck_winter` `tetsuo_room_night` `montage_2002_cafe`
`montage_kenta` `montage_2006_restaurant` `montage_send` `restaurant_morning`
`restaurant_evening` `streetlamp_final`

## 3. Screens (replace freely)

| Screen | Scene | Must call | Reads |
| --- | --- | --- | --- |
| Title | `Scenes/ui/title.tscn` | `GameFlow.new_game()`, `GameFlow.continue_game()` | `GameState.has_save()`, `GameState.story_mode` |
| Dialogue | `Scenes/ui/dialogue_screen.tscn` | `GameFlow.dialogue_finished()` when the block ends | `GameFlow.current_dialogue_id` |
| Ledger | `Scenes/ui/ledger_screen.tscn` | `GameFlow.ledger_finished(accepted_slower)` | `GameFlow.last_summary` |
| End | `Scenes/ui/end_screen.tscn` | `GameFlow.quit_to_title()` | `GameState.lifetime_money` |
| HUD | `Prefabs/hud.tscn` | nothing | signals below |
| In-level dialogue | `Prefabs/dialogue_overlay.tscn` | emits `Events.dialogue_overlay_finished` | `Events.dialogue_requested` |

Dialogue is driven by `DialogueRunner` (`Scripts/story/dialogue_runner.gd`):
connect `line_shown(speaker, text)`, `choices_shown(options)`,
`background_changed(key)`, `finished(id)`; call `advance()` and `choose(index)`.
`Scripts/ui/dialogue_box.gd` is a working example with a typewriter effect.

`GameFlow.last_summary` keys: `title, money, tips, served, left, remembered,
spills, reasons, lanterns (1-3), hint, jar, jar_goal, daily_target, short_by,
offer_slower, story_mode`.

## 4. Signals for sound, effects and UI (`Scripts/autoload/events.gd`)

| Signal | Good for |
| --- | --- |
| `order_taken(table_id, dish)` | notepad sound, order slip appears |
| `dish_ready(table_id, dish)` | kitchen bell |
| `dish_delivered(table_id, dish)` | plate clink |
| `customer_paid(table_id, amount, tip)` | coin sound, floating "+¥" |
| `customer_left(table_id, happy, reason)` | soft sigh if unhappy (never harsh) |
| `spill(table_id, dish, at)` | crash sound, screen shake (small) |
| `puddle_mopped(at)` | mop squeak |
| `regular_remembered(regular_id)` | warm chime |
| `bark(speaker, text)` | speech bubble over a customer |
| `money_changed(money_today)` | HUD money |
| `day_started(day)`, `clock_changed(hour, minute)`, `day_closing()`, `day_ended(summary)` | clock, closing sign, music changes |
| `GameFlow.phase_changed(phase)` | music per phase (dialogue, service, ledger, end) |

The bow has no signal on purpose: read `player.is_bowing()` for the animation.

## 5. Writing and balancing (no code)

- Story text: `Data/dialogue/*.txt`. Format help is at the top of `00_README_format.txt`.
- Running order of the whole game: `Data/story/flow.tres`.
- Days (length, arrival curve, menu, regulars, kids, scripted visits): `Data/days/*.tres`.
- Chapters (which days, savings-jar goal): `Data/chapters/*.tres`.
- Regulars (usual order, lines): `Data/regulars/*.tres`. Dishes and customer types as before.

After any change, run the tests (see README).

## 6. Exporting

In each export preset, under **Resources -> Filters to export non-resource files**,
add `*.txt`, or the dialogue will be missing in the exported game.
