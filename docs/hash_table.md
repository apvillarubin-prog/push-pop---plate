# Hash table and chef skin registry

## Storage and operations

[HashTable](../src/adt/hash_table.h) is a C++17 template with key, value, and optional hash policy parameters. It defaults to std::hash. The chef registry supplies Godot String::hash. Equal keys must produce equal hashes. Use a nonthrowing, stable hash function.

The table computes hash(key) modulo bucket count. A vector owns the buckets and each bucket owns a linked list of key/value pairs. Different keys can share a bucket. Search compares keys along that chain, and removal unlinks only the matching node. The vector and lists release storage automatically.

The default capacity is eight, with a minimum of two. Before a successful insertion would exceed a load factor of 0.75, the table doubles capacity and splices existing nodes into their new chains. Pointers returned by find survive growth but expire when the entry is removed or the table is destroyed or replaced. Iteration order can change after growth.

| Operation | Result | Expected cost | Worst case |
| --- | --- | --- | --- |
| find, contains | Pointer or nullptr, presence flag | O(1) | O(n) |
| insert | False for duplicate keys, original value preserved | O(1) amortized | O(n) |
| update, remove | False for missing keys | O(1) | O(n) |
| size, capacity, load_factor | Entry count, bucket count, entries per bucket | O(1) | O(1) |
| for_each, growth | Visit entries or redistribute nodes | O(n + b) | O(n + b) |

Here n counts entries and b counts buckets. Storage is O(n + b). Costs assume constant-time hashing, equality and value copies. One long chain makes lookups linear. The growth cost in the insert row uses the fact that growth occurs near the load threshold.

[NativeGuestRegistry](../native/src/guest_registry.cpp) retains its existing ordered Godot Dictionary directly. Diner scenes keep a shared reference and expect arrival order. No second guest index is maintained.

## Collection API

[NativeChefSkins](../native/src/chef_skins.h) owns the sole registry and one equipped ID. [chef_skins.cpp](../native/src/chef_skins.cpp) defines the starter catalog and rules. [register_types.cpp](../native/src/register_types.cpp) registers the class with GDExtension.

- Register stable IDs before loading progress. Supply name, description, rarity (Common, Rare, Epic or Legendary), sprite path, SpriteFrames path, method, price, required day and tint. Use positive prices for petot and zero for milestone. The default method is reserved. Animation resources must match the chef layout, expressions and movement names. Include new assets in exports.
- Session.chef_skins.get_skin(id) returns a detached snapshot or an empty dictionary. current() returns the equipped snapshot. owns(id) checks ownership. list_skins(rarity, ownership) sorts by ID. Omit rarity with an empty string and use -1 for all, 0 for locked or 1 for owned. completion() returns the owned fraction from 0 to 1.
- Preview Petot eligibility with can_unlock(id, Session.total_petot, Session.unlocked_day). Use Session.unlock_chef_skin(id) to claim a milestone or purchase a known skin. Native unlock rejects missing, owned, unaffordable and premature claims with -1 and otherwise returns the remaining balance. Only banked Petot is spent.
- Use Session.equip_chef_skin(id) to equip an owned skin. [Session](../game/model/session.gd) saves changes, restores in-memory state on write failure and signals the [chef](../game/world/chef.gd) to refresh. Direct native mutations alone do not save or update the wallet.
- The progress section of user://save_data.cfg stores chef_skins as a dictionary with owned and unseen ID arrays and an equipped ID. Restore starts from the default, ignores unknown and malformed entries, and accepts only owned selections. Old saves and reset progress use Classic Pepper.

## Wardrobe integration

[Wardrobe.tscn](../game/ui/Wardrobe.tscn) opens from the main menu. [wardrobe.gd](../game/ui/wardrobe.gd) stores the selected ID, filters, preview pose and pending confirmation ID. It rebuilds cards from native snapshots and displays the full collection count even when filtered. The C++ hash table remains the sole source for ownership and price. Filtering scans the registry and the displayed results are sorted by rarity.

