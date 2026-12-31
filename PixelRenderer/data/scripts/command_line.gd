class_name CommandLine
extends Node
# Exports without using the interface, for scripts and batch jobs:
#   godot --path <project folder> -- --export --output=C:/sprites --model=C:/knight.glb
# It fills in the same controls as the interface, so anything not given keeps its saved setting.
# To add an option: describe it in OPTIONS and handle it in _apply_options().

const OPTIONS = {
	"export": "Export, then quit. Needed for all the options below",
	"output": "Folder for the images, created if needed (required)",
	"model": "GLB or GLTF file. Default: the sample skeleton",
	"prefix": "Start of the file names",
	"animation": "Name of the animation. Default: the first one",
	"start": "First frame of the animation, at 30 FPS",
	"end": "Last frame of the animation, at 30 FPS",
	"fps": "Images per second of animation",
	"still": "Export only the start frame instead of the animation",
	"angle": "Turn the model by this many degrees",
	"step": "360 export, with this many degrees between the images",
	"size": "Image size in pixels, such as 64 or 64x96",
	"sheet": "Export one sprite sheet instead of separate images",
	"columns": "Images per row in the sprite sheet, 0 for automatic",
	"mode": "Albedo, Normal, Specular or Toon",
	"preset": "Name of an effect preset",
	"palette": "Name of a color preset, 'sample' to use the model's colors, or 'off'",
	"background": "Background color, such as ff0000. Default: transparent",
	"position": "Position of the model, as x,y,z",
	"rotation": "Rotation of the model in degrees, as x,y,z",
	"zoom": "Scale setting, smaller numbers make the model bigger",
	"help": "Show this list",
}
# Options that are used without a value
const FLAGS = ["export", "still", "sheet", "help"]

@onready var renderer: Node3D = owner

var options: Dictionary = {}
var has_error: bool = false

# True when started from the command line. Settings are not saved then, so that a script
# does not change what the interface shows on the next launch.
static func is_active() -> bool:
	var arguments = OS.get_cmdline_user_args()
	return "--export" in arguments or "--help" in arguments

func _ready():
	if not is_active():
		return
	await renderer.ready
	_parse_options()
	if options.has("help"):
		_print_help()
	elif not has_error:
		await _export()
	get_tree().quit(1 if has_error else 0)

func _fail(message: String):
	has_error = true
	printerr("ERROR: " + message)

func _print_help():
	print("Usage: godot --path <project folder> -- --export --output=<folder> [options]")
	for option in OPTIONS:
		var usage = "--" + option + ("" if option in FLAGS else "=...")
		print("  " + usage.rpad(18) + OPTIONS[option])

func _parse_options():
	for argument in OS.get_cmdline_user_args():
		var option = argument.trim_prefix("--").get_slice("=", 0)
		if not argument.begins_with("--") or not OPTIONS.has(option):
			_fail("Unknown option: " + argument + " (--help lists them all)")
		elif (option in FLAGS) == argument.contains("="):
			_fail("--" + option + (" does not take a value" if option in FLAGS else " needs a value: --" + option + "=..."))
		else:
			options[option] = argument.substr(argument.find("=") + 1)

func _export():
	if options.get("output", "") == "":
		_fail("--output is required")
		return
	var error = DirAccess.make_dir_recursive_absolute(options.output)
	if error != OK:
		_fail("Cannot create the output folder: " + error_string(error))
		return
	renderer._on_directory_selected(options.output)
	
	await _apply_options()
	if has_error:
		return
	
	var models_handler = renderer.get_node("ModelsHandler")
	if options.has("step"):
		models_handler._on_360_export_pressed()
		while models_handler.is_exporting_360:
			await get_tree().process_frame
	else:
		# Not awaited as a signal, because an export that cannot start finishes right away
		renderer.start_export()
		while renderer.is_exporting:
			await get_tree().process_frame
	if renderer.export_failed:
		_fail("The export failed")

