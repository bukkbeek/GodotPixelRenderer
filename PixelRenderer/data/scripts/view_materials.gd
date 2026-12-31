extends Node
# Switches the loaded model between its own materials, the Normal/Specular passes and toon shading

# Emitted when a technical rendering mode (Normal/Specular) is selected
signal technical_mode_selected(mode_name: String)

const PIXEL_MATERIAL = preload("res://PixelRenderer/data/materials/PixelMaterial.tres")
# Materials that replace the model's own. The other modes, Albedo and Toon, keep its colors and textures.
const MODE_MATERIALS = {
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
	if is_technical_mode():
		technical_mode_selected.emit(current_mode)

# Normal and Specular show data about the model instead of its colors
func is_technical_mode() -> bool:
	return MODE_MATERIALS.has(current_mode)

# Apply the current mode to a model. Also called for each newly loaded model.
func apply_to_model(model: Node):
	if model == null:
		return
	# material_override covers every surface and leaves the model's own materials in place
	var meshes = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	for mesh in meshes:
		mesh.material_override = MODE_MATERIALS.get(current_mode)
		_set_toon_shading(mesh, current_mode == "Toon")

# Toon shading uses copies of the model's materials, where each light is either on or off
func _set_toon_shading(mesh: MeshInstance3D, enabled: bool):
	if mesh.has_meta("original_materials"):
		var originals = mesh.get_meta("original_materials")
		for i in originals.size():
			mesh.set_surface_override_material(i, originals[i])
		mesh.remove_meta("original_materials")
	if not enabled:
		return
	
	var originals = []
	for i in mesh.get_surface_override_material_count():
		originals.append(mesh.get_surface_override_material(i))
		var material = mesh.get_active_material(i)
		if material == null:
			material = StandardMaterial3D.new()
		if material is BaseMaterial3D:
			mesh.set_surface_override_material(i, _create_toon_material(material))
	mesh.set_meta("original_materials", originals)

func _create_toon_material(original: BaseMaterial3D) -> BaseMaterial3D:
	var material = original.duplicate()
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	# In toon shading, roughness is the softness of the edge between light and shadow
	material.roughness = 0.0
	material.roughness_texture = null
	# Metal and reflections would hide the flat colors
	material.metallic = 0.0
	material.metallic_specular = 0.0
	return material
