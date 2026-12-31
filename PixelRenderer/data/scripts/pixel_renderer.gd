extends Node3D

signal single_export_finished

@onready var export_dir_path: Label = %ExportDirPath
@onready var select_folder_button: Button = %SelectFolderButton
@onready var export_button: Button = %ExportButton

@onready var file_dialog: FileDialog = %FileDialog
@onready var texture_rect: TextureRect = %PixelCanvas

@onready var fps_spin_box: SpinBox = %FpsSpin
@onready var ignore_fps: CheckBox = %IgnoreAnimation
@onready var sheet_check_box: CheckBox = %SheetCheckBox
@onready var sheet_columns_spin: SpinBox = %SheetColumnsSpin

@onready var left_renderer: Control = %LeftRenderer
@onready var renderer: PanelContainer = %Renderer
@onready var right_renderer: Control = %RightRenderer
@onready var renderer_container: BoxContainer = %RendererContainer
@onready var models_spawner: Node3D = %ModelsSpawner

@onready var prefix_text: LineEdit = %PrefixText

@onready var sub_viewport: SubViewport = $SubViewport

@onready var bg_color_rect: ColorRect = %BgColorRect
@onready var bg_color_check_box: CheckButton = %BgColorCheckBox
@onready var bg_color_picker: ColorPickerButton = %BgColorPicker
@onready var progress_bar: ProgressBar = %ProgressBar

@onready var console: HBoxContainer = %ConsoleContainer
@onready var viewport_background: ColorRect = %ViewportBackgroundColorRect

@export var start_frame: int = 0
@export var end_frame: int = 30
@export var fps: int = 12

@onready var resolution_x: SpinBox = %ResolutionX
@onready var resolution_y: SpinBox = %ResolutionY
@onready var preview_image_check_box: CheckButton = %PreviewImageCheckBox
@onready var view_mode_dropdown : OptionButton = %ViewModeDropDown
@onready var canvas_size_label: Label = %CanvasSizeLabel
@onready var pixel_material_script: Node = $PixelMaterial

var export_directory: String = ""
var is_exporting: bool = false
var total_frames: int = 0

# Animation frame numbers count at this rate, whatever the export FPS is
const BASE_FPS: float = 30.0

# Timer for canvas updates
var canvas_update_timer: Timer

# On-screen canvas size - the export aspect ratio fitted into 800x800
var BASE_CANVAS_SIZE: Vector2 = Vector2(800, 800)

# Size the model is rendered at - always a whole multiple of the export resolution,
# so every exported pixel maps to an equal block of rendered pixels
var render_size: Vector2i = Vector2i(800, 800)

# Animation export variables
var animation_player: AnimationPlayer = null  # Only set while an export plays the animation
var was_playing_before_export: bool = false
var original_animation_position: float = 0.0
var export_frame_index: int = 0

var capture_viewport: SubViewport = null

# True when the last export stopped early or could not save an image
var export_failed: bool = false

# Largest sprite sheet side in pixels, the texture size limit of most graphics cards
const MAX_SHEET_SIZE: int = 16384

# Sprite sheet export. A normal export makes one strip of images, a 360 export one for each angle.
var is_exporting_sheet: bool = false
var is_exporting_360: bool = false
var sheet_strip_count: int = 1
var sheet_strips: Array[Array] = []

