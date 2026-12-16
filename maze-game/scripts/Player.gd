extends CharacterBody2D

## Controls player movement, optional auto-walk assistance, facing direction, 
## and high-contrast visual indicators inside the maze.

## Base movement speed in pixels per second.
@export var move_speed: float = 180.0

var move_direction: Vector2 = Vector2.RIGHT
var _auto_walk_active: bool = false 
var _last_dir: Vector2 = Vector2.ZERO
var _high_contrast: bool = false

@onready var visual: Node2D = get_node_or_null("Visual")

func _physics_process(_delta: float) -> void:
	_handle_movement()
	move_and_slide()
	
func _handle_movement() -> void:
	var input_vector := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	if AccessibilitySettings.auto_walk:
			# Let a dedicated action toggle auto-walk on/off mid-run
		if InputMap.has_action("toggle_auto_walk") and Input.is_action_just_pressed("toggle_auto_walk"):
				_auto_walk_active = not _auto_walk_active
				if _auto_walk_active and _last_dir == Vector2.ZERO:
					_last_dir = move_direction
		
		# Let Space/Enter pause or resume auto-walk in place 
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

## Enables or disables the high-contrast marker around the player and triggers a redraw.			
func set_high_contrast(enabled: bool) -> void:
	if _high_contrast == enabled:
		return 
	_high_contrast = enabled
	queue_redraw()

func _draw() -> void:
	if not _high_contrast:
		return
	# Draw a high-visibility fill and contrasting border so the player stands out
	draw_circle(Vector2.ZERO, 15.0, Color(1.0, 0.92, 0.15, 0.95))
	draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 32, Color(1.0, 0.04, 0.5, 1.0), 3.0)		
	
## Resets velocity, auto-walk state, and facing direction when starting a new maze.
func reset_movement_state() -> void:
	velocity = Vector2.ZERO
	_auto_walk_active = false
	_last_dir = Vector2.ZERO
	move_direction = Vector2.RIGHT
	if visual: 
		visual.rotation = move_direction.angle()			
