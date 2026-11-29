extends Node2D

@onready var decorations_node: Node2D = $Decorations
@onready var tileMapLayer = $TileMapLayer

const ROWS = 25
const COLS = 25
const WALL = Vector2i(0,0)
const PATH = Vector2i(1,0)

var maze = []


func _ready() -> void:
	reset_maze()
	generate_maze()
	
func reset_maze():
	maze = []
	for r in range(ROWS):
		var row = []
		for c in range(COLS):
			row.append(1)
		maze.append(row)
	print(maze)
			
func generate_maze():
	pass
		
	# Connect signal from autoload 
	AccessibilitySettings.declutter_toggled.connect(_on_declutter_toggled)
	
	# Apply initial setting 
	_on_declutter_toggled(AccessibilitySettings.declutter_mode)
	
func _on_declutter_toggled(enabled: bool) -> void:
	if decorations_node:
		decorations_node.visible = !enabled	
	
