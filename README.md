# Push, Pop & Plate

- **Version 1.0 (Initial Release)** — A single-player 2D pixel-art cooking puzzle game about a bell pepper chef running a busy diner, serving as the official Version 1.0 baseline for future Version 2.0 development. Axel, Zhea Kathreen, Lester Shane, and Neiljan of Team Capsicum built it for their CMSC 123 (Data Structures and Algorithms) final project in Godot 4.7 with C++17 (GDExtension).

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
3. At **Press Any Key**, press a key or gamepad button, click, or tap to open the main menu. The same inputs can skip the opening title animation. Choose **Play → Day 1 · Cozy Diner** to start the tutorial.

### During a shift

- **Take orders at the register.** Use the prompt for the customer at the front of the line. Up to three customers can wait in line and three accepted orders can be active.
- **Cook the oldest unfinished ticket.** Walk through the south service door to the kitchen and use the station for the ticket marked **NEXT**. Each finished dish fills an open tray slot. Closing a station preserves puzzle progress while the shift, patience, and active cooking timers continue.
- **Deliver ready plates in any order.** Select a plate and return to its customer. Under **Smart Tray Pacing**, **Tray Trail** opens on your first delivery, during Rush, while carrying 2 or more plates, or while diner spills are active (calm single-plate deliveries hand off directly at the table). When **Tray Trail** opens, slide adjacent tiles into the empty space and line up arrows and edge markings to connect the chef to the table. Canceling keeps the plate while its ticket is active. Delivery or expiry clears that ticket's slot.

| Station | What to do |
| --- | --- |
| **Burger · left grill** | Drag the top layer between trays. Place it on an empty tray or a larger layer, and match the bottom-to-top recipe on any tray. Later shifts reduce the tray count and add spare layers. |
| **Fried Chicken · right fryer** | Coat and load two or three pieces per order. Lift the front basket in its golden window, which narrows on later days. Discard and replace undercooked or burnt pieces. |
| **Pizza · center oven** | Match the toppings and bake two or three segments in belt order. You can top the next dough while the oven runs. Wrong toppings clear the current dough from Day 3, and bins swap positions on Days 5–6. |

### Scoring and progression

- Fast deliveries earn tips, and consecutive successful orders build a combo. **Halfway Rush** (and 30-second **Rush Surges** every 90 seconds in Endless Night Shift) doubles food and cleaning points. Ringing the **Service Bell** (`+15` base points) calls the next guest early, and finishing a campaign shift early after serving guests earns a time bonus.
- From Day 3 onward, **Customer Archetypes** join the line: **Regular** (standard patience and payouts), **Commuter (`FAST`)** (shorter patience, 2× speed tip, and extra Petot), and **Critic (`CRITIC`)** (bonus points, restores satisfaction to 100%, and grants a `+10%` boost to the next resolved dish, with a higher satisfaction penalty if expired).
- Scan to reveal spills for three seconds. Clean the outer spills first, then work toward the source. Spills and expired tickets lower satisfaction, which affects the points you earn.
- **Endless Night Shift** (unlocked after clearing Day 6 with at least one star) continues until 3 orders expire or abandon the line, or satisfaction reaches 0%.
- Unlocked days, stars, Petot, Endless Night Shift records, the hidden Day 1 achievement, and preferences are saved locally.

## Controls

| Action | Keyboard and mouse | Android touch layout |
| --- | --- | --- |
| Move | **WASD** or arrow keys | On-screen arrows |
| Take orders, use stations, deliver, or clean | **E** | **USE** |
| Call the next guest from the register | Click **Ring Bell** in the service panel | Tap **Ring Bell** in the service panel |
| Select a plate | **2–4** (or Numpad **2–4**) or click its tray slot | Tap its tray slot |
| Scan for spills in the diner | Select **1** (or Numpad **1**), then press **Q**. You can also click slot **1** when selected or press **E** when no other interaction takes priority. | Tap slot **1** to select it, then tap it again or press **USE** when no other interaction takes priority. |
| Use cooking controls and move puzzle pieces | Click buttons, press **Space** to Bake Front / Lift Front, drag burger layers, and click or drag Tray Trail tiles | Tap buttons, drag burger layers, and tap or drag Tray Trail tiles |
| Cancel burger drag / return Day 1 Banana | **Q** (or **Esc** to cancel a burger drag) | — |
| Close a station or Tray Trail | **Esc** or the close button | Close button |
| Pause or resume a shift | **P**, **Esc** outside a station, or the HUD pause button | HUD pause button |
| Toggle fullscreen | **F11** or the main menu's **Settings** | — |

