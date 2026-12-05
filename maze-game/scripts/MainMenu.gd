extends Control

@onready var high_contrast_check: CheckButton = $CenterContainer/PanelContainer/VBoxContainer/HighContrastCheck
@onready var declutter_check: CheckButton = $CenterContainer/PanelContainer/VBoxContainer/DeclutterCheck
@onready var one_button_check: CheckButton = $CenterContainer/PanelContainer/VBoxContainer/OneButtonCheck
@onready var speed_slider: HSlider = $CenterContainer/PanelContainer/VBoxContainer/SpeedSlider
@onready var speed_value_label: Label = $CenterContainer/PanelContainer/VBoxContainer/HBoxContainer/SpeedValueLabel
@onready var start_button: Button = $CenterContainer/PanelContainer/VBoxContainer/StartButton
@onready var exit_button: Button = $CenterContainer/PanelContainer/VBoxContainer/ExitButton
@onready var animated_bg: ColorRect = $AnimatedBG
@onready var center_container: CenterContainer = $CenterContainer
@onready var panel_container: PanelContainer = $CenterContainer/PanelContainer
@onready var vbox: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer

@onready var intro_overlay: CenterContainer = $IntroOverlay
@onready var intro_title_label: Label = $IntroOverlay/IntroTitleLabel

var _intro_tween: Tween 
var _glide_tween: Tween
var _menu_tween: Tween
var _intro_finished := false

func _ready() -> void:
	
	# Initialize UI toggles with Accessibility settings
	high_contrast_check.button_pressed = AccessibilitySettings.high_contrast
	declutter_check.button_pressed = AccessibilitySettings.declutter_mode
	one_button_check.button_pressed = AccessibilitySettings.one_button_mode
	speed_slider.value = AccessibilitySettings.game_speed
	_update_speed_label(AccessibilitySettings.game_speed)
	
	# Connect signals safely 
	if not high_contrast_check.toggled.is_connected(_on_high_contrast_check_toggled):
		high_contrast_check.toggled.connect(_on_high_contrast_check_toggled)
	if not declutter_check.toggled.is_connected(_on_declutter_check_toggled):
		declutter_check.toggled.is_connected(_on_declutter_check_toggled)
	if not one_button_check.toggled.is_connected(_on_one_button_check_toggled):
		one_button_check.toggled.connect(_on_one_button_check_toggled)
	if not speed_slider.value_changed.is_connected(_on_speed_slider_value_changed):
		speed_slider.value_changed.connect(_on_speed_slider_value_changed)
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)
	if not exit_button.pressed.is_connected(_on_exit_button_pressed):
		exit_button.pressed.connect(_on_exit_button_pressed)	
		
	var reduce_motion := AccessibilitySettings.declutter_mode
	_apply_motion_preference(reduce_motion)
	
	if reduce_motion:
		_finish_intro_immediately()
	else:
		_play_title_intro()	

func _unhandled_input(event: InputEvent) -> void: 
	# Allow player to skid the title splash with any button or click
	if not _intro_finished and (event.is_pressed() and not event.is_echo()):
		if _intro_tween and _intro_tween.is_valid():
			_intro_tween.kill()
		if _glide_tween and _glide_tween.is_valid():
			_glide_tween.kill()	
		_transition_to_menu()
		
func _play_title_intro() -> void: 
	center_container.visible = false 
	intro_overlay.visible = true 
	intro_overlay.modulate.a = 0.0 
	
	await get_tree().process_frame
	if _intro_finished or not is_inside_tree():
		return 
	
	# Place title label at exact viewport center 
	intro_title_label.top_level = true
	intro_title_label.modulate.a = 1.0 
	var vp_size := get_viewport_rect().size
	var label_size := intro_title_label.get_combined_minimum_size()	
	intro_title_label.size = label_size
	intro_title_label.global_position = (vp_size - label_size) * 0.5
	intro_title_label.pivot_offset = label_size * 0.5
	intro_title_label.scale = Vector2(0.88, 0.88)
	
	var t := create_tween()
	if t == null:
		_transition_to_menu()
		return 
	t.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_intro_tween = t	
	
	# 1. Display title "MAZE RUNNER" cleanly 
	t.tween_property(intro_overlay, "modulate:a", 1.0, 0.45)
	t.parallel().tween_property(intro_title_label, "scale", Vector2.ONE, 0.65)
	
	# 2. Hold so the title lands
	t.tween_interval(0.75)
	
	# 3. Glide "MAZE RUNNER" up while fading the overlay backdrop, then reveal the menu
	t.tween_callback(_start_title_glide_up)
	t.tween_interval(0.45)
	t.tween_callback(_transition_to_menu)
	
