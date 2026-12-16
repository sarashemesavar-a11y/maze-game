extends Control

## Main page/menu controller handling title intro playback, accessibility controls, 
## speed/auto-walk configuration, and scene transitions.

@onready var high_contrast_check: CheckButton = $CenterContainer/PanelContainer/VBoxContainer/HighContrastCheck
@onready var declutter_check: CheckButton = $CenterContainer/PanelContainer/VBoxContainer/DeclutterCheck
@onready var auto_walk_check: CheckButton = $CenterContainer/PanelContainer/VBoxContainer/AutoWalkCheck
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
var _default_panel_style: StyleBox

func _ready() -> void:
	# Cache the initial panel style so High Contrast can restore it cleanly 
	if panel_container:
		_default_panel_style = panel_container.get_theme_stylebox("panel")
	
	# Sync UI controls with current global accessibility state
	high_contrast_check.button_pressed = AccessibilitySettings.high_contrast
	declutter_check.button_pressed = AccessibilitySettings.declutter_mode
	auto_walk_check.button_pressed = AccessibilitySettings.auto_walk
	speed_slider.value = AccessibilitySettings.game_speed
	_update_speed_label(AccessibilitySettings.game_speed)
	
	# Connect UI control signals without duplicating bindings
	if not high_contrast_check.toggled.is_connected(_on_high_contrast_check_toggled):
		high_contrast_check.toggled.connect(_on_high_contrast_check_toggled)
	if not declutter_check.toggled.is_connected(_on_declutter_check_toggled):
		declutter_check.toggled.connect(_on_declutter_check_toggled)
	if not auto_walk_check.toggled.is_connected(_on_auto_walk_check_toggled):
		auto_walk_check.toggled.connect(_on_auto_walk_check_toggled)
	if not speed_slider.value_changed.is_connected(_on_speed_slider_value_changed):
		speed_slider.value_changed.connect(_on_speed_slider_value_changed)
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)
	if not exit_button.pressed.is_connected(_on_exit_button_pressed):
		exit_button.pressed.connect(_on_exit_button_pressed)
	
	# Listen for external updates to accessibility settings
	if AccessibilitySettings.has_signal("high_contrast_toggled") and not AccessibilitySettings.high_contrast_toggled.is_connected(_on_high_contrast_setting_changed):
		AccessibilitySettings.high_contrast_toggled.connect(_on_high_contrast_setting_changed)
	if AccessibilitySettings.has_signal("declutter_toggled") and not AccessibilitySettings.declutter_toggled.is_connected(_on_declutter_setting_changed):
		AccessibilitySettings.declutter_toggled.connect(_on_declutter_setting_changed)
	
	# Apply active styles immediately, then either skip or play the intro
	_apply_menu_accessibility()
	if AccessibilitySettings.declutter_mode:
		_finish_intro_immediately()
	else: 
		# Wait two frames so layout sizes settle before animating the title
		await get_tree().process_frame
		await get_tree().process_frame
		_play_title_intro()
				 		
	
func _play_title_intro() -> void: 
	center_container.visible = false 
	intro_overlay.visible = true 
	intro_overlay.modulate.a = 0.0 
	
	await get_tree().process_frame
	if _intro_finished or not is_inside_tree():
		return 
	
	intro_title_label.top_level = false
	intro_title_label.scale = Vector2.ONE
	intro_title_label.modulate.a = 0.0 
	
	var t := create_tween()
	if t == null:
		_transition_to_menu()
		return 
	t.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_intro_tween = t	
	
	# 1. Fade in the centered title
	t.tween_property(intro_overlay, "modulate:a", 1.0, 0.60)
	t.parallel().tween_property(intro_title_label, "modulate:a", 1.0, 0.65)
	
	# 2. Hold briefly so the title reads clearly
	t.tween_interval(0.7)
	
	# 3. Glide the title upward while fading out, then reveal the menu
	t.tween_callback(_start_title_glide_up)
	t.tween_interval(0.45)
	t.tween_callback(_transition_to_menu)
	
func _start_title_glide_up() -> void:
	if _intro_finished or not is_inside_tree(): 
		return
	
	var start_y := intro_title_label.position.y
	_glide_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_glide_tween.tween_property(intro_title_label, "position:y", start_y - 110.0, 0.45)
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
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	if _glide_tween and _glide_tween.is_valid():
		_glide_tween.kill()
			
	intro_overlay.visible = false 
	intro_title_label.top_level = false
	intro_title_label.scale = Vector2.ONE
	intro_title_label.modulate.a = 1.0 
	
	center_container.visible = true
	_reset_menu_visibility()
	if start_button:
		start_button.grab_focus()
	
func _reset_menu_visibility() -> void: 
	if panel_container: 
		panel_container.modulate.a = 1.0
		panel_container.self_modulate.a = 1.0 
		panel_container.scale = Vector2.ONE
	if vbox:
		for child in vbox.get_children(): 
			if child is CanvasItem: 
				child.modulate.a = 1.0
				if child is Control: 
					child.scale = Vector2.ONE	
		
