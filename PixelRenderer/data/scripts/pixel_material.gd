extends Node
# Connects the effect controls to the pixel art shader, and saves them as settings and presets.
# To add a setting: add its default to DEFAULT_VALUES, its control to _controls, and a uniform
# of the same name to PixelArt.gdshader (or list the name in UNIFORM_NAMES if it differs).

const PIXEL_MATERIAL = preload("res://PixelRenderer/data/materials/PixelMaterial.tres")
const CONFIG_FILE_PATH = "user://material_config.cfg"
const PRESETS_FILE_PATH = "user://material_presets.cfg"
const CUSTOM_COLORS_FILE_PATH = "user://custom_colors.cfg"

const PALETTE_SIZE = 8

const DEFAULT_VALUES = {
	"target_x_pixel_count": 256,
	"target_y_pixel_count": 256,
	"color_steps": 8,
	"edge_strength": 0.5,
	"sharpness": 1.0,
	"hue_shift": 0.0,
	"saturation": 1.0,
	"value": 1.0,
	"contrast": 1.0,
	"gamma": 1.0,
	"brightness": 0.0,
	"outline": 0.0,
	"outline_color": Color(0.0, 0.0, 0.0, 1.0),
	"use_palette": true,
	# SLso8 palette
	"palette_color_1": Color(0.051, 0.169, 0.271, 1.0),  # #0d2b45
	"palette_color_2": Color(0.125, 0.235, 0.337, 1.0),  # #203c56
	"palette_color_3": Color(0.329, 0.306, 0.408, 1.0),  # #544e68
	"palette_color_4": Color(0.553, 0.412, 0.478, 1.0),  # #8d697a
	"palette_color_5": Color(0.816, 0.506, 0.349, 1.0),  # #d08159
	"palette_color_6": Color(1.0, 0.667, 0.369, 1.0),    # #ffaa5e
	"palette_color_7": Color(1.0, 0.831, 0.639, 1.0),    # #ffd4a3
	"palette_color_8": Color(1.0, 0.925, 0.839, 1.0),    # #ffecd6
	"dither_amount": 0.5,
	"dither_blend": 1.0,
	"dither_threshold": 0.5,
	"shadow_sensitivity": 1.0,
	"dot_size": 1.0,
	"dither_color": Color(0.0, 0.0, 0.0, 1.0)
}

# Settings whose shader uniform has a different name
const UNIFORM_NAMES = {
	"value": "value_brightness",
	"outline": "outline_thickness",
}

# The control that edits each setting
@onready var _controls: Dictionary = {
	"target_x_pixel_count": %ResolutionX,
	"target_y_pixel_count": %ResolutionY,
	"color_steps": %ColorStepsSpin,
	"edge_strength": %EdgeStrengthSlider,
	"sharpness": %SharpnessSlider,
	"hue_shift": %HueShiftSlider,
	"saturation": %SaturationSlider,
	"value": %ValueSlider,
	"contrast": %ContrastSlider,
	"gamma": %GammaSlider,
	"brightness": %BrightnessSlider,
	"outline": %OutlineSpinBox,
	"outline_color": %OutlineColorPicker,
	"use_palette": %UsePaletteCheckButton,
	"palette_color_1": %UsePaletteColor1,
	"palette_color_2": %UsePaletteColor2,
	"palette_color_3": %UsePaletteColor3,
	"palette_color_4": %UsePaletteColor4,
	"palette_color_5": %UsePaletteColor5,
	"palette_color_6": %UsePaletteColor6,
	"palette_color_7": %UsePaletteColor7,
	"palette_color_8": %UsePaletteColor8,
	"dither_amount": %DitherAmountSlider,
	"dither_blend": %DitherBlendSlider,
	"dither_threshold": %DitherThresholdSlider,
	"shadow_sensitivity": %DitherSensitivitySlider,
	"dot_size": %DitherDotSizeSpin,
	"dither_color": %DitherDotColor,
}

@onready var use_palette_check_box: CheckButton = %UsePaletteCheckButton
@onready var reset_material_button: Button = %ResetMaterialButton

