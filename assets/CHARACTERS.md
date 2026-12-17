# Character reference

| ID | Role | Sprite sheet | Appearance |
| --- | --- | --- | --- |
| `new_chef` | Chef | [new_chef.png](characters/new_chef.png) | Red bell pepper, white jacket and red neckerchief |
| `customer1` | Customer | [customer1.png](characters/diner_cast/customer1.png) | Dark uniform and peaked cap |
| `customer2` | Customer | [customer2.png](characters/diner_cast/customer2.png) | Blond hair and black suit |
| `customer3` | Customer | [customer3.png](characters/diner_cast/customer3.png) | Patterned headband and blue shirt |
| `customer4` | Customer | [customer4.png](characters/diner_cast/customer4.png) | Purple jersey and dark hair |
| `customer5` | Customer | [customer5.png](characters/diner_cast/customer5.png) | Silver hair, glasses and black jacket |
| `customer6` | Customer | [customer6.png](characters/diner_cast/customer6.png) | Red hoodie and dark hair |
| `customer7` | Customer | [customer7.png](characters/diner_cast/customer7.png) | Red shirt with lightning emblem |
| `customer8` | Customer | [customer8.png](characters/diner_cast/customer8.png) | Curly hair and green cloak |
| `customer9` | Customer | [customer9.png](characters/diner_cast/customer9.png) | Swept brown hair and dark coat |
| `customer-10` | Customer | [customer-10.png](characters/diner_cast/customer-10.png) | Dark hair, black suit and red tie |
| `customer-11` | Customer | [customer-11.png](characters/diner_cast/customer-11.png) | Orange hair and purple jersey |
| `customer-12` | Customer | [customer-12.png](characters/diner_cast/customer-12.png) | Orange hair and yellow dress |
| `customer-13` | Customer | [customer-13.png](characters/diner_cast/customer-13.png) | Black hair, glasses and brown vest |
| `customer-14` | Customer | [customer-14.png](characters/diner_cast/customer-14.png) | Monkey carrying a smaller monkey |

The chef also uses [chef_expressions.png](characters/chef_expressions.png). Each shift shuffles the customer sheets and uses each sheet at most once. Customers keep their assigned sheet through departure.

## Adding a chef skin

Use [new_chef.tres](characters/new_chef.tres) as the SpriteFrames template. Keep its 128×128 atlas regions, frame order, animation timing, alignment and expression placement. The chef uses idle, walk_down, walk_left, walk_right, walk_up, happy and angry. The expression overlay shares the original sheet coordinates.

Register a stable ID in [chef_skins.cpp](../native/src/chef_skins.cpp) with the sheet, SpriteFrames, tint, rarity, description, unlock method, Petot price and earliest day. The current variants reuse the default resources. Import any new assets, include them in exports and rebuild the extension. The wardrobe and Mystery Pot read the catalog directly. See [reward registration](../docs/hash_table.md#register-a-reward) for achievement goals and thresholds. Customer sheets use a different layout.

## Adding a customer

Place a `customer*.png` file in `assets/characters/diner_cast/` and import it in Godot. From the project root run `godot --headless --script tools/index_customers.gd` to refresh the sheet list. The indexer detects 12 or 16 columns independently for each of nine equal-height rows. Extra cells are ignored.

| Rows | Animation in row order | Frames per row | FPS | Loop |
| --- | --- | --- | --- | --- |
| 1 | Idle | 8 | 8 | Yes |
| 2–5 | Walk up, right, left, down | 8 | 10 | Yes |
| 6–7 | Happy, angry | 12 | 9 | No |
| 8–9 | Seat right, left | 4 | 4 | Yes |

Run `godot --headless --fixed-fps 60 res://tests/CustomerTest.tscn` to check the frames and customer lifecycle.