func _ready():
	# Initialize console
	console._update("EffectBlocks PixelRenderer")
	console._update("Visit https://bukkbeek.itch.io/effectblocks")
	console._update("PixelRenderer initialized successfully")
	console._update("Canvas update timer set to " + str(fps) + " FPS")
	console._update("Base canvas size: " + str(BASE_CANVAS_SIZE))
	console._update("Default minion skeleton by KayKit: kaylousberg.itch.io/kaykit-skeletons")
	
	texture_rect.texture = sub_viewport.get_texture()
	# Keep SubViewport updating continuously so models run at normal speed
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	
	# Create and configure the canvas update timer for visual feed updates
	canvas_update_timer = Timer.new()
	canvas_update_timer.wait_time = 1.0 / fps
	canvas_update_timer.timeout.connect(_on_canvas_timer_timeout)
	add_child(canvas_update_timer)
	canvas_update_timer.start()
	
	# Connect signals
	export_button.pressed.connect(_on_export_button_pressed)
	select_folder_button.pressed.connect(_on_select_folder_button_pressed)
	fps_spin_box.value_changed.connect(_on_fps_changed)
	resolution_x.value_changed.connect(_on_resolution_changed)
	resolution_y.value_changed.connect(_on_resolution_changed)
	file_dialog.dir_selected.connect(_on_directory_selected)
	bg_color_check_box.toggled.connect(_on_bg_color_toggled)
	bg_color_picker.color_changed.connect(_on_bg_color_changed)
	sheet_check_box.toggled.connect(func(pressed): sheet_columns_spin.visible = pressed)
	
	# Setup View Modes
	_setup_view_mode_dropdown()
	view_mode_dropdown.item_selected.connect(_view_mode_item_selected)
	
	# Connect to ViewMaterials signal for automatic color remap toggle
	get_node("ViewMaterials").technical_mode_selected.connect(_on_technical_mode_selected)
	
	# Set up file dialog
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	
	# Initialize FPS spin box
	fps_spin_box.value = fps
	fps_spin_box.min_value = 1
	fps_spin_box.max_value = 120
	fps_spin_box.step = 1
	
	# Initialize resolution spin boxes (their values come from the saved settings or preset)
	resolution_x.min_value = 1
	resolution_x.step = 1
	resolution_y.min_value = 1
	resolution_y.step = 1
	
	# Initialize background color controls
	_update_bg_color_visibility()
	
	# Initialize export directory label
	_update_export_path_label()
	
	# Size the canvas for the current resolution
	_on_resolution_changed(0)
	
	# Initialize progress bar
	progress_bar.min_value = 0
	progress_bar.max_value = 100
	

func _on_fps_changed(value: float):
	fps = int(value)
	if fps > 0:
		canvas_update_timer.wait_time = 1.0 / fps
		canvas_update_timer.start()
	else:
		canvas_update_timer.stop()
	console._update("Preview FPS changed to " + str(fps))

func _on_canvas_timer_timeout():
	# Ask the viewport for one new frame. The TextureRect shows its texture, so it updates by itself.
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	
func _on_resolution_changed(_value: float):
	var res_x = resolution_x.value
	var res_y = resolution_y.value
	if res_x > res_y:
		BASE_CANVAS_SIZE = Vector2(800, 800*(float(res_y) / float(res_x)))
	else:
		BASE_CANVAS_SIZE = Vector2(800*(float(res_x) / float(res_y)), 800)
		
	# Use the whole multiple of the export resolution that lands closest to 800px
	var render_scale = maxi(1, roundi(800.0 / maxf(res_x, res_y)))
	render_size = Vector2i(int(res_x), int(res_y)) * render_scale
	
	var background_position: Vector2
	if BASE_CANVAS_SIZE.x > BASE_CANVAS_SIZE.y:
		renderer_container.vertical = true
		texture_rect.custom_minimum_size = BASE_CANVAS_SIZE
		var offset_y = (800-BASE_CANVAS_SIZE.y)/2
		left_renderer.custom_minimum_size = Vector2(800, int(offset_y))
		right_renderer.custom_minimum_size = Vector2(800, int(offset_y))
		background_position = Vector2(555, int(offset_y))
	else:
		renderer_container.vertical = false
		texture_rect.custom_minimum_size = BASE_CANVAS_SIZE
		var offset_x = (800-BASE_CANVAS_SIZE.x)/2
		
		left_renderer.custom_minimum_size = Vector2(int(offset_x), 800 )
		right_renderer.custom_minimum_size = Vector2(int(offset_x), 800)
		background_position = Vector2(555 + int(offset_x), 0)
	# Both resolutions can change in the same frame (e.g. presets), so force a new layout
	renderer_container.queue_sort()
	sub_viewport.size = render_size
	viewport_background.custom_minimum_size = BASE_CANVAS_SIZE
	viewport_background.size = BASE_CANVAS_SIZE
	# Set the position last, because growing the background moves it
	viewport_background.position = background_position
	_update_canvas_size_label()
	console._update("Export resolution changed to " + str(int(res_x)) + "x" + str(int(res_y)))