@onready var preset_option_button: OptionButton = %PresetOptionButton
@onready var search_text_line_edit: LineEdit = %SearchTextLineEdit
@onready var save_preset_button: Button = %SavePresetButton
@onready var delete_preset_button: Button = %DeletePresetButton

@onready var color_preset_option_button: OptionButton = %ColorPresetOptionButton
@onready var sample_colors_button: Button = %SampleColorsButton

@onready var sub_viewport: SubViewport = %SubViewport
@onready var console: HBoxContainer = %ConsoleContainer

var builtin_presets: Dictionary = BuiltinPresets.get_all_presets()
var all_presets: Dictionary = {}
var filtered_presets: Array[String] = []
var current_preset_name: String = "Default"

var all_color_presets: Dictionary = BuiltinColorPresets.get_all_color_presets()
var sorted_color_presets: Array[String] = []
var current_color_preset_name: String = "Custom"

# True while several controls are set at once, so that each one does not save on its own
var is_loading: bool = false

func _ready():
	var has_saved_settings = _load_settings()
	
	_load_presets()
	_update_preset_list()
	
	_load_custom_colors()
	if not all_color_presets.has(current_color_preset_name):
		current_color_preset_name = "Custom"
	_update_color_preset_list()
	
	_connect_signals()
	
	if has_saved_settings:
		_apply_all_values()
	else:
		_select_preset("Default")
		_select_color_preset("Custom")

func _connect_signals():
	for key in _controls:
		var control = _controls[key]
		var changed: Signal
		if control is ColorPickerButton:
			changed = control.color_changed
		elif control is CheckButton:
			changed = control.toggled
		else:
			changed = control.value_changed
		changed.connect(func(_value): _on_control_changed(key))
	
	reset_material_button.pressed.connect(_on_reset_material_pressed)
	
	preset_option_button.item_selected.connect(_on_preset_selected)
	search_text_line_edit.text_changed.connect(_on_search_text_changed)
	save_preset_button.pressed.connect(_on_save_preset_pressed)
	delete_preset_button.pressed.connect(_on_delete_preset_pressed)
	
	color_preset_option_button.item_selected.connect(_on_color_preset_selected)
	sample_colors_button.pressed.connect(sample_colors_from_render)

# --- Values: controls <-> shader ---

func _get_value(key: String) -> Variant:
	var control = _controls[key]
	if control is ColorPickerButton:
		return control.color
	if control is CheckButton:
		return control.button_pressed
	# Whole number settings are integers in the shader
	return int(control.value) if DEFAULT_VALUES[key] is int else control.value

func _set_value(key: String, value: Variant):
	var control = _controls[key]
	if control is ColorPickerButton:
		control.color = value
	elif control is CheckButton:
		control.button_pressed = value
	else:
		control.value = value

func _get_all_values() -> Dictionary:
	var values = {}
	for key in _controls:
		values[key] = _get_value(key)
	return values

# Set every control from a dictionary, using the default for any missing setting
func _set_all_values(values: Dictionary):
	is_loading = true
	for key in _controls:
		_set_value(key, values.get(key, DEFAULT_VALUES[key]))
	is_loading = false
	_apply_all_values()

func _apply_value(key: String):
	PIXEL_MATERIAL.set_shader_parameter(UNIFORM_NAMES.get(key, key), _get_value(key))

func _apply_all_values():
	for key in _controls:
		_apply_value(key)

func _on_control_changed(key: String):
	_apply_value(key)
	if is_loading:
		return
	if key.begins_with("palette_color_"):
		# Editing a color turns the current palette into the custom one
		_switch_to_custom_colors()
	_save_settings()

func _on_reset_material_pressed():
	current_color_preset_name = "Custom"
	_update_color_preset_selection()
	_set_all_values(DEFAULT_VALUES)
	_save_settings()
	console._update("Material parameters reset to default values")

# --- Settings, restored on the next launch ---

func _load_settings() -> bool:
	var config = ConfigFile.new()
	if config.load(CONFIG_FILE_PATH) != OK:
		return false
	
	var values = {}
	for key in DEFAULT_VALUES:
		values[key] = config.get_value("material", key, DEFAULT_VALUES[key])
	_set_all_values(values)
	current_preset_name = config.get_value("material", "current_preset", "Default")
	current_color_preset_name = config.get_value("material", "current_color_preset", "Custom")
	return true

