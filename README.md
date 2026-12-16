# Push Pop & Plate

- A single-player 2D pixel-art cooking puzzle game about a bell pepper chef running a busy diner. Axel, Zhea Kathreen, Lester Shane, and Neiljan of Team Capsicum built it for their CMSC 123 (Data Structures and Algorithms) final project in Godot 4.7 with C++17 (GDExtension).

## Description about the Game

Run the register, work the grill, fryer, and oven, and carry each finished plate back to the right customer before their patience runs out. Between orders, use your scanner to find spills and clean them to keep customer satisfaction up.

The campaign spans six timed shifts, from **Cozy Diner** to **Final Shift**, with a tutorial on Day 1. Earn at least one star to unlock the next day. Clearing Day 6 with a star unlocks **Endless Night Shift**, where you can try to beat your best score and dishes served.

## How to Play

1. Clone the repository and open the checkout. The Windows x86-64 checkout includes the native libraries needed to play in Godot.

   ```powershell
   git clone https://github.com/apvillarubin-prog/push-pop---plate.git
   cd push-pop---plate
   ```

2. Import [project.godot](project.godot) in Godot and press **F5** after the assets finish importing.
3. At **Press Any Key**, press a key or gamepad button, click, or tap to open the main menu. The same inputs can skip the team video and title animation. Choose **Play → Day 1 · Cozy Diner** to start the tutorial.

### During a shift

- **Take orders at the register.** Use the prompt for the customer at the front of the line. Up to three customers can wait in line and three accepted orders can be active.
- **Cook the oldest unfinished ticket.** Walk through the south service door to the kitchen and use the station for the ticket marked **NEXT**. Each finished dish fills an open tray slot. Closing a station preserves puzzle progress while the shift, patience, and active cooking timers continue.
- **Deliver ready plates in any order.** Select a plate and return to its customer. When **Tray Trail** opens, slide adjacent tiles into the empty space and line up arrows and edge markings to connect the chef to the table. Canceling keeps the plate while its ticket is active. Delivery or expiry clears that ticket's slot.

| Station | What to do |
| --- | --- |
| **Burger · left grill** | Drag the top layer between trays. Place it on an empty tray or a larger layer, and match the bottom-to-top recipe on any tray. Later shifts reduce the tray count and add spare layers. |
| **Fried Chicken · right fryer** | Coat and load two or three pieces per order. Lift the front basket in its golden window, which narrows on later days. Discard and replace undercooked or burnt pieces. |
| **Pizza · center oven** | Match the toppings and bake two or three segments in belt order. You can top the next dough while the oven runs. Wrong toppings clear the current dough from Day 3, and bins swap positions on Days 5–6. |

### Scoring and progression

- Fast deliveries earn tips, and consecutive successful orders build a combo. Halfway Rush doubles food and cleaning points. Serving guests and finishing early can earn a time bonus.
- Scan to reveal spills for three seconds. Clean the outer spills first, then work toward the source. Spills and expired tickets lower satisfaction, which affects the points you earn.
- Unlocked days, stars, Petot, Endless Night Shift records, the hidden Day 1 achievement, and preferences are saved locally.

## Controls

| Action | Keyboard and mouse | Android touch layout |
| --- | --- | --- |
| Move | **WASD** or arrow keys | On-screen arrows |
| Take orders, use stations, deliver, or clean | **E** | **USE** |
| Call the next guest from the register | Click **Ring Bell** in the service panel | Tap **Ring Bell** in the service panel |
| Select a plate | **2–4** or click its tray slot | Tap its tray slot |
| Scan for spills in the diner | Select **1**, then press **Q**. You can also click slot **1** when selected or press **E** when no other interaction takes priority. | Tap slot **1** to select it, then tap it again or press **USE** when no other interaction takes priority. |
| Use cooking controls and move puzzle pieces | Click buttons, drag burger layers, and click or drag Tray Trail tiles | Tap buttons, drag burger layers, and tap or drag Tray Trail tiles |
| Close a station or Tray Trail | **Esc** or the close button | Close button |
| Pause or resume a shift | **P**, **Esc** outside a station, or the HUD pause button | HUD pause button |
| Toggle fullscreen | **F11** or the main menu's **Settings** | — |

## Data Structures

| Data Structure | Header File (.h) | Implementation Files (.cpp) | Used For |
| --- | --- | --- | --- |
| Stack | `src/adt/stack.h` | `native/src/ingredient_stack.cpp`, `native/src/cooking_job.cpp`, `native/src/draw_pile.cpp` | Move only the top layer between burger trays and draw from the prepared customer and dish pools in Endless Night Shift. |
| Queue | `src/adt/queue.h` | `native/src/kitchen_queue.cpp`, `native/src/cooking_job.cpp`, `native/src/burger_layout.cpp` | Process customer arrivals, order tickets, chicken pieces, fryer baskets, pizza doughs, and fryer animation cues in order. The burger layout generator uses a queue to find minimum move counts. |
| Deque | `src/adt/deque.h` | `native/src/customer_route.cpp` | Consume walking waypoints from the front and replace the destination at the back when a customer heads to a reaction spot. |
| Fixed Array | `src/adt/fixed_array.h` | `native/src/plate_tray.cpp` | Store three independently selectable plates, fill the first free slot, and remove a served or expired plate without shifting the others. |
| Hash Table | `src/adt/hash_table.h` | `native/src/guest_registry.cpp` | Find active guests by customer ID for deliveries, seating, and HUD status. Iteration follows arrival order. |
| Cleaning Tree | `src/adt/cleaning_tree.h` | `native/src/native_cleaning_tree.cpp` | Track spill dependencies so each dirty child spot must be cleaned before its parent. |
| Grid | `src/adt/grid.h` | `native/src/tray_trail.cpp` | Map each cell of the 4×4 Tray Trail board to its tile and check tile slides and neighboring links. |
| Singly Linked List | `src/adt/linked_list.h` | `native/src/tray_trail.cpp`, `tests/tray_trail_native_test.cpp` | Trace connected Tray Trail tiles from the chef, reject loops, and pass a solved route to the plate animation. |

