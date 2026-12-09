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
