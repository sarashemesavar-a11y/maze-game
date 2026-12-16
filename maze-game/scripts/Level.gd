extends Node2D

## Manages procedural maze generation, player exit detection, completion popup,
## and level-specific accessibility visuals.

# Scene node references
@onready var decorations_node: Node2D = $Decorations
@onready var tile_map_layer: TileMapLayer = $TileMapLayer
@onready var player: CharacterBody2D = $Player
@onready var randomize_button: BaseButton = $Randomize
@onready var exit_ui: CanvasLayer = $ExitUI
@onready var new_maze_button: Button = $ExitUI/CenterContainer/PanelContainer/VBoxContainer/NewMaze
@onready var exit_button: Button = $ExitUI/CenterContainer/PanelContainer/VBoxContainer/ExitGame
@onready var main_menu_button: Button = $ExitUI/CenterContainer/PanelContainer/VBoxContainer/MainMenu
@onready var backdrop: ColorRect = $ExitUI/ColorRect
@onready var center_container: CenterContainer = $ExitUI/CenterContainer
@onready var shader_bg: ColorRect = $BackgroundLayer/ShaderBg

var level_completed: bool = false

# Maze grid dimensions with odd numbers to ensure walls surround outer edges.
const ROWS: int = 25
const COLS: int = 25

# TileSet source IDs and atlas coordinates
const WALL_SOURCE_ID: int = 1
const PATH_SOURCE_ID: int = 2
const EXIT_SOURCE_ID: int = 3
const TILE_ATLAS_COORDS: Vector2i = Vector2i(0, 0)

#  Pixel size for a single maze tile
const TILE_SIZE: int = 32

# 2D grid representing maze layout (1 = wall, 0 = path)
var maze: Array = []
var rng := RandomNumberGenerator.new()
var exit_cell: Vector2i = Vector2i(COLS - 2, ROWS -2)
var overview_camera: Camera2D


func _ready() -> void:
	# Hide the completion popup until the player reaches the exit
	exit_ui.visible = false
	
	# Connect completion popup button actions
	new_maze_button.pressed.connect(_on_new_maze_pressed)
	if main_menu_button:
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	
	# Seed the RNG so each run generates a unique maze
	rng.randomize()
	
	# Set up overview camera
	_setup_overview_camera()
	
	# Listen for accessibility changes and UI actions
	_connect_signals()
	
	# Build and draw the initial maze, then position the player
	build_new_maze()
	
	# Apply the accessibility setting(s) already toggled in the main menu
	_apply_initial_accessibility()
	
func _physics_process(_delta: float) -> void:
	if level_completed or not player or not tile_map_layer:
		return
		
	# Check whether the player has stepped onto the exit tile 
	var player_cell: Vector2i = tile_map_layer.local_to_map(tile_map_layer.to_local(player.global_position))
	if player_cell == exit_cell:
		_on_maze_completed()
		
				
## Positions the overview camera framing the full maze.
func _setup_overview_camera() -> void:
	# Center camera over the full 25x25 maze and zoom out to fit
	if not has_node("OverviewCamera"):
		overview_camera = Camera2D.new()
		overview_camera.name = "OverviewCamera"
		add_child(overview_camera)
	else: 
		overview_camera = $OverviewCamera
		
	var maze_center := Vector2i(COLS * TILE_SIZE * 0.5, ROWS * TILE_SIZE * 0.5)
	overview_camera.position = maze_center
	overview_camera.zoom = Vector2(0.75, 0.75)
	overview_camera.enabled = true

func _connect_signals() -> void:
	# Connect signals safely (avoid duplicate connections)
	if not AccessibilitySettings.declutter_toggled.is_connected(_on_declutter_toggled):
		AccessibilitySettings.declutter_toggled.connect(_on_declutter_toggled)
	if not AccessibilitySettings.high_contrast_toggled.is_connected(_on_high_contrast_toggled):
		AccessibilitySettings.high_contrast_toggled.connect(_on_high_contrast_toggled)
	if randomize_button and not randomize_button.pressed.is_connected(build_new_maze):
		randomize_button.pressed.connect(build_new_maze)