func _save_settings():
	if CommandLine.is_active():
		return
	var config = ConfigFile.new()
	var values = _get_all_values()
	for key in values:
		config.set_value("material", key, values[key])
	config.set_value("material", "current_preset", current_preset_name)
	config.set_value("material", "current_color_preset", current_color_preset_name)
	config.save(CONFIG_FILE_PATH)

# --- Presets ---

func _load_presets():
	all_presets = builtin_presets.duplicate(true)
	
	var config = ConfigFile.new()
	if config.load(PRESETS_FILE_PATH) == OK:
		for preset_name in config.get_sections():
			var preset_data = {}
			for key in DEFAULT_VALUES:
				preset_data[key] = config.get_value(preset_name, key, DEFAULT_VALUES[key])
			all_presets[preset_name] = preset_data
	
	console._update("Loaded " + str(all_presets.size()) + " presets")

func _save_presets():
	var config = ConfigFile.new()
	for preset_name in all_presets:
		if not builtin_presets.has(preset_name):
			for key in all_presets[preset_name]:
				config.set_value(preset_name, key, all_presets[preset_name][key])
	config.save(PRESETS_FILE_PATH)

func _update_preset_list():
	var search_text = search_text_line_edit.text.to_lower()
	filtered_presets.clear()
	for preset_name in all_presets:
		if search_text.is_empty() or preset_name.to_lower().contains(search_text):
			filtered_presets.append(preset_name)
	filtered_presets.sort_custom(_compare_presets)
	
	preset_option_button.clear()
	for preset_name in filtered_presets:
		preset_option_button.add_item("★ " + preset_name if builtin_presets.has(preset_name) else preset_name)
	_update_preset_selection()

func _update_preset_selection():
	var index = filtered_presets.find(current_preset_name)
	if index >= 0:
		preset_option_button.selected = index

# Built-in presets first, then alphabetically
func _compare_presets(a: String, b: String) -> bool:
	if builtin_presets.has(a) != builtin_presets.has(b):
		return builtin_presets.has(a)
	return a < b

func _select_preset(preset_name: String):
	if not all_presets.has(preset_name):
		return
	
	current_preset_name = preset_name
	_update_preset_selection()
	_set_all_values(all_presets[preset_name])
	
	# The preset brings its own palette colors
	if current_color_preset_name != "Custom":
		_switch_to_custom_colors()
	
	_save_settings()
	console._update("Loaded preset: " + preset_name)

func _generate_preset_name() -> String:
	var counter = 1
	while all_presets.has("Preset " + str(counter)):
		counter += 1
	return "Preset " + str(counter)

func _on_preset_selected(index: int):
	if index >= 0 and index < filtered_presets.size():
		_select_preset(filtered_presets[index])

func _on_search_text_changed(_new_text: String):
	_update_preset_list()

func _on_save_preset_pressed():
	var preset_name = search_text_line_edit.text.strip_edges()
	if preset_name.is_empty():
		preset_name = _generate_preset_name()
		search_text_line_edit.text = preset_name
	
	if builtin_presets.has(preset_name):
		console._update("Cannot overwrite built-in preset: " + preset_name)
		return
	
	all_presets[preset_name] = _get_all_values()
	current_preset_name = preset_name
	_save_presets()
	_save_settings()
	_update_preset_list()
	console._update("Saved preset: " + preset_name)

func _on_delete_preset_pressed():
	var index = preset_option_button.selected
	if index < 0 or index >= filtered_presets.size():
		return
	
	var preset_name = filtered_presets[index]
	if builtin_presets.has(preset_name):
		console._update("Cannot delete built-in preset: " + preset_name)
		return
	
	all_presets.erase(preset_name)
	_save_presets()
	_update_preset_list()
	if current_preset_name == preset_name:
		_select_preset("Default")
	console._update("Deleted preset: " + preset_name)

# --- Color presets (palettes) ---

func _palette_key(index: int) -> String:
	return "palette_color_" + str(index + 1)

