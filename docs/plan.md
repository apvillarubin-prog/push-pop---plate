# Push, Pop & Plate project plan

## Goal

Deliver a playable restaurant game that demonstrates FIFO queues and LIFO stacks. Implement the ADT operations and the algorithms being demonstrated in C++. Use Godot for the interface, controls, animation, and scenes.

## Implementation

- Use a FIFO queue for the customer line, order tickets, fryer baskets, and pizza belt. Demonstrate adding to the back, processing the front, and withdrawing a customer or ticket while preserving the order of the remaining entries.
- Use a LIFO stack for each burger platform. Demonstrate moving one top layer at a time, enforcing the layer-size rule, and checking whether Plate C matches the target burger.
- Use C++ for the fryer timing and quality checks, pizza recipe matching, and oven progression.
- Expose the C++ classes through a Godot GDExtension. Let the station screens call those classes and display the resulting state.

## Art workflow

- Structure the Diner and Kitchen layouts in Adobe Photoshop. Use layers to position furniture and equipment relative to each room's background, then export the composite and selected objects as PNGs for the Godot scenes.
- Create and animate the chef and customer sprites in Aseprite. Tag each animation, such as idle, walking, and customer reactions, so the export can preserve the frame order and timing for Godot.

## Verification and submission

1. Use the verified Windows x86-64 build for the class demo. Keep its native DLL beside the executable.
2. Demonstrate a complete shift with a burger, fried chicken, and pizza delivery. Show how an expiring ticket leaves the queue and how the burger limits moves to the top layer.
3. Re-run the Godot integration suite after any changes to the C++ extension or station behavior. Use the build and verification commands in the [README](../README.md).
4. If Android or Web is part of the submission, build the C++ extension for that target, export the game, and verify startup and all three stations on the target platform.

See [current status](current_status.md) for the latest verified results.
