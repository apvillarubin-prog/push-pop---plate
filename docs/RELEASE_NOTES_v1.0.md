# Push, Pop & Plate — Version 1.0 Initial Release Notes

> **Official Baseline Documentation**  
> **Tagline:** *"Stack it right, serve it fast!"*  
> This document establishes **Version 1.0** as the official initial release and historical technical baseline for *Push, Pop & Plate*, serving both as public release notes and as an authoritative reference for future Version 2.0 development.

| Document Metadata | Details |
| --- | --- |
| **Game Title** | Push, Pop & Plate |
| **Release Version** | Version 1.0 (Initial Release; Android preset `version/name="1.0"`, `version/code=1`) |
| **Developer** | Team Capsicum (Axel, Zhea Kathreen, Lester Shane, and Neiljan) |
| **Academic Context** | CMSC 123 (Data Structures and Algorithms) Final Project |
| **Engine & Tech Stack** | Godot 4.7 (`GL Compatibility` renderer) + C++17 (`godot-cpp` GDExtension `kitchen_adt`) |
| **Repository Timeline** | Initial commit: December 5, 2026 (`85252ef`) · Early Windows tag `windows-v1.0.0`: December 6, 2026 (`93ad512`) · v1.0 baseline `HEAD`: December 17, 2026 (`87640d7`, 57 commits) |
| **External Release Date** | No external storefront release date is recorded in the repository; the dates above reflect the Git commit history. |

---

## Table of Contents

