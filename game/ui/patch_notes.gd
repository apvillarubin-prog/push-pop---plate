extends RefCounted

const VERSION := "1.1"
const NOTICE_TITLE := "A quick note from Neiljan"
const NOTICE := "I built this prototype to explore the game’s direction, mechanics, and design. Everything is open to change. If you’d prefer to return to the original version from your initial commit, let me know. Feel free to edit, add, or remove anything. I’d love to hear your ideas."
const MINIGAMES := [
	{
		"title": "Burger",
		"icon": "burger",
		"steps": "Drag the top ingredient onto another tray. Drop onto a larger layer or an empty tray. Keep extras off the recipe.",
		"adt": "C++ LIFO stacks\nPop from one platform and push onto another.",
	},
	{
		"title": "Fried Chicken",
		"icon": "golden",
		"steps": "Coat and load the chicken. Lift the front basket in gold. Discard a bad piece and load a replacement.",
		"adt": "C++ FIFO queue\nLoad at the back. Lift the oldest basket from the front.",
	},
	{
		"title": "Pizza",
		"icon": "pizza",
		"steps": "Toggle toppings to match the front recipe exactly. When the oven is free, bake it. Finish all three pizzas.",
		"adt": "C++ FIFO queue\nBake the front dough to advance the belt.",
	},
]