## Chef Wardrobe

Open **Chef Wardrobe** from the main menu. Filter by rarity or ownership, select a card and use the preview arrows to cycle through idle, four walking directions, happy and angry. Browse with the mouse, touch or keyboard. Press Escape to cancel a purchase or return to the title.

Classic Pepper starts equipped. Mint Pepper costs 25 banked Petot. Golden Pepper costs 100 Petot once Day 6 opens. Review the price and remaining balance before choosing **Buy**. Choose **Equip** separately to wear an owned skin. Purchases and equipment save immediately. Resetting progress clears both.

The collection includes **7 skins total**: Classic Pepper (equipped by default) plus 6 tinted variants (2 in the Wardrobe shop and 4 in Mystery Pot) that modulate the original chef and expressions. Select a card to clear its NEW marker. The progress bar marks each quarter of the collection. The title diner, restaurant and Tray Trail share the equipped appearance. Skins have no effect on movement, scoring or cooking.

Use `Session.chef_skins` for queries and `Session.unlock_chef_skin(id)` or `Session.equip_chef_skin(id)` for saved changes. [Hash table and registry notes](docs/hash_table.md) cover the API, save format, collision handling, and operation costs.

## Mystery Pot

Open **Mystery Pot** from the main menu or Chef Wardrobe. Each goal awards a specific cosmetic chef once, for free. The pot uses your saved progress, including goals completed before this update.

| Goal | Reward | Rarity |
| --- | --- | --- |
| Complete your first delivery | Peach Pepper | Common |
| Earn PUNCH! by serving a banana to Punch on Day 1 | Punch Pepper | Rare |
| Unlock Day 3 | Berry Pepper | Epic |
| Earn 12 stars across the six days, counting each day's best rating | Sunset Pepper | Legendary |

Select a ready row and press **Claim Reward**. The game saves the skin before the reveal. **Skip** or Escape jumps to the result. **Equip Now** changes your chef, and **Continue** keeps the current choice. Use the arrow keys and Enter or click the controls. Turn off Screen Shake in Settings or launch with `-- --reduced-motion` for instant results. The Effects slider controls pot sounds.

## Data Structures

| Data Structure | Header File (.h) | Implementation Files (.cpp) | Used For |
| --- | --- | --- | --- |
| Stack | [`src/adt/stack.h`](src/adt/stack.h) | [`native/src/ingredient_stack.cpp`](native/src/ingredient_stack.cpp), [`native/src/cooking_job.cpp`](native/src/cooking_job.cpp), [`native/src/draw_pile.cpp`](native/src/draw_pile.cpp) | Move only the top layer between burger trays and draw from the prepared customer and dish pools in Endless Night Shift. |
| Queue | [`src/adt/queue.h`](src/adt/queue.h) | [`native/src/kitchen_queue.cpp`](native/src/kitchen_queue.cpp), [`native/src/cooking_job.cpp`](native/src/cooking_job.cpp), [`native/src/burger_layout.cpp`](native/src/burger_layout.cpp) | Process customer arrivals, order tickets, chicken pieces, fryer baskets, pizza doughs, and fryer animation cues in order. The burger layout generator uses a queue to find minimum move counts. |
| Deque | [`src/adt/deque.h`](src/adt/deque.h) | [`native/src/customer_route.cpp`](native/src/customer_route.cpp) | Consume walking waypoints from the front and replace the destination at the back when a customer heads to a reaction spot. |
| Fixed Array | [`src/adt/fixed_array.h`](src/adt/fixed_array.h) | [`native/src/plate_tray.cpp`](native/src/plate_tray.cpp) | Store three independently selectable plates, fill the first free slot, and remove a served or expired plate without shifting the others. |
| Hash Table | [`src/adt/hash_table.h`](src/adt/hash_table.h) | [`native/src/chef_skins.cpp`](native/src/chef_skins.cpp) | Index chef skins, milestone requirements, claim status and NEW markers by unique ID. Separate chains handle collisions. Find, insert, update, and remove average O(1), with O(n) worst case. Growth rehashes all entries. |
| Cleaning Tree | [`src/adt/cleaning_tree.h`](src/adt/cleaning_tree.h) | [`native/src/native_cleaning_tree.cpp`](native/src/native_cleaning_tree.cpp) | Track spill dependencies so each dirty child spot must be cleaned before its parent. |
| Grid | [`src/adt/grid.h`](src/adt/grid.h) | [`native/src/tray_trail.cpp`](native/src/tray_trail.cpp) | Map each cell of the 4×4 Tray Trail board to its tile and check tile slides and neighboring links. |
| Singly Linked List | [`src/adt/linked_list.h`](src/adt/linked_list.h) | [`native/src/tray_trail.cpp`](native/src/tray_trail.cpp), [`tests/tray_trail_native_test.cpp`](tests/tray_trail_native_test.cpp) | Trace connected Tray Trail tiles from the chef, reject loops, and pass a solved route to the plate animation. |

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
g++ -std=c++17 -Isrc tests/hash_table_test.cpp -o hash_table_test.exe; .\hash_table_test.exe
g++ -std=c++17 -Isrc -Inative/godot-cpp/include -Inative/godot-cpp/gen/include tests/tray_trail_native_test.cpp -o tray_trail_native_test.exe; .\tray_trail_native_test.exe
godot --headless --editor --import
godot --headless res://tests/ChefSkinsTest.tscn
godot --headless --fixed-fps 60 res://tests/WardrobeTest.tscn
godot --headless --max-fps 120 res://tests/MysteryPotTest.tscn
godot --headless --max-fps 120 res://tests/MysteryPotTest.tscn -- --reduced-motion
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

