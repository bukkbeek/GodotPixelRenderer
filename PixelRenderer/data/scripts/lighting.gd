extends Control
# Key, fill and rim light controls. Settings are saved and restored on the next launch.

const LIGHTING_CONFIG_FILE = "user://lighting_config.cfg"

const DEFAULT_SETTINGS = {
	"key_light": {
		"enabled": true,
		"intensity": 1.0,
		"color": Color.WHITE,
		"rotation": Vector3(-60, 60, 0)
	},
	"fill_light": {
		"enabled": true,
		"intensity": 0.2,
		"color": Color.WHITE,
		"rotation": Vector3(60, -30, 0)
	},
	"rim_light": {
		"enabled": true,
		"intensity": 100.0,
		"color": Color.WHITE,
		"rotation": Vector3(-30, 160, 0)
	}
}

@onready var _lights: Dictionary = {
	"key_light": {
		"light": %KeyLight,
		"enabled": %KeyLightCheckButton,
		"intensity": %KeyLightSpinBox,
		"color": %KeyLightColorPickerButton,
		"z_rotation": %KeyLightRotSpin,
		"reset": %KeyLightResetButton,
	},
	"fill_light": {
		"light": %FillLight,
		"enabled": %FillLightCheckButton,
		"intensity": %FillLightSpinBox,
		"color": %FillLightColorPickerButton,
		"z_rotation": %FillLightRotSpin,
		"reset": %FillLightResetButton,
	},
	"rim_light": {
		"light": %RimLight,
		"enabled": %RimLightCheckButton,
		"intensity": %RimLightSpinBox,
		"color": %RimLightColorPickerButton,
		"z_rotation": %RimLightRotSpin,
		"reset": %RimLightResetButton,
	},
}

func _ready():
	_setup_range("key_light", 10.0, 0.1)
	_setup_range("fill_light", 10.0, 0.1)
	_setup_range("rim_light", 200.0, 1.0)
	
	var config = ConfigFile.new()
	config.load(LIGHTING_CONFIG_FILE)  # Missing on the first launch, which leaves the defaults
	
	for light_name in _lights:
		_set_controls(light_name, config)
		_apply_to_light(light_name)
	
	# Connect after loading, so that loading does not save
	for light_name in _lights:
		var ui = _lights[light_name]
		for changed in [ui.enabled.toggled, ui.intensity.value_changed, ui.color.color_changed, ui.z_rotation.value_changed]:
			changed.connect(func(_value): _on_light_changed(light_name))
		ui.reset.pressed.connect(_on_light_reset.bind(light_name))

func _setup_range(light_name: String, max_intensity: float, step: float):
	var ui = _lights[light_name]
	ui.intensity.min_value = 0.0
	ui.intensity.max_value = max_intensity
	ui.intensity.step = step
	ui.z_rotation.min_value = -180.0
	ui.z_rotation.max_value = 180.0
	ui.z_rotation.step = 1.0

# Fill in the controls of one light, using the default for anything the config does not have
func _set_controls(light_name: String, config: ConfigFile):
	var ui = _lights[light_name]
	var defaults = DEFAULT_SETTINGS[light_name]
	ui.enabled.button_pressed = config.get_value(light_name, "enabled", defaults.enabled)
	ui.intensity.value = config.get_value(light_name, "intensity", defaults.intensity)
	ui.color.color = config.get_value(light_name, "color", defaults.color)
	ui.z_rotation.value = config.get_value(light_name, "z_rotation", 0.0)

func _apply_to_light(light_name: String):
	var ui = _lights[light_name]
	var light: DirectionalLight3D = ui.light
	light.visible = ui.enabled.button_pressed
	light.light_energy = ui.intensity.value
	light.light_color = ui.color.color
	# Rotate around the global Z axis, starting from the default direction
	light.rotation_degrees = DEFAULT_SETTINGS[light_name].rotation
	light.rotate(Vector3.FORWARD, deg_to_rad(ui.z_rotation.value))

func _on_light_changed(light_name: String):
	_apply_to_light(light_name)
	_save_settings()

func _on_light_reset(light_name: String):
	_set_controls(light_name, ConfigFile.new())
	_apply_to_light(light_name)
	_save_settings()

func _save_settings():
	var config = ConfigFile.new()
	for light_name in _lights:
		var ui = _lights[light_name]
		config.set_value(light_name, "enabled", ui.enabled.button_pressed)
		config.set_value(light_name, "intensity", ui.intensity.value)
		config.set_value(light_name, "color", ui.color.color)
		config.set_value(light_name, "z_rotation", ui.z_rotation.value)
	
	var error = config.save(LIGHTING_CONFIG_FILE)
	if error != OK:
		push_warning("Failed to save lighting settings: " + error_string(error))