func _load_custom_colors():
	var config = ConfigFile.new()
	if config.load(CUSTOM_COLORS_FILE_PATH) != OK:
		return
	var custom_colors = {}
	for i in PALETTE_SIZE:
		var key = _palette_key(i)
		custom_colors[key] = config.get_value("custom", key, DEFAULT_VALUES[key])
	all_color_presets["Custom"] = custom_colors

# Store the current palette colors as the "Custom" color preset and select it
func _switch_to_custom_colors():
	var config = ConfigFile.new()
	var custom_colors = {}
	for i in PALETTE_SIZE:
		var key = _palette_key(i)
		custom_colors[key] = _get_value(key)
		config.set_value("custom", key, custom_colors[key])
	all_color_presets["Custom"] = custom_colors
	if not CommandLine.is_active():
		config.save(CUSTOM_COLORS_FILE_PATH)
	
	current_color_preset_name = "Custom"
	_update_color_preset_selection()

func _update_color_preset_list():
	sorted_color_presets.assign(all_color_presets.keys())
	# "Custom" first, then alphabetically
	sorted_color_presets.sort_custom(func(a, b): return a < b if (a == "Custom") == (b == "Custom") else a == "Custom")
	
	color_preset_option_button.clear()
	for preset_name in sorted_color_presets:
		color_preset_option_button.add_item(preset_name)
	_update_color_preset_selection()

func _update_color_preset_selection():
	var index = sorted_color_presets.find(current_color_preset_name)
	if index >= 0:
		color_preset_option_button.selected = index

func _select_color_preset(preset_name: String):
	if not all_color_presets.has(preset_name):
		return
	
	current_color_preset_name = preset_name
	_update_color_preset_selection()
	
	is_loading = true
	for i in PALETTE_SIZE:
		var key = _palette_key(i)
		_set_value(key, all_color_presets[preset_name].get(key, DEFAULT_VALUES[key]))
	use_palette_check_box.button_pressed = true
	is_loading = false
	
	_apply_all_values()
	_save_settings()
	console._update("Loaded color preset: " + preset_name)

func _on_color_preset_selected(index: int):
	if index >= 0 and index < sorted_color_presets.size():
		_select_color_preset(sorted_color_presets[index])

# --- Color sampling ---

# Use the most common colors of the current render as the custom palette
func sample_colors_from_render():
	var image = sub_viewport.get_texture().get_image()
	if not image:
		console._update("ERROR: Could not get image from SubViewport texture")
		return
	
	var colors = _sample_dominant_colors(image, PALETTE_SIZE)
	if colors.size() < PALETTE_SIZE:
		console._update("Only found " + str(colors.size()) + " colors, filling the rest with defaults")
		for i in range(colors.size(), PALETTE_SIZE):
			colors.append(DEFAULT_VALUES[_palette_key(i)])
	
	is_loading = true
	for i in PALETTE_SIZE:
		_set_value(_palette_key(i), colors[i])
	use_palette_check_box.button_pressed = true
	is_loading = false
	
	_apply_all_values()
	_switch_to_custom_colors()
	_save_settings()
	console._update("Applied sampled colors to custom palette")

func _sample_dominant_colors(image: Image, num_colors: int) -> Array[Color]:
	# Sample every nth pixel to keep this fast
	var step = maxi(1, int(sqrt(image.get_width() * image.get_height()) / 100))
	var counts: Dictionary = {}
	
	for y in range(0, image.get_height(), step):
		for x in range(0, image.get_width(), step):
			var pixel = image.get_pixel(x, y)
			if pixel.a < 0.1:
				continue
			# Group similar colors together
			var grouped = Color(
				round(pixel.r * 16) / 16.0,
				round(pixel.g * 16) / 16.0,
				round(pixel.b * 16) / 16.0
			)
			counts[grouped] = counts.get(grouped, 0) + 1
	
	var by_frequency = counts.keys()
	by_frequency.sort_custom(func(a, b): return counts[a] > counts[b])
	
	var dominant_colors: Array[Color] = []
	dominant_colors.assign(by_frequency.slice(0, num_colors))
	return dominant_colors