The extension binds the gameplay classes in `native/src/register_types.cpp`. `native/src/cooking_job.cpp` uses standard C++ vectors for recipes, timers, and puzzle candidates. `native/src/burger_layout.cpp` searches an implicit graph of burger positions and stores move counts in a vector. Fixed arrays hold difficulty presets and Tray Trail layouts, and a bitset tracks visited tiles during route traversal. GDScript uses Godot arrays and dictionaries for scene collections, animation data, ticket records, and serialized settings and progress.

## Technology and project layout

Godot 4.7 uses the Compatibility renderer. GDScript handles input, scenes, animation, audio, and UI. C++17 implements the gameplay data structures and puzzle rules through GDExtension, and SCons builds the native libraries. [Godot project](project.godot) · [GDExtension configuration](game/model/kitchen_adt.gdextension) · [SCons build script](native/SConstruct)

| Path | Contents |
| --- | --- |
| [game/world](game/world) | Shift, diner, kitchen, chef, customers, and cleaning |
| [game/stations](game/stations), [game/model](game/model), [game/ui](game/ui) | Puzzles, session and save state, menus, and HUD |
| [src/adt](src/adt), [native/src](native/src), [tests](tests) | C++ data structures and gameplay rules, Godot bindings, and automated tests |
| [assets](assets), [tools](tools) | Runtime art, fonts, video, audio, and asset generation and indexing scripts |

### Platform and build status

| Target | Status |
| --- | --- |
| **Windows x86-64** | Debug and release DLLs are tracked. A Windows Desktop export preset is included. |
| **Android** | Touch controls and an export preset are included. An export requires a native build for each enabled architecture (`arm64` and `x86_64`) and target-device verification. |
| **Web** | A single-threaded GDExtension export preset is included. An export requires a WebAssembly native build and browser verification. |

<details>
<summary>Build the native extension and run tests</summary>

Install **SCons** and a C++ compiler. For Windows with MinGW, run the following from the repository root. Skip the dependency clone if the pinned checkout is already in `native/godot-cpp`.

```powershell
git clone https://github.com/godotengine/godot-cpp.git native/godot-cpp
git -C native/godot-cpp checkout b0e3b1e4b78a606f48d162898afb5eeda533d2a9
scons -C native platform=windows arch=x86_64 target=template_debug use_mingw=yes build_profile=build_profile.json
scons -C native platform=windows arch=x86_64 target=template_release use_mingw=yes build_profile=build_profile.json
```

Use `template_debug` for the editor and debug exports, and `template_release` for release exports. Use the same build profile for Android with the Android SDK and NDK (`platform=android`, one build per architecture) or Web with Emscripten (`platform=web arch=wasm32 threads=no`). Install the matching Godot export templates before exporting.

With `godot` on PATH, run the test scenes from the repository root. Run each test scene with a fresh disposable Godot user-data profile so saved settings and progress do not affect later tests. `ShiftTest` writes progression and deletes `user://save_data.cfg` during cleanup.

```powershell
godot --headless --editor --import
godot --headless --max-fps 120 res://tests/ShiftTest.tscn
godot --headless --fixed-fps 60 res://tests/CustomerTest.tscn
godot --headless --fixed-fps 60 res://tests/CleaningRecipesTest.tscn
godot --headless --fixed-fps 60 res://tests/PunchTest.tscn
godot --fixed-fps 60 res://tests/BurgerDragTest.tscn
godot --fixed-fps 60 res://tests/TrayInventoryTest.tscn
godot --headless --fixed-fps 60 --time-scale 3 res://tests/RebalanceTest.tscn
```

</details>

## Documentation

Figma holds the design system, wireframes, prototypes, and pixel-art catalog. The project's art workflow used Photoshop for room layouts and Aseprite for character sprites. [Open the Figma design](https://www.figma.com/design/bYSLpoegT7JBVLSGWKhRxz/GAME-DESIGNS?node-id=15-2)

[![Push, Pop & Plate project cover from Figma](docs/images/figma-preview.png)](https://www.figma.com/design/bYSLpoegT7JBVLSGWKhRxz/GAME-DESIGNS?node-id=15-2)

- [Original project plan](docs/plan.md)
- [Historical prototype and build notes](docs/current_status.md)
- [Character sprite reference and indexing instructions](assets/CHARACTERS.md)

## Credits

**Team Capsicum** — [Axel](https://github.com/apvillarubin-prog), Zhea Kathreen, Lester Shane, and [Neiljan](https://github.com/neiljan-dev).

Pixel art, original diner loops, and bell by the Push, Pop & Plate team. [Hyperfun](https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1400038) and [Pixelland](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1500076) by Kevin MacLeod, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