- [Version 1.0 — Initial Release Notes (Markdown)](docs/RELEASE_NOTES_v1.0.md)
- [Version 1.0 — Initial Release Notes (PDF)](docs/RELEASE_NOTES_v1.0.pdf)
- [Hash table and chef skin registry notes](docs/hash_table.md)
- [Original project plan](docs/plan.md)
- [Historical prototype and build notes](docs/current_status.md)
- [Character sprite reference and indexing instructions](assets/CHARACTERS.md)

## Credits

**Team Capsicum** — [Axel](https://github.com/apvillarubin-prog), Zhea Kathreen, Lester Shane, and [Neiljan](https://github.com/neiljan-dev).

Original diner/kitchen layouts, synthesized diner music loops, action cues, service bell, and procedural pixel VFX by the Push, Pop & Plate team (see the AI Usage Disclosure below regarding selected AI-generated sprites and base backgrounds). [Hyperfun](https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1400038) and [Pixelland](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1500076) by Kevin MacLeod, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Uses **Pixelify Sans** and CC0 **DinerDigits-Bold**.

## AI Usage Disclosure

Due to strict schedule and submission time constraints for this CMSC 123 final project, Team Capsicum selectively used generative AI for **some sprites, base room backgrounds, and UI/UX implementation assistance**:

- **Selected Character & Splash Sprites (`assets/characters/diner_cast/`, `assets/title/`):** Customer cast sprite sheets (`customer1.png`–`customer9.png`, `customer-10.png`–`customer-14.png`) and opening splash artwork (`restaurant.jpg`, `chef.png`, `team.png`) were generated with AI under time constraints, then sliced, auto-indexed (`tools/index_customers.gd`), and wired into Godot `SpriteFrames`, blink loops, and HUD head portraits (`game/world/customer_art.gd`).
- **Base Room Backgrounds (`assets/sprites/ui/main_menu_diner_bg.png`, `assets/sprites/ui/kitchen_bg.png`):** Base `1376×768` room plates carry embedded Google AI provenance metadata (`trainedAlgorithmicMedia`) and are layered in-engine with hand-authored collisions, the `game/world/booth_finish.gdshader` GLSL shader, and procedural GDScript pixel rendering (`dining_room_art.gd`, `world_light.gd`).
- **UI/UX Implementation Assistance (`game/ui/`):** AI also assisted with building and refining the game's UI/UX screens, layouts, and visual polish under project time constraints.

The core C++17 Abstract Data Type (ADT) implementations (`src/adt/`, `native/src/`) were written mostly by the team, alongside the core gameplay design, procedural pixel VFX, custom `DinerDigits-Bold` font generation, synthesized WAV music/SFX (`tools/`), and automated tests (`tests/`). **In Version 2.0, all AI-made sprites used in Version 1.0 due to time constraints will be replaced with original human-made sprites.**