func start_export() -> void:
	_on_export_button_pressed()

func _on_export_button_pressed():
	if is_exporting:
		return
	
	if export_directory == "":
		console._update("No export directory selected, opening folder dialog...")
		_on_select_folder_button_pressed()
		return
		
	# Start the export process
	_start_export()

func _on_select_folder_button_pressed():
	# Open file dialog to select export directory
	file_dialog.popup_centered(Vector2i(800, 600))

func _on_directory_selected(dir: String):
	export_directory = dir
	console._update("Export directory set to: " + export_directory)
	# Update the label to show the selected path
	_update_export_path_label()

func _find_animation_player(node: Node) -> AnimationPlayer:
	# Check if current node is an AnimationPlayer
	if node is AnimationPlayer:
		return node as AnimationPlayer
	
	# Recursively search children
	for child in node.get_children():
		var result = _find_animation_player(child)
		if result != null:
			return result
	
	return null

func _start_export():
	if export_directory == "":
		console._update("No export directory selected")
		return
	
	export_failed = false
	if not is_exporting_360:
		_begin_sheet(1)
	
	if console.console_container_expanded:
		console._on_expand_log_button_pressed()
	
	# Get the animation, unless there is none or it is ignored
	animation_player = null
	var loaded_model = models_spawner.get_loaded_model()
	if loaded_model and not ignore_fps.button_pressed:
		animation_player = _find_animation_player(loaded_model)
		if animation_player and animation_player.get_animation_list().is_empty():
			animation_player = null
	
	# Position of each exported image, in animation frames. Without an animation, export one still image.
	var frames: Array[float] = [0.0]
	if animation_player:
		start_frame = int(models_spawner.start_spin.value)
		end_frame = int(models_spawner.end_spin.value)
		if start_frame >= end_frame:
			console._update("ERROR: Invalid frame range: start_frame must be less than end_frame")
			export_failed = true
			single_export_finished.emit()
			return
		frames = _get_export_frames()
	
	if is_exporting_sheet:
		# Check the size first, so that a long export does not fail at the end
		var sheet_size = _get_sheet_grid(sheet_strip_count, frames.size()) * _get_image_size()
		if maxi(sheet_size.x, sheet_size.y) > MAX_SHEET_SIZE:
			console._update("ERROR: The sprite sheet would be %dx%d px, the limit is %d. Use a lower resolution, fewer images or another number of columns" % [sheet_size.x, sheet_size.y, MAX_SHEET_SIZE])
			export_failed = true
			single_export_finished.emit()
			return
		sheet_strips.append([])
	
	if animation_player:
		# Store the current state, then hold the animation still so that the export can step through it
		was_playing_before_export = animation_player.is_playing()
		original_animation_position = 0.0
		if animation_player.current_animation != "":
			original_animation_position = animation_player.current_animation_position
		if not was_playing_before_export:
			animation_player.play()
		animation_player.speed_scale = 0.0
		console._update("Exporting animation frames " + str(start_frame) + " to " + str(end_frame) + " at " + str(fps) + " FPS")
	else:
		console._update("Exporting a still image")
	
	is_exporting = true
	total_frames = frames.size()
	export_button.text = "Exporting..."
	export_button.disabled = true
	
	for i in total_frames:
		export_frame_index = i
		progress_bar.value = float(i) / float(total_frames) * 100.0
		await _export_frame(frames[i])
	
	_finish_export()

# Spread the images evenly at the export FPS over the selected range of animation frames
func _get_export_frames() -> Array[float]:
	var frames: Array[float] = []
	var frame_step = BASE_FPS / float(fps)
	for i in int((end_frame - start_frame) / frame_step + 0.001) + 1:
		frames.append(start_frame + i * frame_step)
	return frames

# Files are numbered by animation frame (Blender style). Above 30 FPS there are more images
# than animation frames, so there they are numbered at the export FPS instead.
func _get_file_number(frame: float) -> int:
	return roundi(frame * maxf(1.0, float(fps) / BASE_FPS))

