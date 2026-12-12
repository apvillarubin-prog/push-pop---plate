# Push, Pop & Plate

> Stack it right, serve it fast!

## Game Description

**Push, Pop & Plate** is a 2D cooking puzzle game built for CMSC 123. You play as a bell pepper chef running between the diner and the kitchen. Take orders at the register, cook the oldest ticket first, and deliver each plate before the customer's patience runs out.

Each dish has its own cooking minigame. Build a burger by moving layers between stacks, fry chicken by timing baskets in loading order, and bake pizzas by matching the recipes on a conveyor belt. All three dishes share a fourth minigame, **Tray Trail**, for delivery. Godot handles controls, scenes, and animation. C++ implements the data structures and puzzle rules.

The current build includes six timed shifts, a first-shift tutorial, and a rotating cast of animated customers. The 1920 × 1080 interface includes an animated opening, a main menu, level select, settings, live order tickets, a pause menu, cooking stations, and shift results.

## Figma Design

[![Push, Pop & Plate project cover from Figma](docs/images/figma-preview.png)](https://www.figma.com/design/bYSLpoegT7JBVLSGWKhRxz/GAME-DESIGNS?node-id=15-2)

**Figma** is the project's design and prototyping workspace. Start with the project overview and browse the design system, reusable UI components, wireframes, screen and environment designs, prototype flows, and pixel-art asset catalog. The current Godot build implements the redesigned menus, diner and kitchen layouts, shift HUD, station panels, and results screen.

[Open the Figma design](https://www.figma.com/design/bYSLpoegT7JBVLSGWKhRxz/GAME-DESIGNS?node-id=15-2)

## How to Play the Game

Open [`project.godot`](project.godot) in Godot 4.7 and press **F5**. The project includes the Windows x86-64 native libraries needed to run it in the editor.

Wait for **Press Any Key**, then press a key or gamepad button, click, or tap to open the main menu. You can use the same inputs to skip the team intro video or the title animation. Once the prompt appears, press again to continue. Choose **Play** → **Day 1 · Cozy Diner** to start the first shift and its tutorial. On desktop, use **F11** or the fullscreen control in **Settings** to switch display modes.

| Action | Desktop | Android |
| --- | --- | --- |
| Move | **WASD** or arrow keys | Hold the on-screen arrows |
| Take an order, open a station, or start Tray Trail | **E** | Tap **USE** |
| Select a carried plate | **2**, **3**, **4**, or click a tray slot | Tap a tray slot |
| Scan for dirt | Select slot **1** and press **Q** in the diner | |
| Use station controls | Click, or select with **Tab** and activate with **Enter** | Tap the controls |
| Move a burger ingredient | Drag the top ingredient with the mouse | Press and drag with one finger |
| Slide a Tray Trail tile into the empty space | Click or drag an adjacent tile | Tap or drag an adjacent tile |
| Close a station | **Esc** or the close button | Tap the close button |
| Pause or resume during a shift | **P** anywhere, **Esc** outside a station, or the HUD pause button | Tap the HUD pause button |
| Toggle fullscreen | **F11** | — |

1. **Take an order.** Press **E** at the register to take an order. Up to three customers can wait in line, with the front customer ordering first. If the line is empty, the next customer can order immediately. You can also have up to three active orders.
2. **Enter the kitchen.** Walk through the south service door. The HUD marks the oldest uncooked ticket **NEXT**. Use the station for that dish.
3. **Fill the tray belt.** Each finished dish enters the first empty slot, up to three. Ready tickets stay in the queue while you cook the next order. Closing a station saves your progress as the shift, patience, and active cooking timers continue.
4. **Deliver your plates.** Return through the south service door and choose a plate with **2**, **3**, **4**, or its tray circle. Serve ready orders in any order. Interact at the selected plate's customer to open **Tray Trail**, then connect the arrows from the chef to the table. Canceling keeps the plate while its ticket is active. A handoff or expiration clears just that plate's slot.

| Dish | Station | Minigame |
| --- | --- | --- |
| **Burger** | Left grill | Press the top ingredient, drag it to another tray, and release anywhere inside that tray. You can drop onto an empty tray or a larger layer. Follow the bottom-to-top recipe and finish on any tray. |
| **Fried Chicken** | Right fryer | Use **Coat** and **Load Basket**, then **Lift Front** while the cursor is in gold. Each ticket requests two or three pieces with distinct saved gold zones. The front basket fries while the rest wait. Use **Discard & Retry** for an undercooked or burnt piece. Good pieces count toward the plate while you cook replacements. |
| **Pizza** | Center brick oven | Toggle toppings until the front dough matches its recipe exactly, then bake it when the oven is free. Bake the ticket's two or three segments in belt order. Each segment has a different recipe with two to four ingredients from the station's bins. You can top the next dough while the current segment bakes. |

### Presentation and Audio

- The opening animates the chef and title lettering over an illustrated restaurant, with synchronized sound effects and music that carries into the main menu. The main menu has animated buttons and a diner scene where the chef serves burgers, pizza, and fried chicken. During a shift, **Game Levels** in the pause menu returns to level select.
- Each shift draws from a shuffled cast without repeating a sprite sheet. Customers keep their assigned appearance from arrival to departure. The updated sprite sheets include four-direction walks, idle and seated blinking, and happy or angry reactions. Seated customers step into the aisle before reacting.
- A chime plays when a customer enters. The results screen plays a reward cue when you earn at least one star and a closing cue when you earn zero stars.
- All six dining rooms share the original booth proportions, seating positions, and tabletop layering. Each day has its own finishes, window lighting, and stitched entrance mat. Day 2 uses green booths and alternating gingham runners, Day 3 has turquoise booths and cream tickets on a chrome rail beside the register, and Day 4 has blue booths, walnut tables, and rainy windows. Animated chandeliers, plants, and window details add motion around the edges of the room.
- **Day 5 · Lamplit Supper Club** has espresso tile, mulberry booth backs, dusty-rose cushions, and two honey-shaded lamps that light the walnut tabletops. Brass fans decorate the register counter, and a wine-colored woven mat marks the entrance.
- **Day 6 · Midnight Pepper Diner** has a pink neon chili in the right-hand window, charcoal-blue tile, stitched cherry-red vinyl, and smoked-silver tabletops. The brushed-metal counter has a thin teal strip, and the charcoal mat carries a stitched pepper emblem.
- The kitchen has a spinning wall fan, a hanging pan that rocks when the door opens, flickering oven fire, grill smoke, and bubbling fryer oil. Day 6 lights the kitchen with three hanging lamps. Baking and frying have sound cues and active cooking sounds routed through the **Effects** volume setting. Appliance audio stops on leaving the kitchen.

### Shift Progression

| Level | Shift | Time limit | Regular customers | Arrival gaps | Patience | ★ | ★★ | ★★★ |
| --- | --- | --- | ---: | --- | ---: | ---: | ---: | ---: |
| 1 | Cozy Diner | 5:00 | 6 | 11 s | 165 s | 500 | 1,250 | 2,100 |
| 2 | Pizza Bistro | 5:05 | 7 | 10 s | 170 s | 600 | 1,550 | 2,550 |
| 3 | Chicken Rush | 5:20 | 8 | 9 / 15 s | 180 s | 700 | 1,800 | 3,025 |
| 4 | Fryer Frenzy | 5:35 | 9 | 8 / 6 / 17 s | 190 s | 800 | 2,050 | 3,525 |
| 5 | Dinner Crowd | 5:55 | 10 | 7 / 6 / 18 s | 205 s | 900 | 2,350 | 4,050 |
| 6 | Final Shift | 6:15 | 11 | 7 / 5 / 19 s | 220 s | 1,000 | 2,700 | 4,600 |

Customers also arrive on their own at the listed intervals when you are away from the register. Your final score determines your stars even if the clock runs out with open tickets. One star unlocks the next level. Speed tips use the time from when a ticket is first in line to cook to its handoff. Consecutive correct orders earn combo bonuses. The HUD tracks your score, next star target, and **Petot**. Unlocked levels, best stars, total Petot, achievements, and settings are saved locally. **Reset Progress** on the main menu asks for confirmation before clearing levels, stars, Petot, and achievements.

Halfway through each shift, a bell rings and the soundtrack switches to rush music. Deliveries accepted from the **halfway mark until the clock runs out** earn **2× points**, including any speed tips and combo bonuses. Petot and delivery counts are unaffected. At **0:10**, the timer turns red, the whole screen pulses lightly, and a short–long beep pair repeats every two seconds until the shift ends.

### Cleaning Events

Equip the scanner in slot **1** and press **Q** in the diner. The scan dims the room and reveals spills and their tree connections for three seconds, with a five-second cooldown. Spills leave faint residue outside a scan and draw beneath the chef. Event timing and locations vary, and late shifts can spawn anywhere from three to six spills. Stand near the visible spill and press **E** when prompted. The same interaction range drives the prompt and cleaning, including tabletop spills you can reach from the aisle. Clear a spill's children before cleaning it, and finish with the source. Each spill is worth 25 base points, with a 75-point completion bonus on the source. Spawn locations are checked against the diner's collision layout using the chef's full collision shape.

### Customer Satisfaction

Every shift starts at 100%. A new mess gets 10 seconds of grace, then drains one percentage point every three seconds until cleanup. The mess timer pauses in tutorials, menus, and station overlays. An accepted order that expires costs 15 percentage points. Customers who leave the register before ordering have no effect.

Food and cleaning points are multiplied by rush and the current satisfaction percentage, then rounded once. Serving a dish refills satisfaction after the score is awarded. Petot earnings use their normal rules.

### Station Progression

Level numbers match the day numbers shown in the game. The difficulty tiers are Levels 1–2, Levels 3–4, and Levels 5–6. Adjust station difficulty in [station_difficulty.h](native/src/station_difficulty.h).

| Level | Burger trays | Spare ingredients | Gold zone starts | Time to lift | Pizza rules | Tray Trail slides |
| --- | ---: | ---: | ---: | ---: | --- | ---: |
| 1 | 5 | 0 | 1.7 / 4.0 / 7.3 s | 1.8 s | Fixed bins and normal topping toggles | 2–3 |
| 2 | 5 | 0–1 | 1.7 / 4.0 / 7.3 s | 1.6 s | Fixed bins and normal topping toggles | 2–3 |
| 3 | 4 | 1 | 1.7 / 4.0 / 7.3 s | 1.5 s | A wrong topping clears the current dough | 3–5 |
| 4 | 4 | 1–2 | 1.7 / 4.0 / 7.3 s | 1.4 s | A wrong topping clears the current dough | 3–5 |
| 5 | 3 | 1–2 | 1.7 / 4.0 / 7.3 s | 1.3 s | Same reset, randomized swaps after 3.0–4.5 s | 4–6 |
| 6 | 3 | 1–2 | 1.7 / 4.0 / 7.3 s | 1.2 s | Same reset, randomized swaps after 2.5–4.0 s | 4–6 |

- **Burger.** Drag the top ingredient onto another tray and build the displayed recipe exactly. Keep spare ingredients on other trays or move them to uncover a recipe layer. An invalid drop or canceled drag returns the ingredient to where it started. Press **Esc** during a drag to cancel it. Difficulty uses the shortest solution to any valid finish.
- **Fried Chicken.** The front basket's cursor moves through white, gold, and black for undercooked, golden, and burnt. The front basket continues cooking while the station is closed and freezes when the game is paused. Discard a bad piece and load a replacement with that piece's saved target.
- **Pizza.** From Level 3, a wrong topping clears only the toppings on the current dough. Baked pizzas, oven timers, and queue order are preserved. On Levels 5–6, two bins briefly highlight before swapping positions, with each ingredient's icon, label, and click target moving together.

Each new ticket uses its level's rules and keeps its progress when the station reopens. Pizza bins retain their positions and get a fresh interval before the next swap on reopening.

Tray Trail uses four verified layouts per tier. The first delivery on Level 6 starts with a four-slide layout. Match the arrows and patterned marks at tile edges to connect the route. The slide counts in the table are shortest solutions. The linked list checks the finished route and supplies the plate animation path.

## Data Structure Implementation

The game exposes its C++ data structures to GDScript through [Godot GDExtension](game/model/kitchen_adt.gdextension). [`kitchen_adt.h`](native/src/kitchen_adt.h) defines the queue and stack, and [`cooking_job.h`](native/src/cooking_job.h) uses them to enforce the station rules.

| Where | Structure | How it works |
| --- | --- | --- |
| Customer line | FIFO queue | Arrivals join the back. The cashier takes the order from the customer at the front. |
| Order tickets | FIFO queue | Accepted tickets join the back. Cooking takes the oldest ticket that still needs food. Delivering a selected ready plate removes its own ticket. |
| Burger trays | Three to five LIFO stacks | A legal move pops the top layer from one tray and pushes it onto another. The puzzle is solved when any tray matches the target stack. |
| Fryer baskets | FIFO queue | Loading adds a basket at the back. Its timer starts at the front, where lifting grades it against its own saved gold zone. |
| Pizza belt | FIFO queue | Each segment keeps a distinct saved recipe and its selected toppings. Baking the final requested segment completes the plate. |
| Cleaning spills | Tree | Leaves can be cleaned immediately. A parent unlocks after all its children are clean, and cleaning the root completes the event. |
| Tray Trail serving route | Singly linked list | The chef is the head. Each tile links to its neighbor when its outgoing arrow meets that neighbor's incoming edge. The customer is the tail, with a null next link. |

- **Queue (first in, first out).** `KitchenQueue` uses `std::deque<Variant>`. `enqueue()` adds an item to the back, `front()` reads the oldest item, and `dequeue()` removes it. `withdraw()` lets a customer leave the line or an expired ticket leave the queue without changing the order of the remaining entries.
- **Stack (last in, first out).** `IngredientStack` uses `std::vector<int64_t>`, with the last element as the top. `push()` adds a layer, `top()` reads it, and `pop()` removes it.
- **Singly linked list.** In [`tray_trail.h`](native/src/tray_trail.h), `tray_trail::trace_route()` follows the `next` pointers from the chef and checks that the route visits the required tiles in order before reaching the customer. `NativeTrayTrail::solved_route()` gives Godot the resulting cell sequence for animating the plate.

## Platform Support

The repository includes Windows x86-64 debug and release libraries. Android and Web have export presets and require native extension builds for their target platforms. See the build instructions below.

## Project Documentation

| Read | What's inside |
| --- | --- |
| [Prototype status notes](docs/current_status.md) | Earlier implementation and verification notes. |
| [Project plan](docs/plan.md) | Original design goals, implementation approach, and demo checklist. |
| [Character reference](assets/CHARACTERS.md) | Character IDs, sprite sheets, animation timings, and instructions for adding a customer. |

<details>
<summary>Build and test the native extension</summary>

### Building the C++ extension

Install SCons and a C++ compiler. From the project root, use the following to get the tested Godot C++ bindings and build with MinGW on Windows. Skip the clone and checkout if that dependency is already available at `native/godot-cpp`.

```powershell
git clone https://github.com/godotengine/godot-cpp.git native/godot-cpp
git -C native/godot-cpp checkout b0e3b1e4b78a606f48d162898afb5eeda533d2a9
scons -C native platform=windows arch=x86_64 target=template_debug use_mingw=yes build_profile=build_profile.json
scons -C native platform=windows arch=x86_64 target=template_release use_mingw=yes build_profile=build_profile.json
```

Use `template_debug` for the editor and debug exports, and `template_release` for release exports. For Android, install the Android SDK and NDK, then build with `platform=android` and each of `arch=arm64` and `arch=x86_64`. For Web, activate Emscripten and build with `platform=web arch=wasm32 threads=no`. Use the same build profile for both platforms. The Web preset enables GDExtension support and uses the single-threaded template.

### Verification

With Godot on PATH, run the following from the project root. Use a separate test profile or back up your local save first. The integration test writes progression data and removes `user://save_data.cfg` at the end.

```powershell
godot --headless --editor --import
godot --headless --max-fps 120 res://tests/ShiftTest.tscn
godot --headless --fixed-fps 60 res://tests/CustomerTest.tscn
godot --fixed-fps 60 res://tests/BurgerDragTest.tscn
godot --fixed-fps 60 res://tests/TrayInventoryTest.tscn
godot --headless --fixed-fps 60 --time-scale 3 res://tests/RebalanceTest.tscn
```

The integration scene checks the title transition, the Day 1 tutorial, native stacks and queues, all three cooking stations, Tray Trail cancel and reopen, exact score and star thresholds, the final warning, timeout, and retry. The customer test covers sprite frames, blinking, seating, reactions, and departures. The active kitchen is [`game/world/Kitchen.tscn`](game/world/Kitchen.tscn), which loads through the shift. The root-level `kitchen.tscn` is an older prototype.

</details>

## Team Capscicum

[Axel](https://github.com/apvillarubin-prog)

Zhea Kathreen

Lester Shane

[Neiljan](https://github.com/neiljan-dev)

