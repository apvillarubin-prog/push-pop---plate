extends RefCounted

const VERSION := "1.1"
const NOTICE_TITLE := "A quick note from Neiljan"
const NOTICE := "I built this prototype to explore the game’s direction, mechanics, and design. Everything is open to change. If you’d prefer to return to the original version from your initial commit, let me know. Feel free to edit, add, or remove anything. I’d love to hear your ideas."
const MINIGAMES := [
	{
		"title": "Burger",
		"icon": "burger",
		"steps": "Rebuild the recipe on Plate C. Move one top layer at a time onto a larger layer or an empty platform.",
		"adt": "C++ LIFO stacks\nPop from one platform and push onto another.",
	},
	{
		"title": "Fried Chicken",
		"icon": "golden",
		"steps": "Coat and load the chicken. Lift every basket in its own golden time window for a good batch.",
		"adt": "C++ FIFO queue\nLoad at the back. Lift the oldest basket from the front.",
	},
	{
		"title": "Pizza",
		"icon": "pizza",
		"steps": "Toggle toppings to match the front recipe exactly. When the oven is free, bake it. Finish all three pizzas.",
		"adt": "C++ FIFO queue\nBake the front dough to advance the belt.",
	},
]
