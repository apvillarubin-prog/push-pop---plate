# Push, Pop & Plate current status

## Implemented

| Area | Current behavior |
| --- | --- |
| FIFO queue | Customer arrivals, order tickets, fryer baskets, and pizza dough use the C++ queue. Withdrawal removes a matching entry while preserving the order of the others. |
| LIFO stack | The three burger platforms use C++ stacks. The default burger has a base bun, patty, and top bun. Set **Burger Layers** to `4` on the Session node in `game/model/Session.tscn` to add lettuce. |
| Cooking algorithms | C++ validates burger transfers, classifies fryer results, matches pizza toppings to recipes, and tracks oven progress. |
| Godot integration | The Godot scenes and scripts handle input, visuals, and station feedback. They call the C++ classes through the GDExtension. |

The implementation is in [kitchen_adt.h](../native/src/kitchen_adt.h) and [cooking_job.h](../native/src/cooking_job.h).

## Artwork sources

The Diner and Kitchen were designed as layered Adobe Photoshop files. The layers establish where objects such as diner tables, counters, and cooking equipment sit in each room. Godot uses the exported room images and separate furniture textures. [DinerDesign.psd](<../Game Assets New/DinerDesign.psd>) and [KitchenDesign.psd](<../Game Assets New/KitchenDesign.psd>)

The playable chef and customer sprites were drawn and animated in Aseprite. The `.aseprite` files contain tagged animation frames, which the project exports to PNG atlases and Godot `SpriteFrames` resources. [Character source files](<../Game Assets New/char>) and [art export script](../tools/extract_art.py)

## Verification

- **Windows x86-64** — Debug and release native libraries were built. The Godot headless integration suite passed **158 checks with 0 failures**, including all three stations and ticket expiry.
- **Windows release export** — The executable launched headlessly without errors. The executable and its companion DLL are in the local `dist/Windows C++/` folder.
- **Android and Web** — Both have extension configuration. Their platform-specific native builds and exports are pending verification.

See the [project plan](plan.md) for the demo and submission steps.
