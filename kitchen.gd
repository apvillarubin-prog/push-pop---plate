extends Node2D

const CHEF_SPEED := 210.0

@onready var chef: CharacterBody2D = $Chef
@onready var interaction_area: Area2D = $Counter/InteractionArea
@onready var controls: Label = $Controls
@onready var message: Label = $Message


func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	chef.velocity = direction * CHEF_SPEED
	chef.move_and_slide()

	var near_counter := interaction_area.overlaps_body(chef)
	if not near_counter:
		message.hide()
	elif Input.is_action_just_pressed("interact"):
		message.show()
	controls.visible = not message.visible