## Generates a new maze, draws it on the TileMapLayer, and resets the player position.
func build_new_maze() -> void: 
	reset_maze()
	generate_maze()
	_set_exit_near_bottom_right()
	render_maze()
	_place_player_at_start()
			
		
func _apply_initial_accessibility() -> void: 
	_on_declutter_toggled(AccessibilitySettings.declutter_mode)
	_on_high_contrast_toggled(AccessibilitySettings.high_contrast)
	
func reset_maze() -> void:
	# Fill the entire grid with walls before carving paths
	maze.clear()
	for r in range(ROWS):
		var row: Array = []
		for c in range(COLS):
			row.append(1)
		maze.append(row)
	
			
func generate_maze() -> void:
	# Recursive backtracker algorithm to carve guaranteed solvable paths
	var stack: Array[Vector2i] = []
	var start := Vector2i(1,1)
	
	# Mark starting cell as walkable and push onto the stack
	maze[start.y][start.x] = 0 
	stack.append(start)
	
	# Step by two cells so walls stay intact between passages
	var directions: Array[Vector2i] = [
		Vector2i(0, -2), # Up 
		Vector2i(2, 0), # Right 
		Vector2i(0, 2), # Down 
		Vector2i(-2, 0) # Left 
	]
	
	while not stack.is_empty(): 
		var current: Vector2i = stack.back()
		var neighbors: Array[Vector2i] = []
		
		# Collect unvisited neighbor-cells within maze bounds
		for dir in directions: 
			var nx: int = current.x + dir.x
			var ny: int = current.y + dir.y
			if nx > 0 and nx < COLS - 1 and ny > 0 and ny < ROWS - 1: 
				if maze[ny][nx] == 1: 
						neighbors.append(Vector2i(nx, ny))
		
		if not neighbors.is_empty():
			# Pick a random unvisited neighbor and carve through the wall between them
			var chosen: Vector2i = neighbors[rng.randi_range(0, neighbors.size() - 1)]
			var between_x: int = current.x + int((chosen.x - current.x) / 2.0)
			var between_y: int = current.y + int((chosen.y - current.y) / 2.0)
			
			maze[between_y][between_x] = 0
			maze[chosen.y][chosen.x] = 0
			stack.append(chosen)
		else: 
			stack.pop_back() # Dead end -> backtrack to previous cell

func _set_exit_near_bottom_right() -> void: 
	var target := Vector2i(COLS - 2, ROWS -2)
	maze[target.y][target.x] = 0 
	
	# Ensure the exit is not boxed in
	if maze[target.y][target.x - 1] == 1 and maze[target.y - 1][target.x] == 1:
		maze[target.y][target.x - 1] = 0 
	exit_cell = target	

func render_maze() -> void: 
	# Rebuild all maze tiles from the current 2D grid state 
	tile_map_layer.clear()
	for r in range(ROWS):
		for c in range(COLS):
			var source_id: int = WALL_SOURCE_ID if maze[r][c] == 1 else PATH_SOURCE_ID
			tile_map_layer.set_cell(Vector2i(c, r), source_id, TILE_ATLAS_COORDS)
		
	# Place the exit tile at the bottom-right corner
	tile_map_layer.set_cell(exit_cell, EXIT_SOURCE_ID, TILE_ATLAS_COORDS)	

func _place_player_at_start() -> void: 
	# Center the player in starting corridor cell (1, 1)
	if player: 
		player.position = Vector2(1.5 * TILE_SIZE, 1.5 * TILE_SIZE)
		player.z_index = 2
		if player.has_method("reset_movement_state"):
			player.reset_movement_state()
		
# Pause player movement and display the completion popup 
func _on_maze_completed() -> void:
	level_completed = true
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	
	backdrop.modulate.a = 0.0
	center_container.modulate.a = 0.0
	exit_ui.visible = true
	
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(backdrop, "modulate:a", 1.0, 0.2)
	tween.tween_property(center_container, "modulate:a", 1.0, 0.2)
	new_maze_button.grab_focus()

