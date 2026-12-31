extends Node
# Switches the loaded model between its own materials and the Normal/Specular passes

# Emitted when a technical rendering mode (Normal/Specular) is selected
signal technical_mode_selected(mode_name: String)

const PIXEL_MATERIAL = preload("res://PixelRenderer/data/materials/PixelMaterial.tres")
const MODE_MATERIALS = {
	"Albedo": null,
	"Normal": preload("res://PixelRenderer/data/materials/NormalMaterial.tres"),
	"Specular": preload("res://PixelRenderer/data/materials/SpecularMaterial.tres"),
}

@onready var models_spawner: Node3D = %ModelsSpawner
@onready var view_mode_dropdown: OptionButton = %ViewModeDropDown

var current_mode: String = "Albedo"

func item_selected(index: int):
	current_mode = view_mode_dropdown.get_item_text(index)
	
	# Normal maps hold directions, not colors, so the color effects must not change them
	PIXEL_MATERIAL.set_shader_parameter("raw_output", current_mode == "Normal")
	
	apply_to_model(models_spawner.get_loaded_model())
	if current_mode != "Albedo":
		technical_mode_selected.emit(current_mode)

# Apply the current mode to a model. Also called for each newly loaded model.
func apply_to_model(model: Node):
	if model == null:
		return
	# material_override covers every surface and leaves the model's own materials in place
	var meshes = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	for mesh in meshes:
		mesh.material_override = MODE_MATERIALS[current_mode]
