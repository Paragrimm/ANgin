class_name ANginLocation
extends TextureRect
## ANgin Location
##
## TextureRect that represents a 2D location with certain container nodes.

const HOTSPOT_CONTAINER_NAME: StringName = "HotspotContainer"
const UNIVERSAL_TRANSITION_MATERIAL_PATH: String = "res://addons/angin/_assets/Universal_Transition.tres"

var _hotspot_container: Node = Node.new()

var definition:
	set(value):
		definition = value
		if not definition:
			return
		texture = definition.image


func _init() -> void:
	ANginControlFactory.InitRuntimeTextureRect(self)
	_hotspot_container.name = HOTSPOT_CONTAINER_NAME
	add_child(_hotspot_container)

	self.set_anchors_preset(PRESET_FULL_RECT)
	self.mouse_filter = Control.MOUSE_FILTER_IGNORE
	self.material = load(UNIVERSAL_TRANSITION_MATERIAL_PATH).duplicate(true)


func reset_shader() -> void:
	modulate = Color.WHITE
	if material:
		material.set_shader_parameter("progress", 0.0)


func finalize_shader() -> void:
	modulate = Color.WHITE
	if material:
		material.set_shader_parameter("progress", 1.0)


# Hotspots


func get_hotspots() -> Array:
	if not definition or not definition.hotspot_definitions:
		return []
	return definition.hotspot_definitions


func add_hotspots() -> void:
	clear_hotspots()
	for hotspot_definition: ANginHotspotDefinition in get_hotspots():
		if not ANginUtilities.check_requirements(hotspot_definition.requirement_definitions):
			continue
		var image_size: Vector2 = definition.image.get_size() if definition.image else self.size
		var hotspot: ANginHotspot2D = ANginHotspot2D.new(
			hotspot_definition, _get_scale(image_size)
		)
		_hotspot_container.add_child(hotspot)


func clear_hotspots() -> void:
	ANginUtilities.free_children_of(_hotspot_container)


# Overlays


func get_overlays() -> Array:
	if not definition or not definition.overlay_definitions:
		return []
	return definition.overlay_definitions


func add_overlays(action_player: ANginActionPlayer) -> void:
	clear_overlays()
	for overlay_definition: ANginOverlayDefinition2D in get_overlays():
		if not ANginUtilities.check_requirements(overlay_definition.requirement_definitions):
			continue
		var overlay: TextureRect = ANginControlFactory.RuntimeOverlay(overlay_definition.image)
		overlay.name = overlay_definition.resource_name
		if overlay_definition.custom_script:
			overlay.set_script(overlay_definition.custom_script)

		self.add_child(overlay)

		if (
			overlay_definition.action_definition
			and overlay_definition.action_definition.is_defined()
		):
			action_player.play_as_overlay(overlay, overlay_definition)


func clear_overlays() -> void:
	ANginUtilities.free_children_of(
		self, func(child: Node): return child.name != HOTSPOT_CONTAINER_NAME
	)


# Private


func _get_scale(texture_size: Vector2) -> Vector2:
	return ANginPolygonUtilities.get_scale(
		ANginPolygonUtilities.get_draw_size(self.size, texture_size), texture_size
	)


# Static


static func from(node_definition: ANginGraphNodeDefinition, slot_index: int = -1) -> ANginLocation:
	var sub_definition: Variant
	if slot_index <= -1:
		sub_definition = node_definition.find_definition(
			func(definition: Resource): return _is_location_sub_definition(definition)
		)
	else:
		sub_definition = node_definition.get_definition_by_slot(slot_index)
	if not sub_definition:
		return null

	var location: ANginLocation = ANginLocation.new()
	location.definition = sub_definition
	return location


static func _is_location_sub_definition(definition: Resource) -> bool:
	if not definition:
		return false
	if definition is ANginLocationDefinition:
		return true
	var script: Variant = definition.get_script()
	return (
		script != null
		and script.resource_path == "res://addons/angin/definitions/angin_location_definition.gd"
	)