- [1. Release Overview](#1-release-overview)
- [2. Game Overview](#2-game-overview)
- [3. Core Gameplay Mechanics](#3-core-gameplay-mechanics)
- [4. Features and Content](#4-features-and-content)
- [5. User Interface and Experience](#5-user-interface-and-experience)
- [6. Art and Visual Design](#6-art-and-visual-design)
- [7. Audio Design](#7-audio-design)
- [8. Technical Implementation](#8-technical-implementation)
- [9. Controls and Accessibility](#9-controls-and-accessibility)
- [10. Performance and Compatibility](#10-performance-and-compatibility)
- [11. Known Issues and Limitations](#11-known-issues-and-limitations)
- [12. Development Credits](#12-development-credits)
- [13. AI Usage and Transparency Disclosure](#13-ai-usage-and-transparency-disclosure)
- [14. Future Development](#14-future-development)

---

## 1. Release Overview

**Push, Pop & Plate** Version 1.0 is the complete initial release of Team Capsicum's single-player 2D pixel-art cooking puzzle and diner time-management game. Built originally for **CMSC 123 (Data Structures and Algorithms)**, Version 1.0 pairs classic restaurant service pressure with interactive puzzles powered directly by custom C++17 Abstract Data Types (ADTs) exposed to Godot 4.7 via GDExtension.

### Release Summary

- **Complete 6-Day Campaign:** Six handcrafted, timed shifts progressing from **Day 1 · Cozy Diner** (with a quick-start tutorial) to **Day 6 · Final Shift**, featuring escalating order volume, tighter cooking windows, dynamic environmental palettes, and star-based progression.
- **Unlockable Endless Night Shift:** Clearing Day 6 with at least one star unlocks a survival mode with stack-shuffled customer/dish pools, accelerating arrivals, periodic Rush Surges, and persistent personal-best tracking.
- **Three Distinct Cooking Stations & Delivery Puzzle:** Stack-based **Burger Grill**, FIFO queue-based **Chicken Fryer**, FIFO belt-based **Pizza Oven**, and a 4×4 linked-list sliding-tile **Tray Trail** delivery puzzle.
- **Spill Scanner & Hierarchical Cleaning:** Tree-structured diner spills that must be scanned and cleaned from outer leaf spots inward before customer satisfaction drains.
- **Cosmetic Progression & Secrets:** Bankable **Petot** currency, the **Chef Wardrobe** (7 total skins), **Mystery Pot** milestone reward reveals, and the hidden Day 1 **PUNCH!** achievement.

---

## 2. Game Overview

### Concept & Genre

- **Genre:** Single-player 2D top-down pixel-art cooking puzzle, restaurant management, and arcade time-management game.
- **Premise:** Players step into the apron of a red bell pepper chef managing both the front-of-house dining room and the back-of-house kitchen of a bustling neighborhood diner.

### Objectives

1. **Serve Customers Before Patience Runs Out:** Greet arriving guests at the register, seat them in booths, prepare their orders accurately in the kitchen, and deliver plated meals to their tables.
2. **Meet Star Quotas:** Earn enough points during each timed shift to achieve 1, 2, or 3 stars (Bronze, Silver, or Gold medals). Earning at least 1 star unlocks the next day.
3. **Maintain Satisfaction & Cleanliness:** Prevent order expirations and clean hierarchical floor spills to keep diner satisfaction near 100%, maximizing score multipliers.
4. **Collect Petot & Unlock Cosmetics:** Bank Petot from served dishes and achievements to purchase Chef Wardrobe skins, and complete milestones to claim free rewards from the Mystery Pot.
5. **Survive Endless Night Shift:** After clearing Day 6, test endurance in Endless mode to set high scores and plate counts before 3 orders expire or satisfaction drops to 0%.

### Core Gameplay Loop

1. **Greet & Take Orders:** Approach the front customer in the register line (or ring the **Service Bell** on the HUD counter to call the next guest early for bonus points) and press `E` / `USE` to accept their order and seat them at an open booth.
2. **Transition & Cook (`NEXT` Ticket):** Walk south through the animated service door into the kitchen. Interact with the station matching the oldest unfinished ticket marked **NEXT** (Burger Grill, Chicken Fryer, or Pizza Oven). Closing a station preserves puzzle progress while the shift timer, customer patience, and active oven/fryer timers continue running.
3. **Manage the Tray Belt:** Completed dishes automatically fill the first open slot of the 3-plate tray (`Slots 2–4`), allowing up to three finished plates to be carried simultaneously and delivered in any order.
4. **Navigate Delivery (`Tray Trail` or Direct Handoff):** Select a ready plate and interact with its matching seated customer. Under **Smart Tray Pacing** conditions, solve the 4×4 **Tray Trail** sliding-tile path puzzle to connect the chef to the table (or perform an immediate handoff during calm periods).
5. **Scan & Clean Spills:** Equip the **Spill Scanner** (`Slot 1`) in the diner to reveal hidden spill dependency trees for 3 seconds, then clean outer leaf spills first before clearing the root source.

---

## 3. Core Gameplay Mechanics

### 3.1 Customer Queue, Booth Seating & Service Bell

- **Waiting Line (`game/world/diner.gd`, `game/world/customer.gd`):** Up to **3 waiting guests** (`MAX_WAITING_GUESTS = 3`) can stand in the register queue simultaneously, and up to **3 active seated orders** (`MAX_ACTIVE_SEATS = 3`) can be open at once across **7 booth seats** mapped to 5 foreground table-lip occlusion regions. Seating prioritizes unoccupied booth tables before sharing a table lip.
- **Line Abandonment:** Waiting customers have `line_patience` equal to their archetype-adjusted patience. If unserved in line before patience reaches `0`, they react angrily and exit. In Endless Mode, line abandonment increments `endless_expired` and deducts `15` satisfaction.
- **Service Bell (`Ring Bell`):** Located in the HUD Service Counter. Usable when in the diner within `84 px` of the register (`BELL_STAND`), with fewer than 3 waiting guests, no untaken front-of-line order, remaining arrivals in the shift, and a clear entrance doorway. Ringing the bell spawns the next customer immediately, resets the arrival timer, and awards **`+15` base points** (`BELL_BONUS`, scaled by Rush and Satisfaction).

### 3.2 Customer Archetypes

Days 1 and 2 spawn **100% Regular** customers. Starting on **Day 3** (Days 3–6 and Endless Night Shift), each non-special arrival rolls an archetype:

| Archetype | Spawn Rate (Day 3+) | Patience Multiplier | Visual Indicator | Gameplay & Scoring Modifiers |
| --- | --- | --- | --- | --- |
| **Regular** | 60% (100% Days 1–2) | `1.00×` | Cream speech bubble (`#fff0ca`), no badge | Standard `+250` base score, `+50` speed tip, `5` Petot (`+2` on fast delivery = `7` Petot), `-15` satisfaction on expiry. |
| **Commuter** (`FAST`) | 25% | `0.72×` | Teal/gold lightning badge, ice-blue bubble (`#dff8ff`), HUD `FAST` chip | **2× Speed Tip** (`+100` base points instead of `+50`) and **`+3` extra Petot** (`8` Petot total) on fast delivery; `-15` satisfaction on expiry. |
| **Critic** (`CRITIC`) | 15% | `0.85×` | Gold crown badge, warm-gold bubble (`#fff3c2`), HUD `CRITIC` chip | **`+120` Critic Serve Bonus**, immediately restores satisfaction to `100%`, and grants **Critic Boost (`1.10×`)** to the next resolved dish's base total. Expiry costs **`-25` satisfaction** (`15 + 10` penalty). |

### 3.3 Cooking Stations

#### Burger Grill (Left Station — LIFO Stack Puzzle)
- **Data Structure:** Uses C++ `IngredientStack` columns (`5` trays on Days 1–2, `4` trays on Days 3–4, `3` trays on Days 5–6).
- **Ingredients:** 6 layers ordered narrowest/top (`0`) to widest/bottom (`5`): `0: Top bun`, `1: Lettuce`, `2: Cheese`, `3: Tomato`, `4: Patty`, `5: Base bun` (displayed as ranks `1–6` in the `TARGET STACK` guide).
- **Transfer Rules:** Only the top exposed ingredient on a tray can be dragged (with pixel-alpha hit testing at `alpha > 0.2`; clicking buried layers wiggles them in place). A layer may only be placed onto an **empty tray** or onto a **wider or equal layer** (`source.top() <= dest.top()`). Valid targets highlight green/gold; invalid hovered trays highlight red. Pressing `Esc` or `Q` during a drag cancels and returns the layer.
- **Recipe & Scramble Generation:** 7 filling combinations (`Lettuce`, `Patty`, `Double Patty`, `Lettuce + Cheese + Patty`, `Cheese + Patty`, `Lettuce + Tomato + Patty`, and `All 4 fillings`), always framed by `Base bun` and `Top bun` (first 3 available Days 1–2; 6 on Days 3–4; all 7 on Days 5–6) without consecutive repeats. Spare decoy layers (`0–2` depending on day, capped at 6 total layers on the board) are added. Reverse **Breadth-First Search (BFS)** across all base-$N$ board states selects a non-repeating unsolved starting deal within an exact minimum move window (`2–3` moves on Day 1 up to `8–9` moves on Day 6) where not all layers begin on one tray. Completing the exact `goal` stack on **any** tray finishes the burger.

#### Chicken Fryer (Right Station — FIFO Queue & Timing)
- **Batch & Targets:** Each order requires **`2` or `3` golden pieces** (`batch_count`). Target fry durations are shuffled without repetition per order from three zones on a `10.0s` doneness bar: **Early (`1.7s`)**, **Middle (`4.0s`)**, and **Late (`7.3s`)**.
- **Workflow:** Click **COAT** to prepare a raw piece → click **LOAD BASKET** to enqueue it into the FIFO `baskets` queue (only the **FRONT** basket actively fries while queued baskets wait) → watch the live timer, rising oil bubbles, golden sizzle audio cue, and cursor entering the gold zone → click **LIFT FRONT** (or press `Space`).
- **States & Recovery:** Baskets transition from `Queued` → `Undercooked` → `Golden` (valid for `lift_window`: `1.8s` on Day 1 down to `1.2s` on Day 6) → `Burnt`. Lifting an `Undercooked` or `Burnt` piece sets `rejected_piece` and blocks further lifts until clicking **DISCARD & RETRY** (also usable directly on a `Burnt` front basket still in oil), which re-enqueues that piece's target time into `pending_pieces` so a replacement must be coated, loaded, and fried golden.

#### Pizza Oven (Center Station — FIFO Conveyor Belt & Parallel Baking)
- **Belt & Bins:** Each order queues **`2` or `3` dough segments** onto the FIFO **Pizza Belt** (`KitchenQueue`). Six ingredient bins provide toppings: `0: Tomato sauce`, `1: Cheese`, `2: Basil`, `3: Pepperoni`, `4: Peppers`, `5: Olives`.
- **Recipes:** Drawn without repetition per order from 8 combinations (`Tomato sauce + Cheese`, `Cheese + Basil`, `Cheese + Pepperoni`, `Tomato sauce + Basil + Olives`, `Cheese + Peppers + Olives`, `Tomato sauce + Cheese + Basil`, plus 4-topping recipes `Tomato sauce + Cheese + Pepperoni + Peppers` and `Tomato sauce + Cheese + Peppers + Olives` unlocked from Day 3).
- **Parallel Prep:** Toggle toppings to match the front segment's recipe, then click **BAKE FRONT** (or press `Space`) to dequeue it into the oven (`2.5s` bake timer). While one pizza bakes, the next dough advances to the front so toppings can be prepped concurrently.
- **Day 3+ & Day 5+ Modifiers:** Starting on **Day 3**, selecting any topping not required by the front segment immediately **clears all added toppings** on that dough. On **Days 5–6**, two random topping bins highlight gold for `0.5s` and **swap positions** every `3.0–4.5s` (Day 5) or `2.5–4.0s` (Day 6); swaps pause while any topping button is held down.

### 3.4 Tray Belt, Delivery & Tray Trail

- **3-Slot Plate Tray (`NativePlateTray`):** Finished dishes fill the first empty slot among `Slots 2–4` (auto-selecting the slot if hands are empty and the scanner is not actively equipped). Serving or expiring an order clears only its slot without shifting remaining plates and auto-advances selection to the next occupied slot (`next_occupied`).
- **Tray Trail (`4×4` Sliding-Tile Linked-List Puzzle):**
  - **Board Layout:** 15 tiles + 1 empty space (`128×128 px` cells). Node `0` (`chef`, tinted with the player's equipped skin) and Node `8` (`customer` at a table) are fixed anchors; Nodes `1–7` are directional path tiles with incoming/outgoing connectors and arrows; Nodes `9–14` are plain floor tiles.
  - **Verified Presets:** 12 BFS-verified layouts (4 per difficulty tier: Days 1–2 with `2–3` slides, Days 3–4 with `3–5` slides, Days 5–6 & Endless with `4–6` slides, with Day 6's first delivery pinned to a 4-slide preset), combined with horizontal/vertical bit-flip mirroring (`layout & 4`, `layout & 8`) based on ticket ID.
  - **Route Validation:** Sliding an adjacent tile into the hole updates `rebuild_tile_connections()`, linking tiles where `to.incoming == -from.outgoing`. Connected tiles from the chef glow gold/mint in real time (with `std::bitset<15>` cycle protection). Completing a continuous path to the customer animates the dish across the route and resolves delivery. Closing (`Esc`) keeps the plate on the tray belt.
- **Smart Tray Pacing:** Tray Trail opens when **(a)** `first_delivery_done` is false, **(b)** Rush is active, **(c)** `2` or more plates are carried, or **(d)** an active spill tree exists in the diner — awarding **`+25` base points** (`tray_trail_bonus`). Otherwise, interacting at the table performs an immediate handoff with a glint and audio cue.

### 3.5 Spill Scanner & Hierarchical Cleaning

- **Spill Spawning (`game/world/cleaning.gd`):** After the first order is taken (`next_id > 1`), spill events trigger in the diner after `22–38s` initially and `48–75s` after full cleanup (`5.0s` retry if fewer than 3 reachable locations exist). Candidate locations from 10 diner spots are validated using 2D physics shape queries and `cast_motion` along entrance routes so spills never spawn in blocked areas.
- **Tree Dependency (`NativeCleaningTree`):** Spawns `3` to `MAX_SPOTS_BY_DAY` (`[3, 3, 4, 5, 6, 6]`) spots arranged in predefined parent-index trees of depth `0–2`. Unscanned spills appear as faint `22%` opacity residue.
- **Scanner & Leaf-First Cleaning:** Activating the **Scanner** (`Slot 1` + `Q`, double-clicking/tapping `Slot 1`, or pressing `E`/`USE` when idle) dims the diner for **`3.0s`** (`5.0s` cooldown) and draws parent-child dependency lines, colored arcs, and depth dots (`#ff626e` root, `#ffc45f` depth 1, `#62e9ff` depth 2). Pressing `E`/`USE` within `52 px` cleans a spot only when `dirty_children == 0` (outermost spills first). Cleaning awards **`+25` base points** per spot plus **`+75` base bonus** when the tree is cleared. Uncleaned spills have a **`10.0s` grace period**, then drain **`1` satisfaction every `3.0s`**.

### 3.6 Scoring, Rush, Satisfaction & Petot

- **Point Scaling Formula:**
  $$\text{Points} = \text{round}\left(\frac{\text{Base Points} \times \text{Rush Multiplier} \times \text{Satisfaction}}{100}\right)$$
  where `Rush Multiplier` is `2` during Rush and `1` otherwise.
- **Dish Base Total (`250` base `score_happy` + bonuses):**
  - **Speed Tip:** `+50` (`+100` for Commuters) if `clock - front_since <= deadline`, where `deadline = base_dish_time + level_allowance + chicken_adjustment` (`Burger: 17.0s`, `Fried Chicken: 19.0s + max(0, sum(fry_targets) - 4.0)s`, `Pizza: 22.5s`; level allowances Days 1–6: `[0.0, 0.3, 0.8, 1.0, 1.3, 1.5]s`). `front_since` starts when a ticket becomes `next_to_cook()`.
  - **Combo Streak:** `(streak - 1) * 25` for consecutive served orders (`streak >= 2`); resets on expiry or disappointment.
  - **Tray Trail Bonus:** `+25` when delivered via Tray Trail under Smart Tray Pacing.
  - **Critic Bonuses:** `+120` flat base bonus on serving a Critic, plus a **`1.10×` multiplier** (`round(base_total * 1.10)`) applied to the *next* resolved dish.
- **Other Score Sources:** Ring Bell (`+15` base), Spill Spot (`+25` base), Spill Tree Completion (`+75` base), and **Early Finish Time Bonus** (Campaign only, when all guests are resolved with `> 0` served before timeout): `round(time_left * 3.0 * satisfaction / 100)`.
- **Rush Mechanics:**
  - **Campaign (Halfway Rush):** Active for the second half of every shift (`time_left <= shift_duration * 0.5`), displaying `"Halfway rush! 2× points"` for `3.5s`.
  - **Endless Night Shift (Rush Surge):** Triggers at `90s` elapsed and repeats every `90s` for **`30.0s`** (`90–120s`, `180–210s`, etc.), displaying `"Rush surge! 2× points"` for `3.5s`.
- **Satisfaction (`0–100%`):** Starts at `100%`. Serving any order restores satisfaction to `100%`. Expired orders deduct `15` (`25` for Critics); uncleaned spills deduct `1` every `3.0s` after grace; Endless line abandonments deduct `15`.
- **Petot Currency:** Each served dish awards **`5` Petot** (`+2` on fast delivery = `7`; `+3` for fast Commuter = `8`). Earned shift Petot is banked into `total_petot` at shift completion (except Day 1's `+26` Petot `PUNCH!` reward, which is banked and saved immediately upon delivery).

---

## 4. Features and Content

### 4.1 Campaign Mode (6 Timed Shifts)

Earning 1, 2, or 3 stars awards **BRONZE**, **SILVER**, or **GOLD** medals on Shift Results and unlocks the next day (`stars >= 1`).

| Day | Shift Name | Duration | Guests (Menu) | Base Patience | Arrival Spacing | Star Quotas (1★ / 2★ / 3★) | Burger (Trays / Fillings Pool / Moves / Extras) | Fryer Golden Window | Pizza Rules |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **Day 1** | Cozy Diner | 300s (5:00) | 6 (+1 Punch*) | 165s | 11s | 500 / 1,250 / 2,100 | 5 / 3 recipes / 2–3 / 0 | 1.8s | 2–3 toppings |
| **Day 2** | Pizza Bistro | 305s (5:05) | 7 | 170s | 10s | 600 / 1,550 / 2,550 | 5 / 3 recipes / 3–4 / 0–1 | 1.6s | 2–3 toppings |
| **Day 3** | Chicken Rush | 320s (5:20) | 8 | 180s | 9s, 15s | 700 / 1,800 / 3,025 | 4 / 6 recipes / 4–5 / 1 | 1.5s | 4-topping recipes; wrong-topping reset |
| **Day 4** | Fryer Frenzy | 335s (5:35) | 9 | 190s | 8s, 6s, 17s | 800 / 2,050 / 3,525 | 4 / 6 recipes / 5–6 / 1–2 | 1.4s | Wrong-topping reset |
| **Day 5** | Dinner Crowd | 355s (5:55) | 10 | 205s | 7s, 6s, 18s | 900 / 2,350 / 4,050 | 3 / 7 recipes / 6–7 / 1–2 | 1.3s | Reset + bin swaps (3.0–4.5s) |
| **Day 6** | Final Shift | 375s (6:15) | 11 | 220s | 7s, 5s, 19s | 1,000 / 2,700 / 4,600 | 3 / 7 recipes / 8–9 / 1–2 | 1.2s | Reset + bin swaps (2.5–4.0s) |

*\*On Day 1, while `punch_unlocked` is `false`, Punch (`customer-14`) spawns second-to-last with a `0.5s` post-Punch arrival spacing, making 7 total arrivals.*

### 4.2 Endless Night Shift

- **Unlock Condition:** Clear Day 6 with at least 1 star (`level_stars[5] > 0`).
- **Gameplay Rules:** Uses Day 6 midnight diner visuals, `220s` base patience (modified by archetypes), randomized Day 5 or Day 6 station difficulty (`randi_range(4, 5)`), stack-based `NativeDrawPile` shuffling for the 13 regular customer sheets and 3 dishes, arrival spacing accelerating from `9.0s` down to `4.5s` (`-0.25s` per arrival), and recurring `30.0s` Rush Surges every `90.0s`.
- **End Conditions & Records:** Ends when **3 orders expire or abandon the line** (`ENDLESS_MAX_EXPIRED = 3`) or **Satisfaction reaches `0%`**. Tracks and saves `best_endless_score` and `best_endless_served`, displaying `"NEW PERSONAL BEST!"` when either record is broken.

### 4.3 Character Roster

- **Playable Chef (`new_chef`):** Red bell pepper chef in a white jacket and red neckerchief (`128×128` atlas regions across 7 animations: `idle`, `walk_down`, `walk_left`, `walk_right`, `walk_up`, `happy`, `angry`), layered with `chef_expressions.png` for procedural blinks and side glances, kitchen idle bobbing, and a `0.8s` plating grin.
- **Customer Cast (14 Sprite Sheets):**
  - **13 Regular Guests (`customer1`–`customer9`, `customer-10`–`customer-13`):** Shuffled without repetition each campaign shift (and via `NativeDrawPile` in Endless). Each sheet uses 9 animation rows (`idle`, 4 walk directions, `happy`, `angry`, `seat_right`, `seat_left`) with auto-indexed 12- or 16-column grids, procedural eye-blinks every 2–5 rest loops, and dynamically cropped head portraits on HUD order tickets.
  - **Special Guest (`customer-14` — Punch):** A monkey carrying a smaller monkey, appearing exclusively on Day 1 until the `PUNCH!` achievement is unlocked.

### 4.4 Chef Wardrobe & Mystery Pot (7 Cosmetic Skins)

All skins reuse the `new_chef.png` / `new_chef.tres` animation rig with distinct RGB color modulation across the playable diner/kitchen chef, Main Menu diner vignette, and Tray Trail board. Skins are purely cosmetic.

| ID | Name | Rarity | Unlock Method | Requirement / Cost | Color Tint `(R, G, B)` | Description |
| --- | --- | --- | --- | --- | --- | --- |
| `default` | **Classic Pepper** | Common | Default | Equipped at start (Free) | `(1.00, 1.00, 1.00)` | *"The original white jacket."* |
| `peach` | **Peach Pepper** | Common | Mystery Pot | Complete first delivery (`delivery = 1`) | `(1.00, 0.74, 0.67)` | *"A peach apron for your first delivery."* |
| `mint` | **Mint Pepper** | Rare | Wardrobe Shop | **25 Petot** (Day 1+) | `(0.65, 1.00, 0.85)` | *"A cool mint uniform."* |
| `punch` | **Punch Pepper** | Rare | Mystery Pot | Unlock **PUNCH!** on Day 1 (`punch = 1`) | `(0.58, 0.81, 1.00)` | *"A sky-blue jacket for a banana hero."* |
| `berry` | **Berry Pepper** | Epic | Mystery Pot | Reach / Unlock Day 3 (`day >= 3`) | `(0.85, 0.65, 1.00)` | *"A berry-purple jacket."* |
| `gold` | **Golden Pepper** | Legendary | Wardrobe Shop | **100 Petot** + Reach Day 6 (`day >= 6`) | `(1.00, 0.80, 0.40)` | *"Golden colors for the final shift."* |
| `sunset` | **Sunset Pepper** | Legendary | Mystery Pot | Earn **12 total stars** across Days 1–6 | `(1.00, 0.52, 0.23)` | *"A fiery orange coat for a star chef."* |

### 4.5 Hidden Achievement & Easter Eggs

- **PUNCH! Achievement:** On Day 1 (when `punch_unlocked` is `false`), Punch orders a **Banana**. Accepting the order enables pickup at the upper-left kitchen ingredient bins (`E   Pick up Banana`, occupying 1 tray slot; `Q` returns it to the kitchen). Serving Punch completes immediately without Tray Trail, triggers `"Achievement unlocked   •   PUNCH!"`, banks **`+26` Petot** immediately, unlocks the **Punch Pepper** Mystery Pot reward, and retires Punch from subsequent shifts.
- **Day 1 Speech-Bubble Easter Egg (`game/world/customer.gd`):** On Day 1 (non-Endless), satisfied customers `#2` and `#4` display a hardcoded two-line reaction (`"Convict\nSara Duterte"`) in their speech bubble instead of the standard happy voice lines.

---

## 5. User Interface and Experience

- **Splash Screen (`SplashScreen.tscn`):** A 6.0-second interactive opening over `assets/title/restaurant.jpg` featuring a virtual camera pan/zoom/bank, parallax polygon cutouts (plant, signboard, booth seat, counter), masked exterior traffic headlights and walking silhouettes, a 2D articulated snapping chef (`opening/chef.gd`), flying `PUSH,`, `POP &`, and `PLATE` wordmarks, a pulsing `"Press Any Key"` prompt, and a multi-stripe diagonal transition sweep (`opening/sweep.gd`). Skippable on any valid key, click, gamepad button, or touch.
- **Main Menu (`Title.tscn`):** Features a live, continuously looping diner vignette (`title_diner.gd`) where 3 random customers enter, sit, receive Burger/Pizza/Fried Chicken from the equipped chef, and depart; a left marquee panel with wave/hover scaling and pixel dust/spark particles; navigation to **PLAY**, **CHEF WARDROBE**, **MYSTERY POT**, **SETTINGS**, **CREDITS**, and **QUIT** (with a `160 ms` mixer drain in `menu_exit.gd`); and a bottom-right **RESET PROGRESS** confirmation modal.
- **Level Select (`LevelSelect.tscn`):** 2×3 grid of Day 1–6 cards displaying star ratings, score quotas, lock status, total banked Petot, and a full-width **ENDLESS NIGHT SHIFT** banner showing personal-best score and plates served.
- **Chef Wardrobe & Mystery Pot (`Wardrobe.tscn`, `MysteryPot.tscn`):** The Wardrobe supports rarity/ownership filtering, a 7-pose animated previewer (`<` / `>`), `NEW` badge dismissal, collection completion meter, and purchase confirmation. The Mystery Pot lists milestone progress bars and plays a 2.8-second animated simmering/lid-popping reveal (`reward_pot.gd` at 15 Hz idle / 24 Hz reveal, skippable via `Skip` or `Esc`).
- **In-Game HUD & Overlays (`HUD.tscn`, `tray_belt.gd`, `rush_overlay.gd`):**
  - **Order Queue:** Displays up to 3 active tickets with customer head portraits, color-coded order chips, `NEXT` / `WAITING` / `COOKING` / `READY` status, `FAST` / `CRITIC` badges, and `NORMAL` / `WARNING` (`≤ 50%`) / `CRITICAL` (`≤ 25%`) patience bars.
  - **Stats & Service Counter:** Displays animated Score (`2×` badge during Rush), Petot counter, shift timer (turns red in final 10s), Star quota/Endless counter, Satisfaction bar, `Ring Bell` button with block-reason feedback, `Slot 1` Scanner with cooldown bar, and `Slots 2–4` Tray Belt.
  - **Contextual Hints, One-Time Tips & Rush Overlay:** Bottom-left hint bar, top-center notice banner, non-repeating `TIP` banners (`5.0s`), and a station-mode top status strip showing mini ticket bars, flashing `! CRITICAL` / `SPILL` badges, score, timer, and a pulsing red screen-edge warning tint during the final 10 seconds.
  - **Tutorial, Pause Menu & Shift Results:** Day 1 quick-start overlay (`TutorialOverlay.tscn`), `PauseMenu.tscn` (Resume, Restart, Settings, Level Select, Main Menu), and receipt-style `ShiftResults.tscn` breaking down orders served, speed/combo bonuses, cleaning/time bonuses, final score, medals, and Petot earned.
  - **Developer Admin Commands (`admin_commands.gd`):** Available only in debug/editor builds via the top-left `A` toggle (`Complete Dish`, `Finish Level`, `4× Speed`, and `Skip Tray Trail`).

---

## 6. Art and Visual Design

- **Art Direction:** Crisp 2D pixel-art aesthetic (`TEXTURE_FILTER_NEAREST` default canvas filter) paired with flat, un-antialiased `StyleBoxFlat` UI panels, `4 px` ink outlines, and offset drop shadows.
- **Brand Color Palette:**
  - Dark Espresso Backdrop: `#211a1d` · Cream Panel: `#fff0d3` · Alt Parchment: `#f4dfba` · Slate Rail: `#4a4246` · Ink: `#2a1f1d`
  - Pepper Red (Primary): `#e94b35` · Diner Gold (Secondary): `#ffc857` · Mint Teal (Accent): `#4ca58b` · Danger Red: `#e63946`
- **Typography & Cursors:** Uses `PixelifySans` (Regular, SemiBold, Bold) for headings/labels, a custom-generated CC0 tabular pixel numeral font (`DinerDigits-Bold.ttf`, built via `tools/generate_hud_font.py`) for scores/timers/tickets, and three custom pixel cursors (`pointer.png`, `glove.png`, `blocked.png`).
- **Dynamic Day Environments (`dining_room_art.gd`, `world_light.gd`, `booth_finish.gdshader`):** Each of the 6 campaign days transforms the diner and kitchen via room tinting (`DAY_LIGHTS`), custom GLSL shader recoloring of booth vinyl/tabletops/trim (`booth_finish.gdshader`), procedural window skylines with animated street traffic (plus Day 4 rain, Day 5 passersby, and Day 6 midnight stars/sweeping headlights/neon pepper sign), and day-specific props (pie dome, pizza boxes, order rail, umbrella stand, table lamps, brass counter fans, kitchen peels, fry cartons, plate stacks).
- **Procedural Pixel VFX (`pixel_fx.gd` & `world_light.gd`):** Renders kitchen grill heat shimmer/smoke/sparks, wood-fired oven flames/embers, bubbling fryer oil and basket lifts, swinging service doors and hanging pans, footstep crumbs, welcome sparkles, happy glints, angry puffs, and dish steam.

---

## 7. Audio Design

- **Bus Architecture (`game/ui/audio.gd`):** Three buses (`Master` default `100%`, `Music` default `65%`, `Effects` default `100%`) plus an `SFX ON/OFF` toggle, persisted in `user://save_data.cfg`.
- **Music Soundtrack:**
  - **Original Synthesized Loops (`tools/render_diner_music.py`, 22,050 Hz mono WAV):** `title.wav` (84 BPM), `cozy_diner.wav` (102 BPM), `pizza_bistro.wav` (120 BPM), `chicken_rush.wav` (112 BPM), `fryer_frenzy.wav` (124 BPM), `dinner_crowd.wav` (130 BPM), `final_shift.wav` (126 BPM), plus `rush_bell.wav`, `after_hours.wav`, and `kitchen.wav`.
  - **Rush Crossfading:** Entering Rush cues `rush_bell.wav` and executes a `0.75s` cosine/sine crossfade into **Hyperfun** (`Hyperfun.mp3`, Days 1–5) or **Pixelland** (`Pixelland.mp3`, Day 6 & Endless).
- **Sound Effects & Voices:**
  - **6-Channel Polyphonic SFX Pool:** Sequence-based oldest-voice stealing with `±3.5%` pitch jitter on `tap`, `topping_tap`, and `tile_slide`.
  - **Synthesized Action Cues (`tools/render_diner_effects.py`):** Includes `logo_drop`, `logo_pop`, `logo_plate`, `layer_pop`, `layer_land`, `basket_clink`, `basket_lift`, `golden_sizzle`, `oven_door`, `service_door`, `tile_slide`, `tile_settle`, `station_ready`, `handoff`, `grumble`, `shift_reward`, `shift_closed`, `entry_chime`, `order_received`, and `last_seconds.wav` (synced to the final 10-second countdown beats).
  - **Kitchen Appliance Loops:** Live looping `fry.wav`, `oven_loop.wav`, and `fryer_loop.wav` tied to active cooking state.
  - **Voiced Customer Reactions:** 10 recorded clips (`customer_happy.wav`–`05`, `customer_unserved.wav`–`05`) cycled sequentially and paired with matching speech-bubble text.

---

## 8. Technical Implementation

### 8.1 Engine, Renderer & Display Scaling

- **Engine:** Godot 4.7 using the `GL Compatibility` renderer (`gl_compatibility`, `d3d12` Windows driver).
- **Viewport & Coordinate Bridge:** Design resolution `1920×1080` (`1280×720` default window override, `canvas_items` stretch). The `Display` autoload bridges the legacy `990×540` room art space (`ART_SCALE = 1920 / 990 ≈ 1.9394`, `EXTRA_HEIGHT ≈ 16.875 px`), while 1080p UI layers apply `1.0 / ART_SCALE` compensation.
- **Autoload Singletons:** `Display` (`game/ui/display.gd`), `Session` (`game/model/Session.tscn` / `session.gd`), and `Audio` (`game/ui/audio.gd`).

### 8.2 C++17 GDExtension (`kitchen_adt`) & Data Structures

Built with **SCons** (`native/SConstruct`) against **godot-cpp** (`b0e3b1e`) using a minimal `build_profile.json` (`RefCounted`, `OS`, `FileAccess`, `Image`, `WorkerThreadPool`). `native/src/register_types.cpp` binds 10 native classes: `NativeChefSkins`, `KitchenQueue`, `IngredientStack`, `NativeCookingJob`, `NativeCleaningTree`, `NativeTrayTrail`, `NativeCustomerRoute`, `NativeDrawPile`, `NativeGuestRegistry`, and `NativePlateTray`.

| Data Structure | Header (`src/adt/`) | Native Wrapper (`native/src/`) | Role & Complexity |
| --- | --- | --- | --- |
| **Stack** | `stack.h` | `ingredient_stack.cpp`, `cooking_job.cpp`, `draw_pile.cpp` | `std::vector`-backed LIFO stack for Burger Grill tray columns and Endless `NativeDrawPile` pools (`O(1)` push/pop/top). |
| **Queue** | `queue.h` | `kitchen_queue.cpp`, `cooking_job.cpp`, `burger_layout.cpp` | `std::deque`-backed FIFO queue with order-preserving `withdraw()` for waiting line, order tickets, fryer baskets, pizza belt, and BFS state queue. |
| **Deque** | `deque.h` | `customer_route.cpp` | Double-ended waypoint queue: consumes targets from front (`pop_front`) and redirects unseated departures via `pop_back`/`push_back`. |
| **Fixed Array** | `fixed_array.h` | `plate_tray.cpp` | `std::array<Dictionary, 3>` for non-shifting 3-slot tray storage (`first_empty`, `remove_order`, `next_occupied`). |
| **Hash Table** | `hash_table.h` | `chef_skins.cpp` | Separate-chaining table (`std::vector<std::list<std::pair<Key, Value>>>`) with `String::hash`, `0.75` max load factor, and pointer-preserving `std::list::splice` growth (`O(1)` expected, `O(n)` worst-case). |
| **Cleaning Tree** | `cleaning_tree.h` | `native_cleaning_tree.cpp` | Parent-indexed `Spot` vector tracking `depth` and `dirty_children` to enforce leaf-first spill cleaning. |
| **Grid** | `grid.h` | `tray_trail.cpp` | Flat `std::array` 4×4 board mapping `(x, y)` cells to `tray_trail::Node*` pointers. |
| **Singly Linked List** | `linked_list.h` | `tray_trail.cpp` | Intrusive `Node* next` chain linking matching tile edges with `std::bitset<15>` cycle protection. |

Additionally, `NativeGuestRegistry` (`guest_registry.cpp`) maintains an insertion-ordered Godot `Dictionary` of active guests, and `burger_layout::calculate_minimum_moves_per_state` (`burger_layout.cpp`) performs reverse BFS over an implicit base-$N$ state graph to guarantee exact move counts.

### 8.3 Persistence, Tooling & Automated Verification

- **Save System (`user://save_data.cfg`):** Godot `ConfigFile` storing `[progress]` (`unlocked_day`, `level_stars`, `total_petot`, `chef_skins`, `best_endless_score`, `best_endless_served`, `tutorial_seen`, `first_delivery_done`, `punch_seen`, `punch_unlocked`, `seen_tips`) and `[settings]` (`sound_on`, `master_volume`, `music_volume`, `effects_volume`, `screen_shake`), with defensive clamping, legacy save migration, and rollback on write failure.
- **Asset & Build Tooling (`tools/`, `addons/`):** Includes `generate_hud_font.py`, `index_customers.gd`, `render_chef_expressions.ps1`, `render_diner_music.py`, `render_diner_effects.py`, and an experimental `GDScript to C++` editor plugin (`addons/gd_to_cpp`).
- **Automated Test Suite (`tests/`):** 11 Godot integration test scenes (`ChefSkinsTest`, `WardrobeTest`, `MysteryPotTest`, `ShiftTest`, `CustomerTest`, `CleaningRecipesTest`, `PunchTest`, `BurgerDragTest`, `TrayInventoryTest`, `RebalanceTest`, supporting `--reduced-motion` and `--level-six-steady`) and 2 standalone C++17 native unit tests (`hash_table_test.cpp`, `tray_trail_native_test.cpp`).

---

## 9. Controls and Accessibility

### 9.1 Input Mapping

| Action | Keyboard & Mouse | Android / Touch (`--touch-controls`) |
| --- | --- | --- |
| **Move Chef** | `W` `A` `S` `D` or Arrow Keys | On-screen directional D-pad (`touch_controls.gd`) |
| **Interact (Order / Cook / Serve / Clean / Pickup)** | `E` | `USE` button on Service Counter |
| **Ring Service Bell** | Click `RING BELL` on Service Counter | Tap `RING BELL` on Service Counter |
| **Select Plate Slot** | `2`, `3`, `4` (or Numpad `2–4`) or click slot | Tap tray slot `2–4` |
| **Equip / Trigger Spill Scanner** | `1` to select + `Q` (or click Slot `1` / press `E` when idle) | Tap Slot `1` to select, then tap again or press `USE` |
| **Return Banana (Day 1)** | `Q` while holding Banana | — *(Keyboard-only shortcut; Banana can still be delivered)* |
| **Station & Tray Trail Controls** | Click buttons, drag burger layers, click/drag Tray Trail tiles, `Space` to Bake Front / Lift Front | Tap buttons, drag burger layers, tap/drag Tray Trail tiles |
| **Cancel Drag / Close Station** | `Esc` or Close button (`Q` also cancels burger drag) | Close button or Android Back (`NOTIFICATION_WM_GO_BACK_REQUEST`) |
| **Pause / Resume Shift** | `P`, `Esc` (outside stations), or HUD Pause button | HUD Pause button |
| **Toggle Fullscreen** | `F11` or Settings menu button | Disabled on mobile |

### 9.2 Accessibility Features

- **Reduced Motion Mode:** Disabling **Screen Shake** in Settings (or launching with `-- --reduced-motion`) disables camera/world shake, skips the animated Splash Screen intro, bypasses Mystery Pot simmer/reveal animations for instant results, and disables Wardrobe/Pot button press-scale motion.
- **Multi-Modal Feedback:** Urgency states combine color shifts with explicit text badges (`WARNING`, `CRITICAL`, `! CRITICAL`, `SPILL`, `! PATIENCE`), pulsing kitchen door indicators, and audio cues.
- **Control Metadata & Audio Granularity:** Key HUD, station, and menu buttons define `accessibility_name` and `tooltip_text`, and audio offers independent Master, Music, and Effects sliders alongside a quick SFX mute toggle.

---

## 10. Performance and Compatibility

| Target Platform | Status | Verified Details & Requirements |
| --- | --- | --- |
| **Windows (`x86_64`)** | **Completed & Verified** | Prebuilt static MinGW debug and release DLLs (`kitchen_adt.windows.template_debug.x86_64.dll`, `kitchen_adt.windows.template_release.x86_64.dll`) are tracked in `game/model/bin/`. `Windows Desktop` export preset is configured with `embed_pck=true` and `s3tc_bptc=true`. |
| **Android (`arm64-v8a`, `x86_64`)** | **Partially Implemented** | Touch controls, mobile fullscreen guard, back-button handling, and `Android` export preset (`com.pushpopplate.game`, `version/name="1.0"`, immersive mode) are implemented. Requires building `.so` binaries via SCons with Android SDK/NDK and target-device testing. |
| **Web (`wasm32`)** | **Partially Implemented** | Single-threaded GDExtension export preset (`extensions_support=true`, `thread_support=false`, `canvas_resize_policy=2`) is configured. Requires building `.nothreads.wasm` binaries via Emscripten and browser verification. |

### Performance & Optimization Notes

- **Minimal GDExtension Footprint:** `native/build_profile.json` strips `godot-cpp` bindings down to 5 engine classes (`RefCounted`, `OS`, `FileAccess`, `Image`, `WorkerThreadPool`), with static C++ runtime linking on Windows/Android.
- **Cached & Bounded Rendering:** Customer `SpriteFrames`, blink variants, and cropped HUD head portraits are cached statically in `customer_art.gd`; `world_light.gd` throttles procedural background redraws to 20 Hz (`0.05s`); `reward_pot.gd` caps reveal bursts to 32 particles at 15–24 Hz; and `GL Compatibility` ensures broad GPU support.

---

## 11. Known Issues and Limitations

To preserve an accurate historical baseline, the following implemented states, gaps, and quirks are documented as of Version 1.0:

1. **Unbuilt Android & Web Native Libraries *(Partially Implemented)*:** Only Windows `x86_64` native DLLs are compiled and tracked in `game/model/bin/`. Android `.so` and Web `.wasm` binaries must be compiled with SCons before exporting to those platforms.
2. **Bypassed Startup Intro Video *(Unused Asset)*:** Commit `d763f00` changed `run/main_scene` from `StartupIntro.tscn` to `SplashScreen.tscn`, bypassing `assets/video/Team-Capsicum-Intro.ogv` (~1.89 MB) at runtime while `README.md` still references skipping the team video.
3. **Dormant `"Disappointed"` Dish Resolution & Unused `CookingJob.PIZZAS` *(Dormant Code)*:** `NativeCookingJob` keeps `quality = true` and enforces discarding bad chicken pieces rather than plating low-quality dishes, making `score_poor` (`50`), `petot_poor` (`1`), and `diner.poor` unreachable in normal play. Likewise, `CookingJob.PIZZAS` (`Margherita`, `Pepperoni`, `Veggie`) is ignored in `native/src/cooking_job.cpp` (`(void)pizza_recipes;`) in favor of 8 index-based topping combinations.
4. **Palette-Tinted Chef Skins Only *(Design Limitation)*:** All 6 unlockable chef variants apply RGB tinting to `new_chef.png` rather than providing distinct outfit geometry or custom sprites.
5. **Non-Rebindable Controls & Non-Persistent Fullscreen *(Technical Limitation)*:** Input bindings are fixed in `project.godot`, and fullscreen state (`F11`) is not persisted in `user://save_data.cfg` across launches.
6. **Experimental `GDScript to C++` Addon & Empty Legacy Folder *(Experimental / Residual)*:** `addons/gd_to_cpp` is an experimental editor draft converter supporting only basic scalar/vector statements (flagging unsupported lines with `// TODO`), and an empty `puzzle/bin/` folder remains from early prototyping.
7. **Minor Textual & Easter Egg Quirks:**
   - `assets/title/team.png` renders `"TEAM CAPSCICUM"` in its raster lettering.
   - `SettingsScreen.tscn` labels `[Q]` as `"Clear Stack Selection (Pop)"` without mentioning its primary diner Spill Scanner role.
   - `game/world/customer.gd` includes a hardcoded Day 1 easter egg on satisfied guests `#2` and `#4` displaying `"Convict\nSara Duterte"`.

---

## 12. Development Credits

- **Development Team — Team Capsicum:**
  - **Axel** ([`apvillarubin-prog`](https://github.com/apvillarubin-prog))
  - **Zhea Kathreen**
  - **Lester Shane**
  - **Neiljan** ([`neiljan-dev`](https://github.com/neiljan-dev))
- **Academic Project:** Created for **CMSC 123 (Data Structures and Algorithms)**.
- **Art & Audio Direction:** Original diner/kitchen layouts, synthesized diner music loops, action cues, service bell, and procedural pixel VFX by the *Push, Pop & Plate* team (using Adobe Photoshop, Aseprite, Figma, Godot shaders, and Python synth scripts). Selected sprites and base room backgrounds used generative AI due to project time constraints (see [Section 13](#13-ai-usage-and-transparency-disclosure)).
- **Third-Party Music:**
  - [*Hyperfun*](https://incompetech.com/music/royalty-free/index.html?Search=Search&isrc=USUAN1400038) — Kevin MacLeod ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/))
  - [*Pixelland*](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1500076) — Kevin MacLeod ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/))
- **Fonts & Engine:**
  - **Pixelify Sans** (`PixelifySans-Regular.ttf`, `SemiBold.ttf`, `Bold.ttf`)
  - **DinerDigits-Bold** (`DinerDigits-Bold.ttf`, CC0 1.0 Universal, generated via Python `fontTools`)
  - **Godot Engine 4.7**, **godot-cpp** (`b0e3b1e`), and **SCons**

---

## 13. AI Usage and Transparency Disclosure

During the development of **Version 1.0**, Team Capsicum selectively used generative AI for certain visual sprites, base room backgrounds, and UI/UX implementation assistance solely due to strict schedule and submission time constraints for the CMSC 123 final project.

### Where AI Was Used in Version 1.0

| Area / Asset Path | AI Role & Provenance | Engine Integration & Human Work |
| --- | --- | --- |
| **Customer & Splash Sprites** (`assets/characters/diner_cast/`, `assets/title/`) | Generative AI was used under time constraints to produce selected sprites, including the `2720×1530` customer cast sheets (`customer1.png`–`customer9.png`, `customer-10.png`–`customer-14.png`) and opening splash artwork (`restaurant.jpg`, `chef.png`, `team.png` — accounting for the `"TEAM CAPSCICUM"` raster lettering quirk noted in Section 11). | Sliced, auto-indexed (`tools/index_customers.gd` for 12/16-column row detection), and wired into runtime `SpriteFrames`, blink loops, and HUD head portraits via `game/world/customer_art.gd` and `game/ui/opening/`. |
| **Base Room Background Plates** (`assets/sprites/ui/main_menu_diner_bg.png`, `assets/sprites/ui/kitchen_bg.png`) | Both `1376×768` base background PNGs contain embedded IPTC/XMP provenance metadata (`"Made with Google AI"`, `trainedAlgorithmicMedia`). | Paired with hand-authored collision geometry, the `booth_finish.gdshader` GLSL surface shader, and procedural GDScript pixel rendering (`dining_room_art.gd`, `world_light.gd`) for daily themes, counters, windows, weather, and animated appliances. |
| **UI / UX Implementation Assistance** (`game/ui/`) | AI assisted with building and refining UI/UX screens, layouts, and visual polish under project time constraints. | Integrated into Godot scenes (`HUD.tscn`, `Title.tscn`, `LevelSelect.tscn`, `Wardrobe.tscn`, `MysteryPot.tscn`, `PauseMenu.tscn`, `ShiftResults.tscn`) alongside `Session` state and `Audio` cues. |

### Human-Engineered & Procedural Systems

The core C++17 Abstract Data Type (ADT) implementations (`src/adt/`, `native/src/`) were written mostly by the team, alongside the core game design, world/station logic (`game/world/`, `game/stations/`), procedural pixel VFX (`pixel_fx.gd`, `reward_pot.gd`), custom tabular font generation (`tools/generate_hud_font.py`), procedural WAV music and SFX synthesis (`tools/render_diner_music.py`, `tools/render_diner_effects.py`), and the automated Godot/C++ test suite (`tests/`).

---

## 14. Future Development

**Version 1.0** establishes the complete, tested, and verified baseline of *Push, Pop & Plate* across its core 6-day campaign, Endless Night Shift, three C++-driven cooking stations, Tray Trail delivery puzzle, hierarchical spill cleaning, and Chef Wardrobe / Mystery Pot progression.

- **Replacement of AI-Generated Sprites:** In Version 1.0, AI-generated sprites were used only for selected assets due to academic project time constraints. For **Version 2.0**, **all AI-made sprites will be replaced with original human-made sprites** crafted specifically for the game.
- **Historical Reference:** As development transitions toward Version 2.0, this document serves as the baseline reference for all Version 1.0 systems, scoring formulas, ADT architectures, and known limitations. Additional Version 2.0 features, expansions, and architectural changes will be documented separately as they are designed and implemented.