func _export_frame(frame: float):
	console._update("Processing frame " + str(export_frame_index + 1) + "/" + str(total_frames))
	
	if animation_player:
		animation_player.seek(minf(frame / BASE_FPS, animation_player.current_animation_length), true)
	
	# Wait for multiple frames to ensure proper rendering and animation update
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	
	var image = await _capture_control_node()
	if not image:
		console._update("ERROR: Failed to capture frame " + str(export_frame_index + 1))
		export_failed = true
		return
	
	# Scale to the export resolution, except for the high resolution preview
	var target_size = _get_image_size()
	if image.get_size() != target_size:
		image.resize(target_size.x, target_size.y, Image.INTERPOLATE_NEAREST)
	
	if is_exporting_sheet:
		sheet_strips.back().append(image)
	else:
		_save_image(image, "%s_%04d.png" % [_get_file_prefix(), _get_file_number(frame)])

# Size of each exported image
func _get_image_size() -> Vector2i:
	if preview_image_check_box.button_pressed:
		return render_size
	return Vector2i(int(resolution_x.value), int(resolution_y.value))

func _get_file_prefix() -> String:
	var prefix = prefix_text.text.strip_edges()
	return "frame" if prefix.is_empty() else prefix

func _save_image(image: Image, filename: String):
	var error = image.save_png(export_directory.path_join(filename))
	if error != OK:
		console._update("ERROR: Failed to save " + filename + " - " + error_string(error))
		export_failed = true
	else:
		console._update("✓ Exported " + filename + " (" + str(image.get_width()) + "x" + str(image.get_height()) + ")")

# --- Sprite sheet ---

func _begin_sheet(strip_count: int):
	is_exporting_sheet = sheet_check_box.button_pressed
	sheet_strip_count = strip_count
	sheet_strips.clear()

# The 360 export calls these two around its series of exports, which all go into one sheet
func begin_360_export(angle_count: int):
	is_exporting_360 = true
	_begin_sheet(angle_count)

func end_360_export(is_complete: bool):
	is_exporting_360 = false
	if is_exporting_sheet and is_complete:
		_save_sheet()
	sheet_strips.clear()

# Columns and rows of the sheet. Every strip starts on a new row.
func _get_sheet_grid(strip_count: int, strip_length: int) -> Vector2i:
	# Still images from a 360 export are one strip of angles
	if strip_length == 1:
		strip_length = strip_count
		strip_count = 1
	var columns = int(sheet_columns_spin.value)
	if columns == 0:
		# One row, unless it gets too wide
		columns = maxi(1, MAX_SHEET_SIZE / _get_image_size().x)
	columns = mini(columns, strip_length)
	return Vector2i(columns, ceili(float(strip_length) / columns) * strip_count)

func _save_sheet():
	var strip_length = sheet_strips[0].size() if not sheet_strips.is_empty() else 0
	if strip_length == 0:
		return
	
	var grid = _get_sheet_grid(sheet_strips.size(), strip_length)
	var cell = sheet_strips[0][0].get_size()
	var sheet = Image.create_empty(grid.x * cell.x, grid.y * cell.y, false, Image.FORMAT_RGBA8)
	var rows_per_strip = 0 if strip_length == 1 else grid.y / sheet_strips.size()
	
	for strip in sheet_strips.size():
		for i in sheet_strips[strip].size():
			# Still images from a 360 export are one strip of angles
			var index = strip if strip_length == 1 else i
			var row = index / grid.x + strip * rows_per_strip
			sheet.blit_rect(sheet_strips[strip][i], Rect2i(Vector2i.ZERO, cell), Vector2i(index % grid.x, row) * cell)
	
	_save_image(sheet, _get_file_prefix() + "_sheet.png")
	console._update("Sprite sheet: %d columns x %d rows, each image %dx%d px" % [grid.x, grid.y, cell.x, cell.y])

