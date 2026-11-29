extends Node2D

# Scene node references
@onready var decorations_node: Node2D = $Decorations
@onready var tile_map_layer: TileMapLayer = $TileMapLayer
@onready var player: CharacterBody2D = $Player

# Maze grid dimensions with odd numbers to ensure walls surround outer edges
const ROWS: int = 25
const COLS: int = 25

# TileSet atlas coordinates for wall and path tiles
const WALL: Vector2i = Vector2i(0,0)
const PATH: Vector2i = Vector2i(1,0)

# Temporary pixel size for a single file
const TILE_SIZE: int = 64

# 2D array representing maze layout (1: wall, 0: path)
var maze: Array = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	# Initialize random seed so each run generates a unique maze
	rng.randomize()
	
	# Listen for accessibility changes made during the game or from the menu
	_connect_accesibility_signals()
	
	# Build and draw the maze, then position the player
	reset_maze()
	generate_maze()
	render_maze()
	_place_player_at_start()
	
	# Apply the accesibility setting already toggled in the main menu
	_apply_initial_accesibility()
	
func _connect_accesibility_signals() -> void:
	# Connect signals safely (avoid duplicate connections)
	if not AccessibilitySettings.declutter_toggled.is_connected(_on_declutter_toggled):
		AccessibilitySettings.declutter_toggled.connect(_on_declutter_toggled)
	if not AccessibilitySettings.high_contrast_toggled.is_connected(_on_high_contrast_toggled):
		AccessibilitySettings.high_contrast_toggned_connect(_on_high_contrast_toggled)
	
func _apply_initial_accesibility() -> void: 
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
	# Recursive backtracker to carve guaranteed solvable paths
	var stack: Array[Vector2i] = []
	var start := Vector2i(1,1)
	
	# Mark starting cell as a path and push to stack
	maze[start.y][start.x] = 0 
	stack.append(start)
	
	# Step by two cells at a time so walls remain between corridors
	var directions: Array[Vector2i] = [
		Vector2i(0, -2), # Up 
		Vector2i(2, 0), # Right 
		Vector2i(0, 2), # Down 
		Vector2i(-2, 0) # Left 
		
	]
	
	while not stack.is_empty(): 
		var current: Vector2i = stack.back()
		var neighbors: Array[Vector2i] = []
		
		# Find all unvisited neighbor-cells within maze bounds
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

func render_maze() -> void: 
	# Clear existing tiles and populate TileMapLayer based on the maze array
	tile_map_layer.clear()
	for r in range(ROWS):
		for c in range(COLS):
			var atlas_coords := WALL if maze[r][c] == 1 else PATH 
			tile_map_layer.set_cell(Vector2i(c, r), 0, atlas_coords)

func _place_player_at_start() -> void: 
	# Center the player inside the starting corridor cell (1, 1)
	if player: 
		player.position = Vector2(1.5 * TILE_SIZE, 1.5 * TILE_SIZE)

func _on_declutter_toggled(enabled: bool) -> void: 
	# Hide non-essential visual props to reduce cogntive load/visual noise
	if decorations_node: 
		decorations_node.visible = not enabled
		
func _on_high_contrast_toggled(enabled: bool) -> void:
	# Increase contrast on the maze tiles to improve visibility
	if tile_map_layer: 
		tile_map_layer.modulate = Color(1.35, 1.35, 1.35, 1.0) if enabled else Color(1.0, 1.0, 1.0, 1.0)
		
			
				
				
									
				
		
		
	
	
	
