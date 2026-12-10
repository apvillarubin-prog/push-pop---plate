class_name CookingJob
extends NativeCookingJob

const BURGER := "Burger"
const CHICKEN := "Fried Chicken"
const PIZZA := "Pizza"
const DISHES := [BURGER, CHICKEN, PIZZA]
const LAYERS := ["Top bun", "Lettuce", "Cheese", "Tomato", "Patty", "Base bun"]
const TOPPINGS := ["Tomato sauce", "Cheese", "Basil", "Pepperoni", "Peppers", "Olives"]
const PIZZAS := {
	"Margherita": ["Tomato sauce", "Cheese", "Basil"],
	"Pepperoni": ["Tomato sauce", "Cheese", "Pepperoni"],
	"Veggie": ["Tomato sauce", "Cheese", "Peppers", "Olives"]
}

func _init(food: String, batch: int, bake: float, level: int, seed_value: int) -> void:
	setup(food, batch, bake, level, seed_value, PIZZAS, TOPPINGS)


func recipe_summary() -> String:
	match dish:
		BURGER:
			var layers := PackedStringArray()
			for layer in goal:
				layers.append(LAYERS[layer])
			return " → ".join(layers)
		PIZZA:
			var segments := PackedStringArray()
			for target in recipes:
				segments.append(topping_summary(target))
			return " → ".join(segments)
		CHICKEN:
			var zones := PackedStringArray()
			for target in fry_targets:
				zones.append("Early" if target < 3.0 else ("Late" if target > 6.0 else "Middle"))
			return "%d pieces · %s" % [batch_count, " → ".join(zones)]
	return ""


static func topping_summary(toppings: Array) -> String:
	var portions := PackedStringArray()
	for topping in TOPPINGS:
		var count := toppings.count(topping)
		if count > 0:
			portions.append(topping + (" ×%d" % count if count > 1 else ""))
	return " + ".join(portions)
