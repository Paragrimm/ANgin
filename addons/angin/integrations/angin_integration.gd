@tool
@abstract class_name ANginIntegration
extends RefCounted
## ANgin Integration
##
## Abstract Base Class for each integration for ANgin


static func is_available(plugin_name: String) -> bool:
	return _is_editor_plugin_enabled(plugin_name) or get_addon_object(plugin_name) != null


static func get_addon_object(plugin_name: String) -> Variant:
	# 1) Try Engine singleton (works for autoloads)
	if Engine.has_singleton(plugin_name):
		var singleton = Engine.get_singleton(plugin_name)
		if singleton:
			return singleton

	# 2) Fallback: check root autoload node
	var root: Window = ANgin.get_tree().get_root()
	if root:
		var integration_node: Node = root.get_node_or_null(plugin_name)
		if integration_node:
			return integration_node

	return null


func is_initialized(data: Variant) -> void:
	ANgin.SignalBus.integration_initialized.emit(data)


func is_enabled(name: String) -> bool:
	return _is_editor_plugin_enabled(name) or get_addon_object(name) != null


static func _is_editor_plugin_enabled(plugin_name: String) -> bool:
	if not Engine.is_editor_hint():
		return false
	var enabled_plugins: PackedStringArray = ProjectSettings.get_setting(
		"editor_plugins/enabled", PackedStringArray()
	)
	var normalized_name: String = plugin_name.to_lower()
	for plugin_path: String in enabled_plugins:
		if plugin_path.to_lower().contains(normalized_name):
			return true
	return false


@abstract func editor_init() -> void
@abstract func runtime_init(location: ANginLocation) -> void
@abstract func runtime_do(hotspot_definition: ANginHotspotDefinition) -> void
@abstract func cleanup() -> void
