# Push, Pop & Plate

> Stack it right, serve it fast!

## Game Description

**Push, Pop & Plate** is a 2D cooking puzzle game built for CMSC 123. You play as a bell pepper chef running between the diner and the kitchen. Take orders at the register, cook the oldest ticket first, and deliver each plate before the customer's patience runs out.

Each dish has its own minigame. Build a burger by moving layers between stacks, fry chicken by timing baskets in loading order, and bake pizzas by matching the recipes on a conveyor belt. The game uses Godot for controls, scenes, and animation, with the queue, stack, and cooking rules implemented in C++.

The current UI and visual identity are an initial playable prototype. **Figma** will be the primary tool for designing and prototyping the next version of the game's interface, with Godot used to implement the designs.

## Figma Design

[![Push, Pop & Plate project cover from Figma](docs/images/figma-preview.png)](https://www.figma.com/design/bYSLpoegT7JBVLSGWKhRxz/GAME-DESIGNS?node-id=15-2)

Explore the work-in-progress UI/UX redesign for **Push, Pop & Plate**. Start with the project overview and browse the design system, reusable UI components, wireframes, screen and environment designs, prototype flows, and pixel-art asset catalog.

[Open the Figma design](https://www.figma.com/design/bYSLpoegT7JBVLSGWKhRxz/GAME-DESIGNS?node-id=15-2)

## How to Play the Game

Each shift has six customers, two per dish. Serve at least five correctly to meet the goal. Follow the first burger ticket from the register to delivery, then watch the ticket cards for the next order. The results screen counts correct orders, poor-quality orders, and expired orders (including customers who left the line). Choose **Retry Shift** to play again.

Open [`project.godot`](project.godot) in Godot 4.7.2 and press **F5**. Close the prototype notice with **X**, press any key or click at the title screen, then choose **Start**. The project includes the Windows x86-64 native libraries needed to run it in the editor.

| Action | Desktop | Android |
| --- | --- | --- |
| Move | **WASD** or arrow keys | Hold the on-screen arrows |
| Take an order, open a station, or serve | **E** | Tap **USE** |
| Use station controls | Click, or select with **Tab** and activate with **Enter** | Tap the controls |
| Close a station | **Esc** or the close button | Tap the close button |
| Toggle fullscreen | **F11** | — |

1. **Take an order.** Interact at the register when the first customer reaches the till. Up to three customers can wait for their orders at once.
2. **Enter the kitchen.** Stand in the glowing strip at the bottom of the diner for about 0.3 seconds. Check the oldest ticket and interact with the station for that dish.
3. **Cook the dish.** Follow the station rules below. A finished plate goes straight into the chef's hands. Closing a station keeps your progress, and customer patience, frying, and baking continue as you move between rooms.
4. **Deliver the plate.** Leave through the glowing doorway in the kitchen's north wall. Go around the right side of the register and interact with the customer whose ticket number matches the plate.

| Dish | Station | Minigame |
| --- | --- | --- |
| **Burger** | Upper-left grill | Select a source platform and a destination. Move one top layer at a time onto an empty platform or a larger layer. Rebuild the burger on **Plate C**. |
| **Fried Chicken** | Right-hand fryer | **Coat** and **Load** each basket, then use **Lift front** to remove the oldest one. With the default settings, lift each basket 4 to 8.5 seconds after loading it. One undercooked or burnt basket lowers the quality of the whole plate. |
| **Pizza** | Lower-left brick oven | Toggle toppings until the front dough matches its recipe exactly, then bake it when the oven is free. Finish all three pizzas in belt order. You can top the next dough while the current one bakes. |

## Data Structure Implementation

The game exposes its C++ data structures to GDScript through [Godot GDExtension](game/model/kitchen_adt.gdextension). [`kitchen_adt.h`](native/src/kitchen_adt.h) defines the queue and stack, and [`cooking_job.h`](native/src/cooking_job.h) uses them to enforce the station rules.

| Where | Structure | How it works |
| --- | --- | --- |
| Customer line | FIFO queue | Arrivals join the back. The cashier takes the order from the customer at the front. |
| Order tickets | FIFO queue | Accepted tickets join the back. Only the front ticket can start cooking or be served. |
| Burger platforms | Three LIFO stacks | A legal move pops the top layer from one platform and pushes it onto another. The puzzle is solved when Plate C matches the target stack. |
| Fryer baskets | FIFO queue | Loading adds a basket and its start time at the back. Lifting takes the front basket and grades it by elapsed cooking time. |
| Pizza belt | FIFO queue | Each dough stores its recipe and selected toppings. Starting a bake takes the front dough off the belt and exposes the next one. |

- **Queue (first in, first out).** `KitchenQueue` uses `std::deque<Variant>`. `enqueue()` adds an item to the back, `front()` reads the oldest item, and `dequeue()` removes it. `withdraw()` lets a customer leave the line or an expired ticket leave the queue without changing the order of the remaining entries.
- **Stack (last in, first out).** `IngredientStack` uses `std::vector<int64_t>`, with the last element as the top. `push()` adds a layer, `top()` reads it, and `pop()` removes it.

## Development Roadmap

A full UI/UX and visual identity redesign is planned for the title screen, menus, shift HUD, cooking stations, and results screen. The redesign will use Figma to:

- **Wireframe and lay out screens.** Plan what players need to see and do on each screen before refining its layout and interface composition.
- **Prototype user flows.** Connect screens and interactions to test the experience from starting a shift through taking, cooking, and serving orders.
- **Build a design system.** Define color palettes, typography, and visual guidelines, then create reusable components such as buttons, ticket cards, and station panels.
- **Prepare designs for implementation.** Create UI assets and document layouts, component states, and interaction details for use in Godot.

## Project Documentation

| Read | What's inside |
| --- | --- |
| [Current status](docs/current_status.md) | Implemented systems, artwork sources, and platform verification. |
| [Project plan](docs/plan.md) | Design goals, implementation approach, and demo checklist. |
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

With Godot on PATH, run the following from the project root.

```powershell
godot --headless --editor --import
godot --headless --fixed-fps 60 res://tests/ShiftTest.tscn
```

The integration scene exercises menu navigation, collisions, customer arrivals, station controls, all three physical deliveries, ordering constraints, quality failures, expiring tickets and customer departure. It also checks that partially topped pizza survives a round trip between rooms. To capture the rendered screens under `.godot/`, run the test without `--headless` and append `-- --screenshots --display-checks`. This also exercises F11 and the Options toggle, multiple window sizes, and pointer input after restoring the window.

</details>

## Team Capscicum

[Axel](https://github.com/apvillarubin-prog)

Zhea Kathreen

Lester Shane

[Neiljan](https://github.com/neiljan-dev)