func _on_high_contrast_check_toggled(toggled_on : bool) -> void:
	AccessibilitySettings.high_contrast = toggled_on
	_apply_menu_accessibility()
	
func _on_declutter_check_toggled(toggled_on: bool) -> void:
	AccessibilitySettings.declutter_mode = toggled_on
	_apply_menu_accessibility()
	
func _on_high_contrast_setting_changed(enabled: bool) -> void:
	if high_contrast_check and high_contrast_check.button_pressed != enabled:
		high_contrast_check.set_block_signals(true)
		high_contrast_check.button_pressed = enabled
		high_contrast_check.set_block_signals(false)
	_apply_menu_accessibility()

func _on_declutter_setting_changed(enabled: bool) -> void:
	if declutter_check and declutter_check.button_pressed != enabled:
		declutter_check.set_block_signals(true)
		declutter_check.button_pressed = enabled
		declutter_check.set_block_signals(false)
	_apply_menu_accessibility()

func _apply_menu_accessibility() -> void:
	var hc := AccessibilitySettings.high_contrast
	var dc := AccessibilitySettings.declutter_mode
	
	# 1. Background shader and motion state
	if animated_bg: 
		animated_bg.visible =  true
		var bg_mat := animated_bg.material as ShaderMaterial 
		if bg_mat != null:
			if hc: 
				bg_mat.set_shader_parameter("bg_tint", Color(0.02, 0.02, 0.03, 1.0))
				bg_mat.set_shader_parameter("scroll_speed", 0.0 if dc else 14.0)
				bg_mat.set_shader_parameter("pulse_color", Color(0.0, 0.0, 0.0, 0.0))
				bg_mat.set_shader_parameter("line_color", Color(0.0, 0.0, 0.0, 0.0) if dc else Color(1.0, 1.0, 1.0, 0.05))
			elif dc:
				bg_mat.set_shader_parameter("bg_tint", Color.html("254952"))
				bg_mat.set_shader_parameter("scroll_speed", 0.0)
				bg_mat.set_shader_parameter("line_color", Color(0.0, 0.0, 0.0, 0.0))
				bg_mat.set_shader_parameter("pulse_color", Color(0.0, 0.0, 0.0, 0.0))
			else:
				bg_mat.set_shader_parameter("bg_tint", Color.html("002829"))
				bg_mat.set_shader_parameter("scroll_speed", 14.0)
				bg_mat.set_shader_parameter("line_color", Color.html("2ec7f529"))
				bg_mat.set_shader_parameter("pulse_color", Color.html("61e0ff40"))
	
	# 2. Panel styling: default or high-contrast override
	if panel_container: 
		if hc: 
			var hc_style := StyleBoxFlat.new()
			hc_style.bg_color = Color(0.03, 0.03, 0.05, 0.96)
			hc_style.border_color = Color(1.0, 0.92, 0.25, 1.0)
			hc_style.set_border_width_all(3)
			hc_style.set_corner_radius_all(10)
			hc_style.set_content_margin_all(24)
			panel_container.add_theme_stylebox_override("panel", hc_style)
		else: 
			if _default_panel_style is StyleBoxFlat: 
				var base_style := _default_panel_style.duplicate() as StyleBoxFlat
				base_style.bg_color = Color.html("0e4347")
				base_style.border_color = Color.html("4cc9f0")
				panel_container.add_theme_stylebox_override("panel", base_style)
			else: 
				panel_container.remove_theme_stylebox_override("panel")
			panel_container.self_modulate = Color.WHITE
	
	# 3. Match primary action buttons to the active contrast theme
	for btn in [start_button, exit_button]: 
		if btn: 
			var btn_style := StyleBoxFlat.new()
			if hc: 
				btn_style.bg_color = Color(0.08, 0.08, 0.12, 1.0)
				btn_style.border_color = Color(1.0, 0.92, 0.25, 1.0)
				btn_style.set_border_width_all(2)
			
			else:
				btn_style.bg_color = Color.html("155b61")
				btn_style.border_color = Color.html("4cc9f0")
				btn_style.set_border_width_all(1)
			btn_style.set_corner_radius_all(6)
			btn.add_theme_stylebox_override("normal", btn_style)
			
			var hover_style := btn_style.duplicate() as StyleBoxFlat
			hover_style.bg_color = Color.html("1d767e") if not hc else Color(0.16, 0.16, 0.22, 1.0)
			btn.add_theme_stylebox_override("hover", hover_style)
			btn.add_theme_stylebox_override("pressed", hover_style)
			
	# 4. Keep child modulate consistent across menu items
	var text_tint := Color(1.0, 1.0, 1.0, 1.0) if hc else Color.WHITE
	if vbox: 
		for child in vbox.get_children():
			if child is CanvasItem: 
				child.modulate = text_tint			
				 
func _on_auto_walk_check_toggled(toggled_on: bool) -> void:
	AccessibilitySettings.auto_walk = toggled_on		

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
	
	# Fade panel surface seperately from children so rows cascade from top to bottom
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