# Reset completion state and generate a new maze 
func _on_new_maze_pressed() -> void:
	level_completed = false 
	exit_ui.visible = false
	build_new_maze()
	player.set_physics_process(true) 

# Navigate back to the main page	
func _on_main_menu_pressed() -> void: 
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")	
	
# Exit the application cleanly 
func _on_exit_pressed() -> void: 
	get_tree().quit()
	
func _on_declutter_toggled(enabled: bool) -> void: 
	if decorations_node:
		decorations_node.visible = not enabled
	
	var mat := shader_bg.material as ShaderMaterial if shader_bg else null 
	if mat == null:
		return 
	
	if enabled:
		# Soft and still background (no grid lines, pulsing, or scrolling)
		mat.set_shader_parameter("scroll_speed", 0.0)
		mat.set_shader_parameter("line_color", Color(0.0, 0.0, 0.0, 0.0))
		mat.set_shader_parameter("pulse_color", Color(0.0, 0.0, 0.0, 0.0))
		if not AccessibilitySettings.high_contrast:
			mat.set_shader_parameter("bg_tint", Color.html("254952")) # Soft, muted slate-teal		
	
	else: 
		# Restore animated background only if High Contrast isn't keeping it dark
		if AccessibilitySettings.high_contrast:
			mat.set_shader_parameter("bg_tint", Color(0.02, 0.02, 0.03, 1.0 ))
			mat.set_shader_parameter("line_color", Color(1.0, 1.0, 1.0, 0.05))
			mat.set_shader_parameter("pulse_color", Color(0.0, 0.0, 0.0, 0.0))
			mat.set_shader_parameter("scroll_speed", 0.0)
		
		else: 
			mat.set_shader_parameter("bg_tint", Color.html("002829"))
			mat.set_shader_parameter("line_color", Color.html("2ec7f529"))
			mat.set_shader_parameter("pulse_color", Color.html("61e0ff40"))	
			mat.set_shader_parameter("scroll_speed", 14.0)
					
			
		
func _on_high_contrast_toggled(enabled: bool) -> void:
	var mat := shader_bg.material as ShaderMaterial if shader_bg else null 
	
	if enabled: 
		# Sharpen contrast of maze and player
		if tile_map_layer: 
			tile_map_layer.modulate = Color(1.15, 1.15, 1.5, 1.0)
			if player:
				player.modulate = Color.WHITE
				if player.has_method("set_high_contrast"):
					player.set_high_contrast(true)
				
				# Soften background to help distinguish maze and player
				if mat != null:
					var declutter := AccessibilitySettings.declutter_mode
					mat.set_shader_parameter("bg_tint", Color(0.02, 0.02, 0.03, 1.0 ))
					mat.set_shader_parameter("scroll_speed", 0.0 if declutter else 14.0)
					mat.set_shader_parameter("line_color", Color(1.0, 1.0, 1.0, 0.05))
					mat.set_shader_parameter("pulse_color", Color(0.0, 0.0, 0.0, 0.0))
	else:
			# Return to normal display 
			if tile_map_layer:
					tile_map_layer.modulate = Color.WHITE
			if player: 
					player.modulate = Color.WHITE
					if player.has_method("set_high_contrast"):
						player.set_high_contrast(false)
				
			if mat != null:
				if AccessibilitySettings.declutter_mode:
						# Return to declutter mode
						mat.set_shader_parameter("bg_tint", Color.html("254952"))
						mat.set_shader_parameter("line_color", Color(0.0, 0.0, 0.0, 0.0))
						mat.set_shader_parameter("pulse_color", Color(0.0, 0.0, 0.0, 0.0))
						mat.set_shader_parameter("scroll_speed", 0.0)
				else:	
						mat.set_shader_parameter("bg_tint", Color.html("002829"))
						mat.set_shader_parameter("line_color", Color.html("2ec7f529"))
						mat.set_shader_parameter("pulse_color", Color.html("61e0ff40"))
						mat.set_shader_parameter("scroll_speed", 14.0)
						
						
		
	