func _apply_options():
	var models_spawner = renderer.models_spawner
	var pixel_material = renderer.pixel_material_script
	
	# The model first, because loading it resets the animation controls
	if options.has("model"):
		if not await models_spawner._load_model(options.model, false):
			_fail("Cannot load the model: " + options.model)
			return
	if options.has("animation"):
		if _select_item(models_spawner.animation_selector, "animation"):
			models_spawner._on_animation_selected(models_spawner.animation_selector.selected)
	_set_number("start", models_spawner.start_spin)
	_set_number("end", models_spawner.end_spin)
	_set_number("fps", renderer.fps_spin_box)
	renderer.ignore_fps.button_pressed = options.has("still")
	if options.has("still") and models_spawner.current_animation_player:
		# Hold the start frame, because the preview may be playing
		models_spawner.current_animation_player.seek(models_spawner.start_spin.value / renderer.BASE_FPS, true)
		models_spawner.current_animation_player.pause()
	
	_set_number("angle", %ModelRotationSpinBox)
	_set_number("step", %Step360)
	if options.get("step", "").is_valid_float() and options.step.to_float() == 0.0:
		_fail("--step must be more than 0")
	_set_vector("position", [%XPosSpin, %YPosSpin, %ZPosSpin])
	_set_vector("rotation", [%XRotSpin, %YRotSpin, %ZRotSpin])
	_set_number("zoom", %CameraZoomSpin)
	
	# A preset also sets the size and the palette, so those two come after it
	if options.has("preset"):
		if pixel_material.all_presets.has(options.preset):
			pixel_material._select_preset(options.preset)
		else:
			_fail_with_choices("preset", pixel_material.all_presets.keys())
	if options.has("size"):
		var numbers = options.size.split("x")
		if numbers.size() > 2:
			_fail("--size must look like 64 or 64x96")
		else:
			_set_control("size", numbers[0], renderer.resolution_x)
			_set_control("size", numbers[-1], renderer.resolution_y)
	
	# The mode comes before the palette is sampled, because it changes the colors
	if options.has("mode"):
		if _select_item(renderer.view_mode_dropdown, "mode"):
			renderer._view_mode_item_selected(renderer.view_mode_dropdown.selected)
	if options.has("palette"):
		await _apply_palette(pixel_material)
	
	if options.has("background"):
		if Color.html_is_valid(options.background):
			renderer.bg_color_picker.color = Color.html(options.background)
			renderer._on_bg_color_changed(renderer.bg_color_picker.color)
			renderer.bg_color_check_box.button_pressed = true
		else:
			_fail("--background must be a color such as ff0000")
	
	if options.has("prefix"):
		renderer.prefix_text.text = options.prefix
	renderer.sheet_check_box.button_pressed = options.has("sheet")
	_set_number("columns", renderer.sheet_columns_spin)

func _apply_palette(pixel_material: Node):
	if options.palette == "off":
		pixel_material.use_palette_check_box.button_pressed = false
	elif renderer.get_node("ViewMaterials").is_technical_mode():
		_fail("--palette only works with the Albedo and Toon modes")
	elif options.palette == "sample":
		# Wait until the model is rendered with the new settings
		for i in 3:
			await get_tree().process_frame
		pixel_material.sample_colors_from_render()
	elif pixel_material.all_color_presets.has(options.palette):
		pixel_material._select_color_preset(options.palette)
	else:
		_fail_with_choices("palette", ["off", "sample"] + pixel_material.all_color_presets.keys())

func _fail_with_choices(option: String, choices: Array):
	_fail("Unknown " + option + ": " + options[option] + ". Choose from: " + ", ".join(choices))

func _select_item(dropdown: OptionButton, option: String) -> bool:
	var choices = []
	for i in dropdown.item_count:
		choices.append(dropdown.get_item_text(i))
		if choices[i].to_lower() == options[option].to_lower():
			dropdown.select(i)
			return true
	_fail_with_choices(option, choices)
	return false

func _set_number(option: String, control: Range):
	if options.has(option):
		_set_control(option, options[option], control)

func _set_vector(option: String, controls: Array):
	if not options.has(option):
		return
	var numbers = options[option].split(",")
	if numbers.size() != controls.size():
		_fail("--" + option + " must be three numbers, such as 0,45,0")
		return
	for i in controls.size():
		_set_control(option, numbers[i], controls[i])

func _set_control(option: String, text: String, control: Range):
	if not text.is_valid_float():
		_fail("--" + option + " must be a number, not '" + text + "'")
		return
	control.value = text.to_float()
	# The control limits and rounds its value
	if not is_equal_approx(control.value, text.to_float()):
		_fail("--%s=%s is not possible here, the closest value is %s" % [option, text, control.value])