Explicitly selecting a card previews it and saves the dismissal of its NEW marker. Automatic preview selection keeps the marker. The purchase dialog starts with Cancel focused. Confirming passes the ID to Session, which calls native unlock with the current bank and unlocked day. The native rules run again at confirmation. A milestone card opens its matching Mystery Pot row. After an unlock the player can equip the skin separately.

[chef_art.gd](../game/world/chef_art.gd) checks for loadable resources and matching atlas dimensions, animation names, frame counts and regions. Session refuses purchases and equipment changes for unavailable assets. A saved selection with missing art falls back to Classic Pepper while retaining ownership. The title diner and gameplay chef apply the same frames and tint, and Tray Trail copies the idle texture and tint from the live chef.

## Free rewards and achievements

The same hash table stores each milestone as a skin with method `milestone` and price zero. The owned bit is the claim record. A second claim fails even if the first animation never ran. Older owned skins, including Berry Pepper, remain owned. Missing unseen lists default to empty. Reset progress clears the collection.

[Session.chef_progress()](../game/model/session.gd) reads the existing first delivery flag, PUNCH! achievement, highest unlocked day and sum of best day ratings. It passes these integer values to native `reward_info(id, progress)` for capped progress and eligibility. [MysteryPot](../game/ui/mystery_pot.gd) lists these snapshots in rarity order. Native `claim_reward` checks eligibility again, rejects shop skins and sets owned and unseen together. Session saves immediately and restores the previous state if saving fails. This path never changes Petot. The wardrobe and pot use [shared UI styles](../game/ui/collection_screen.gd).

### Register a reward

Add a stable ID to the catalog in [chef_skins.cpp](../native/src/chef_skins.cpp). Use a matching [chef sheet and animation resource](../assets/CHARACTERS.md). For example, the following registers a reward at 12 total stars using the existing sheet.

~~~cpp
register_skin("sunset", "Sunset Pepper", "A fiery orange coat for a star chef.", "Legendary",
        sprite, frames, "milestone", 0, 1, Color(1, 0.52, 0.23), "stars", 12);
~~~

For a day threshold set required_day to the desired day and omit goal and target. For other milestones set required_day to 1. Use goal `stars` with a positive target, or `delivery` or `punch` with the default target of 1. Use one skin ID per reward and register before loading saves. Rebuild the extension after changing the catalog. The wardrobe and pot populate from the registry automatically.

### Reveal and audio

[reward_pot.gd](../game/ui/reward_pot.gd) draws the pot, lid and steam on a 15 Hz timer while browsing and at 24 Hz during the 2.8 second reveal. A maximum of 32 burst particles share the drawing pass. The timer stops at the result. Reduced motion bypasses the timer and keeps the idle sprite and rarity text. Escape skips the animation or leaves the result. Disabling Screen Shake also enables reduced motion for these screens.

[Audio](../game/ui/audio.gd) routes all cues through the existing Effects bus. Buttons reuse tap, confirmation uses load_ready, the shake uses basket_clink, steam uses golden_sizzle, the lid uses basket_lift, the reveal uses shift_reward and equipping uses success. Dedicated steam and lid recordings are optional replacements. No new sound files are required.

## Tests

Run from the project root with a C++17 compiler and the rebuilt extension. Use a disposable Godot profile.

~~~sh
g++ -std=c++17 -Isrc tests/hash_table_test.cpp -o hash_table_test
./hash_table_test
godot --headless res://tests/ChefSkinsTest.tscn
godot --headless --fixed-fps 60 res://tests/WardrobeTest.tscn
godot --headless --max-fps 120 res://tests/MysteryPotTest.tscn
godot --headless --max-fps 120 res://tests/MysteryPotTest.tscn -- --reduced-motion
~~~

The native test forces all keys into one chain and separately tests normal redistribution. The scene checks the registry, bank, chef rendering state, save rollback, migration and reset.

WardrobeTest navigates the menu, clicks filters and transaction controls, checks every preview animation, restores a fresh registry, and exercises missing art and scrolling after registry growth.

MysteryPotTest checks eligibility, rollback, persistence before reveal, duplicate claims, all four effect profiles, reduced motion, mute, equipment, collection completion and NEW marker persistence.
