class_name CookingJob
extends NativeCookingJob

const BURGER := "Burger"
const CHICKEN := "Fried Chicken"
const PIZZA := "Pizza"
const DISHES := [BURGER, CHICKEN, PIZZA]
const LAYERS := ["Top bun", "Lettuce", "Patty", "Base bun"]
const TOPPINGS := ["Tomato sauce", "Cheese", "Basil", "Pepperoni", "Peppers", "Olives"]
const PIZZAS := {
	"Margherita": ["Tomato sauce", "Cheese", "Basil"],
	"Pepperoni": ["Tomato sauce", "Cheese", "Pepperoni"],
	"Veggie": ["Tomato sauce", "Cheese", "Peppers", "Olives"]
}

func _init(food: String, batch: int, cook: float, window: float, bake: float, layers: int, rotation: int) -> void:
	setup(food, batch, cook, window, bake, layers, rotation, PIZZAS, TOPPINGS)
