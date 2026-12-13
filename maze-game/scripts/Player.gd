extends CharacterBody2D
@export var move_speed: float = 180.0

var move_direction: Vector2 = Vector2.RIGHT
var _auto_walk_active: bool = false 
var _last_dir: Vector2 = Vector2.ZERO

@onready var visual: Node2D = get_node_or_null("Visual")

func _physics_process(_delta: float) -> void:
	_handle_movement()
	move_and_slide()
	
func _handle_movement() -> void:
	var input_vector := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	if AccessibilitySettings.auto_walk:
			# let a dedicated action toggle auto-walk on/off mid-run
		if InputMap.has_action("toggle_auto_walk") and Input.is_action_just_pressed("toggle_auto_walk"):
				_auto_walk_active = not _auto_walk_active
				if _auto_walk_active and _last_dir == Vector2.ZERO:
					_last_dir = move_direction
		
		# let Space/Enter pause or resume auto-walk in place 
		if Input.is_action_just_pressed("ui_accept"):
			_auto_walk_active = not _auto_walk_active
			if _auto_walk_active and _last_dir == Vector2.ZERO:
				_last_dir = move_direction
		
		if input_vector != Vector2.ZERO: 
			_last_dir = input_vector.normalized()
			_auto_walk_active = true 
			velocity = _last_dir * move_speed
		elif _auto_walk_active and _last_dir != Vector2.ZERO:
			velocity = _last_dir * move_speed
		else: 
			velocity = Vector2.ZERO
	else: 
		_auto_walk_active = false
		_last_dir = Vector2.ZERO
		velocity = input_vector * move_speed
		

	if velocity != Vector2.ZERO:
		move_direction = velocity.normalized()
		if visual: 
			visual.rotation = move_direction.angle()

func reset_movement_state() -> void:
	velocity = Vector2.ZERO
	_auto_walk_active = false
	_last_dir = Vector2.ZERO
	move_direction = Vector2.RIGHT
	if visual: 
		visual.rotation = move_direction.angle()			
