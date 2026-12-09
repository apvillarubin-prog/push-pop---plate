# Push, Pop & Plate

> Stack it right, serve it fast!

## Game Description

**Push, Pop & Plate** is a 2D cooking puzzle game built for CMSC 123. You play as a bell pepper chef running between the diner and the kitchen. Take orders at the register, cook the oldest ticket first, and deliver each plate before the customer's patience runs out.

Each dish has its own cooking minigame. Build a burger by moving layers between stacks, fry chicken by timing baskets in loading order, and bake pizzas by matching the recipes on a conveyor belt. All three dishes share a fourth minigame, **Tray Trail**, for delivery. Godot handles controls, scenes, and animation. C++ implements the data structures and puzzle rules.

The current build includes six timed shifts, a first-shift tutorial, and a redesigned diner and kitchen. The 1920 × 1080 interface includes a new main menu, level select, settings, live order tickets, a pause menu, updated cooking stations, and shift results.

## Figma Design

[![Push, Pop & Plate project cover from Figma](docs/images/figma-preview.png)](https://www.figma.com/design/bYSLpoegT7JBVLSGWKhRxz/GAME-DESIGNS?node-id=15-2)

**Figma** is the project's design and prototyping workspace. Start with the project overview and browse the design system, reusable UI components, wireframes, screen and environment designs, prototype flows, and pixel-art asset catalog. The current Godot build implements the redesigned menus, diner and kitchen layouts, shift HUD, station panels, and results screen.

[Open the Figma design](https://www.figma.com/design/bYSLpoegT7JBVLSGWKhRxz/GAME-DESIGNS?node-id=15-2)

## How to Play the Game

Open [`project.godot`](project.godot) in Godot 4.7 and press **F5**. The project includes the Windows x86-64 native libraries needed to run it in the editor. Click or tap the logo to start loading, then choose **Play** → **Day 1 · Cozy Diner**. The tutorial opens on your first Day 1 shift. On desktop, use **F11** or the fullscreen control in **Settings** to switch display modes.

| Action | Desktop | Android |
| --- | --- | --- |
| Move | **WASD** or arrow keys | Hold the on-screen arrows |
| Take an order, open a station, or start Tray Trail | **E** | Tap **USE** |
| Use station controls | Click, or select with **Tab** and activate with **Enter** | Tap the controls |
| Slide a Tray Trail tile into the empty space | Click or drag an adjacent tile | Tap or drag an adjacent tile |
| Close a station | **Esc** or the close button | Tap the close button |
| Pause or resume during a shift | **P** anywhere, **Esc** outside a station, or the HUD pause button | Tap the HUD pause button |
| Toggle fullscreen | **F11** | — |

1. **Take an order.** Interact at the register when the first customer reaches the till. Up to three customers can wait for their orders at once.
2. **Enter the kitchen.** Walk through the service door along the bottom edge of the diner. The HUD marks the oldest ticket **NEXT**. Use the station for that dish.
3. **Cook the dish.** A finished plate goes straight into the chef's hands. Closing a station keeps your progress while the shift clock, customer patience, and active cooking timers keep running.
4. **Deliver the plate.** Return through the kitchen's south service door. Approach the seated customer whose ticket number matches the plate and interact to open **Tray Trail**. Slide tiles into the empty space on the 4×4 board until their arrows form a continuous route from the chef to the customer's table. The plate follows the completed route and is served when it arrives. You can close the puzzle and keep the plate while the ticket is active. The shift and patience timers keep running.

| Dish | Station | Minigame |
| --- | --- | --- |
| **Burger** | Left grill | Select a source platform and a destination. Move one top layer at a time onto an empty platform or a larger layer. Rebuild the burger on **Plate C**. |
| **Fried Chicken** | Right fryer | Use **Coat** and **Load Basket** for each batch, then **Lift Front** to remove the oldest basket. With the default settings, lift each basket 4 to 8.5 seconds after loading it. One undercooked or burnt basket lowers the quality of the whole plate. |
| **Pizza** | Center brick oven | Toggle toppings until the front dough matches its recipe exactly, then bake it when the oven is free. Finish all three pizzas in belt order. You can top the next dough while the current one bakes. |

### Shift Progression

| Day | Shift | Time limit | ★ | ★★ | ★★★ |
| --- | --- | --- | ---: | ---: | ---: |
| 1 | Cozy Diner | 5:00 | 500 | 900 | 1,400 |
| 2 | Pizza Bistro | 4:50 | 600 | 1,050 | 1,500 |
| 3 | Chicken Rush | 4:45 | 700 | 1,200 | 1,600 |
| 4 | Fryer Frenzy | 5:00 | 800 | 1,350 | 1,800 |
| 5 | Dinner Crowd | 4:55 | 900 | 1,500 | 2,000 |
| 6 | Final Shift | 5:10 | 1,000 | 1,650 | 2,200 |

Your final score determines your stars, including when the clock runs out with open tickets. One star unlocks the next day. Keep serving after reaching a quota to earn more stars. Fast deliveries earn speed tips, and consecutive correct orders earn combo bonuses. The HUD tracks your score, next star target, and **Petot**. Unlocked days, best stars, total Petot, and settings are saved locally.

In the final minute, a bell rings and the soundtrack switches to rush music. Deliveries accepted at **1:00 or less** earn **2× points**, including any speed tips and combo bonuses. Petot and delivery counts are unaffected. At **0:10**, the timer turns red, the whole screen pulses lightly, and a short–long beep pair repeats every two seconds until the shift ends.

## Data Structure Implementation

The game exposes its C++ data structures to GDScript through [Godot GDExtension](game/model/kitchen_adt.gdextension). [`kitchen_adt.h`](native/src/kitchen_adt.h) defines the queue and stack, and [`cooking_job.h`](native/src/cooking_job.h) uses them to enforce the station rules.

| Where | Structure | How it works |
| --- | --- | --- |
| Customer line | FIFO queue | Arrivals join the back. The cashier takes the order from the customer at the front. |
| Order tickets | FIFO queue | Accepted tickets join the back. Only the front ticket can start cooking or be served. |
| Burger platforms | Three LIFO stacks | A legal move pops the top layer from one platform and pushes it onto another. The puzzle is solved when Plate C matches the target stack. |
| Fryer baskets | FIFO queue | Loading adds a basket and its start time at the back. Lifting takes the front basket and grades it by elapsed cooking time. |
| Pizza belt | FIFO queue | Each dough stores its recipe and selected toppings. Starting a bake takes the front dough off the belt and exposes the next one. |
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
| [Character reference](assets/CHARACTERS.md) | Character IDs, roles, appearance details, sprite sheets, and Aseprite files. |
| [Art export guide](tools/README.md) | How source artwork becomes Godot assets. |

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
```

The integration scene checks startup, the Day 1 tutorial, native stacks and queues, all three cooking stations, Tray Trail cancel and reopen, exact score and star thresholds, the final warning, timeout, and retry. The active kitchen is [`game/world/Kitchen.tscn`](game/world/Kitchen.tscn), which loads through the shift. The root-level `kitchen.tscn` is an older prototype.

</details>

## Team Capscicum

[Axel](https://github.com/apvillarubin-prog)

Zhea Kathreen

Lester Shane

[Neiljan](https://github.com/neiljan-dev)