func _capture_control_node() -> Image:
	if not renderer:
		console._update("ERROR: Renderer control node is null")
		return null
	
	# Capture at the render size, not at the on-screen size of the control
	# CRITICAL: Force main SubViewport to render a fresh frame before cloning
	# This ensures the TextureRect has the latest image
	var original_update_mode = sub_viewport.render_target_update_mode
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await get_tree().process_frame
	
	# Create a transparent SubViewport to render the control
	capture_viewport = SubViewport.new()
	capture_viewport.size = render_size
	capture_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	capture_viewport.transparent_bg = true
	
	# Temporarily add the SubViewport to the scene
	add_child(capture_viewport)
	
	# Clone the renderer node and its children
	var renderer_clone = renderer.duplicate(DUPLICATE_USE_INSTANTIATION)
	capture_viewport.add_child(renderer_clone)
	
	# Make the clone fill the capture viewport, whatever the on-screen layout is
	renderer_clone.get_node(renderer.get_path_to(texture_rect)).custom_minimum_size = Vector2.ZERO
	renderer_clone.position = Vector2.ZERO
	renderer_clone.size = Vector2(render_size)
	
	# Restore main viewport update mode
	sub_viewport.render_target_update_mode = original_update_mode
	
	# Force the capture viewport to render
	capture_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await get_tree().process_frame
	await get_tree().process_frame  # Wait an extra frame for safety
	
	# Get the rendered image with its alpha channel, then clean up
	var image = capture_viewport.get_texture().get_image()
	capture_viewport.queue_free()
	capture_viewport = null
	
	if not image:
		console._update("ERROR: Could not capture image from SubViewport")
		return null
	
	# Ensure the image has an alpha channel for transparency
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	
	return image

func _finish_export():
	is_exporting = false
	export_button.text = "Export"
	export_button.disabled = false
	
	# Restore the animation to where it was
	if animation_player:
		animation_player.speed_scale = 1.0
		animation_player.play()
		animation_player.seek(original_animation_position, true)
		if not was_playing_before_export:
			animation_player.pause()
	
	progress_bar.value = 100
	
	if is_exporting_sheet and not is_exporting_360 and not export_failed:
		_save_sheet()
		sheet_strips.clear()
	
	console._update("------------------------------")
	console._update("Export location: " + export_directory)
	if export_failed:
		console._update("ERROR: EXPORT FAILED! See the log")
	else:
		console._update("EXPORT COMPLETED! Images exported: " + str(total_frames))
	single_export_finished.emit()

func _update_export_path_label():
	if export_directory == "":
		export_dir_path.text = "No directory selected"
	else:
		export_dir_path.text = export_directory

func _update_canvas_size_label():
	canvas_size_label.text = "Canvas " + str(render_size) + "px | Export Res. " + str(resolution_x.value) + "px :"+ str(resolution_y.value) + "px" 

func _on_bg_color_toggled(button_pressed: bool):
	_update_bg_color_visibility()
	if button_pressed:
		console._update("Background color enabled")
	else:
		console._update("Background color disabled")

func _on_bg_color_changed(color: Color):
	bg_color_rect.color = color
	console._update("Background color changed to: " + str(color))

func _update_bg_color_visibility():
	var should_be_visible = bg_color_check_box.button_pressed
	bg_color_rect.visible = should_be_visible


func _view_mode_item_selected(index : int):
	get_node("ViewMaterials").item_selected(index)
	var selection : String = view_mode_dropdown.get_item_text(index)
	console._update("Switching View Mode To " + selection)

func _on_technical_mode_selected(mode_name: String):
	# Automatically turn off color remap when technical modes are selected
	_turn_off_color_remap_if_enabled()
	console._update("Technical mode '" + mode_name + "' selected - color remap automatically disabled")

func _turn_off_color_remap_if_enabled():
	# Check if color remap is currently enabled and turn it off
	if pixel_material_script and pixel_material_script.use_palette_check_box.button_pressed:
		pixel_material_script.use_palette_check_box.button_pressed = false
		console._update("Color remap automatically turned off for technical view mode")

func _setup_view_mode_dropdown():
	view_mode_dropdown.clear()
	
	view_mode_dropdown.add_item("Albedo")
	view_mode_dropdown.add_item("Normal")
	view_mode_dropdown.add_item("Specular")
	view_mode_dropdown.add_item("Toon")
