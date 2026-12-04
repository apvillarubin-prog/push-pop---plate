extends Node2D

const CHEF_SPEED := 210.0
const STANDING_FRAME := 1

@onready var chef: CharacterBody2D = $Chef
@onready var chef_sprite: AnimatedSprite2D = $Chef/AnimatedSprite2D
@onready var interaction_area: Area2D = $Counter/InteractionArea
@onready var puzzle: Control = $PuzzleLayer/BurgerPuzzle


func _ready() -> void:
	interaction_area.body_entered.connect(_on_cooking_area_entered)


func _physics_process(_delta: float) -> void:
	if puzzle.visible:
		chef.velocity = Vector2.ZERO
		return

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	chef.velocity = direction * CHEF_SPEED
	chef.move_and_slide()
	if chef.get_position_delta().is_zero_approx():
		_stand()
	elif absf(direction.x) > absf(direction.y):
		chef_sprite.play(&"left" if direction.x < 0.0 else &"right")
	else:
		chef_sprite.play(&"up" if direction.y < 0.0 else &"down")


func _on_cooking_area_entered(body: Node2D) -> void:
	if body == chef:
		chef.velocity = Vector2.ZERO
		_stand()
		puzzle.show()


func _stand() -> void:
	if chef_sprite.is_playing():
		chef_sprite.stop()
		chef_sprite.frame = STANDING_FRAME