func _start_title_glide_up() -> void:
	if _intro_finished or not is_inside_tree(): 
		return
		 
	var start_pos := intro_title_label.global_position
	intro_title_label.top_level = true 
	intro_title_label.global_position = start_pos 
	
	_glide_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_glide_tween.tween_property(intro_title_label, "global_position:y", start_pos.y - 140.0, 0.45)
	_glide_tween.tween_property(intro_title_label, "modulate:a", 0.0, 0.4)
	_glide_tween.tween_property(intro_overlay, "modulate:a", 0.0, 0.4)
	
func _transition_to_menu() -> void: 
	if _intro_finished: 
		return
	_intro_finished = true 
	
	intro_overlay.visible = false
	intro_title_label.top_level = false 
	intro_title_label.scale = Vector2.ONE
	intro_title_label.modulate.a = 1.0 
	
	center_container.visible = true 
	await _play_entrance_animation()
	if is_inside_tree() and start_button:
		start_button.grab_focus()
		 			
func _finish_intro_immediately() -> void: 
	_intro_finished = true
	intro_overlay.visible = false 
	intro_title_label.top_level = false
	intro_title_label.scale = Vector2.ONE
	intro_title_label.modulate.a = 1.0 
	
	center_container.visible = true
	_reset_menu_visibility()
	start_button.grab_focus()
	
func _reset_menu_visibility() -> void: 
	if panel_container: 
		panel_container.modulate.a = 1.0 
		panel_container.scale = Vector2.ONE
	if vbox:
		for child in vbox.get_children(): 
			if child is CanvasItem: 
				child.modulate.a = 1.0
				if child is Control: 
					child.scale = Vector2.ONE	
		
func _on_high_contrast_check_toggled(toggled_on : bool) -> void:
	AccessibilitySettings.high_contrast = toggled_on
	
func _on_declutter_check_toggled(toggled_on: bool) -> void:
	AccessibilitySettings.declutter_mode = toggled_on

func _on_one_button_check_toggled(toggled_on: bool) -> void:
	AccessibilitySettings.one_button_mode = toggled_on		

func _on_speed_slider_value_changed(value: float) -> void:
	AccessibilitySettings.game_speed = value
	_update_speed_label(value)			

func _on_start_button_pressed() -> void: 
	get_tree().change_scene_to_file("res://scenes/Level.tscn")

func _on_exit_button_pressed() -> void: 
	get_tree().quit()
	
func _update_speed_label(value: float) -> void:
	speed_value_label.text = "%.1fx" % value
	
func _apply_motion_preference(reduce_motion: bool) -> void:
	if animated_bg:
		animated_bg.visible = not reduce_motion

func _play_entrance_animation() -> void: 
	if not panel_container or not vbox:
		return
		
	if _menu_tween and _menu_tween.is_valid():
		_menu_tween.kill()	
	
	# Keep panel container visible so items cascade cleanly from top to bottom
	panel_container.modulate.a = 1.0
	panel_container.self_modulate.a = 0.0
	
	var visible_items: Array[CanvasItem] = []
	for child in vbox.get_children():
		if child is CanvasItem and child.visible: 
			child.modulate.a = 0.0
			if child is Control: 
				child.scale = Vector2(1.0, 0.6)
			visible_items.append(child)	
			
	await get_tree().process_frame
	if not is_inside_tree():
		return 
	
	for item in visible_items: 
		if item is Control: 
			item.pivot_offset = Vector2(item.size.x * 0.5, 0.0)
					
	_menu_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)		
	_menu_tween.tween_property(panel_container, "self_modulate:a", 1.0, 0.25)

	var step_delay := 0.09
	var item_index := 0
	for item in visible_items:
		var delay := 0.08 + (item_index * step_delay)
		_menu_tween.tween_property(item, "modulate:a", 1.0, 0.24).set_delay(delay)
		if item is Control: 
			_menu_tween.tween_property(item, "scale:y", 1.0, 0.28)
		item_index += 1
	
	await _menu_tween.finished	
