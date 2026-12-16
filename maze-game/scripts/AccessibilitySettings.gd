extends Node

## Global accessibility state and change signals shared across scenes.

# Signals emmited whenever an accessibility setting changes
signal high_contrast_toggled(enabled: bool)
signal declutter_toggled(enabled: bool)
signal game_speed_changed(speed: float)
signal auto_walk_toggled(enabled: bool)

## Increases visual contrast across menu, level elements and backgrounds.
var high_contrast: bool = false:
	set(value):
		high_contrast = value
		high_contrast_toggled.emit(high_contrast)
		
## Simplifies visuals by hiding decorations and pausing background motion.
var declutter_mode : bool = false:
	set(value):
		declutter_mode = value
		declutter_toggled.emit(declutter_mode)
		
## Scales global simulation speed via Engine.time_scale.
var game_speed: float = 1.0:
	set(value):
		game_speed = value
		Engine.time_scale = game_speed
		game_speed_changed.emit(game_speed)

## Enables or disables automatic movement assistance for the player.
var auto_walk: bool = false:
	set(value):
		# Ignore duplicate assignments to avoid unnecessary signal emissions.
		if auto_walk == value:
			return 
		auto_walk = value
		auto_walk_toggled.emit(auto_walk)	
				
		
		
					
		
