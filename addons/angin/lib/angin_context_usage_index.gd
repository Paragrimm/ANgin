class_name ANginContextUsageIndex
extends RefCounted


static func build(game_definition: ANginGameDefinition) -> Dictionary:
	var result := {
		"exact": {},
		"unresolved": [],
	}
	if not game_definition:
		return result

	var visited_resources: Dictionary = {}
	for chapter_resource: Variant in game_definition.chapters:
		if chapter_resource is Resource:
			_scan_variant(
				chapter_resource, {"chapter": chapter_resource}, result["exact"], visited_resources
			)

	for usages: Array in result["exact"].values():
		for usage: Dictionary in usages:
			if not ANginUtilities.path_exists(game_definition.context, usage["path"]):
				result["unresolved"].append(usage)

	return result


static func get_direct_usages(index: Dictionary, path: Array[String]) -> Array[Dictionary]:
	var usages: Array = (index.get("exact", {}) as Dictionary).get(
		ANginContextPath.to_key(path), []
	)
	return _as_dictionary_array(usages)


static func get_direct_usage_count(index: Dictionary, path: Array[String]) -> int:
	return get_direct_usages(index, path).size()


static func get_descendant_usages(index: Dictionary, path: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var exact: Dictionary = index.get("exact", {})
	for key: String in exact.keys():
		var usage_path: Array[String] = ANginContextPath.from_key(key)
		if usage_path == path:
			continue
		if ANginContextPath.starts_with(usage_path, path):
			result.append_array(_as_dictionary_array(exact[key]))
	return result


static func get_descendant_usage_count(index: Dictionary, path: Array[String]) -> int:
	return get_descendant_usages(index, path).size()


static func get_all_affected_usages(index: Dictionary, path: Array[String]) -> Array[Dictionary]:
	var usages: Array[Dictionary] = get_direct_usages(index, path)
	usages.append_array(get_descendant_usages(index, path))
	return usages


static func rewrite_path_prefix(
	index: Dictionary, from_path: Array[String], to_path: Array[String]
) -> void:
	var touched_resources: Dictionary = {}
	for usage: Dictionary in _get_all_usages(index):
		var operation: ANginContextOperation = usage.get("operation")
		if not operation or not ANginContextPath.starts_with(operation.property_path, from_path):
			continue
		var suffix: Array[String] = operation.property_path.slice(from_path.size())
		operation.property_path = to_path + suffix
		touched_resources[operation.get_instance_id()] = operation
	for resource: Resource in touched_resources.values():
		ANginUtilities.save(resource)


static func _get_all_usages(index: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var exact: Dictionary = index.get("exact", {})
	for usages: Array in exact.values():
		result.append_array(_as_dictionary_array(usages))
	return result


static func _as_dictionary_array(source: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Variant in source:
		if entry is Dictionary:
			result.append(entry)
	return result


static func _scan_variant(
	value: Variant, scope: Dictionary, exact: Dictionary, visited_resources: Dictionary
) -> void:
	if value == null:
		return
	if value is Resource:
		_scan_resource(value, scope, exact, visited_resources)
		return
	if value is Array:
		for entry: Variant in value:
			_scan_variant(entry, scope, exact, visited_resources)
		return
	if value is Dictionary:
		for entry: Variant in value.values():
			_scan_variant(entry, scope, exact, visited_resources)


static func _scan_resource(
	resource: Resource, scope: Dictionary, exact: Dictionary, visited_resources: Dictionary
) -> void:
	if not resource:
		return
	var instance_id: int = resource.get_instance_id()
	if visited_resources.has(instance_id):
		return
	visited_resources[instance_id] = true

	var next_scope: Dictionary = scope.duplicate()
	if resource is ANginChapterDefinition:
		next_scope["chapter"] = resource
	elif resource is ANginGraphNodeDefinition:
		next_scope["graph_node_definition"] = resource
	elif resource is ANginAudioPassageDefinition or resource is ANginTextPassageDefinition:
		next_scope["passage_definition"] = resource
	elif resource is ANginChoiceDefinition:
		next_scope["choice_definition"] = resource
	elif resource is ANginLocationDefinition:
		next_scope["location_definition"] = resource
	elif resource is ANginHotspotDefinition:
		next_scope["hotspot_definition"] = resource
	elif resource is ANginOverlayDefinition:
		next_scope["overlay_definition"] = resource
	elif resource is ANginHotspotSequenceStepDefinition:
		next_scope["sequence_step_definition"] = resource

	if resource is ANginContextOperation and not resource.property_path.is_empty():
		_record_usage(resource, next_scope, exact)

	for property: Dictionary in resource.get_property_list():
		if not (property.get("usage", 0) & PROPERTY_USAGE_STORAGE):
			continue
		var property_name: String = property.get("name", "")
		if property_name in ["script", "resource_path", "resource_name"]:
			continue
		_scan_variant(resource.get(property_name), next_scope, exact, visited_resources)


static func _record_usage(
	operation: ANginContextOperation, scope: Dictionary, exact: Dictionary
) -> void:
	var path: Array[String] = operation.property_path.duplicate()
	var key: String = ANginContextPath.to_key(path)
	if not exact.has(key):
		exact[key] = []
	(
		exact[key]
		. append(
			{
				"path": path,
				"operation": operation,
				"kind": "Requirement" if operation is ANginRequirementDefinition else "Effect",
				"chapter": scope.get("chapter"),
				"graph_node_definition": scope.get("graph_node_definition"),
				"passage_definition": scope.get("passage_definition"),
				"choice_definition": scope.get("choice_definition"),
				"location_definition": scope.get("location_definition"),
				"hotspot_definition": scope.get("hotspot_definition"),
				"overlay_definition": scope.get("overlay_definition"),
				"sequence_step_definition": scope.get("sequence_step_definition"),
				"label": _build_usage_label(operation, scope),
			}
		)
	)


static func _build_usage_label(operation: ANginContextOperation, scope: Dictionary) -> String:
	var parts: Array[String] = []
	var chapter: ANginChapterDefinition = scope.get("chapter")
	var graph_node_definition: ANginGraphNodeDefinition = scope.get("graph_node_definition")
	var choice_definition: ANginChoiceDefinition = scope.get("choice_definition")
	var location_definition: ANginLocationDefinition = scope.get("location_definition")
	var hotspot_definition: ANginHotspotDefinition = scope.get("hotspot_definition")
	var overlay_definition: ANginOverlayDefinition = scope.get("overlay_definition")
	var step_definition: ANginHotspotSequenceStepDefinition = scope.get("sequence_step_definition")
	if chapter:
		parts.append(chapter.resource_name)
	if graph_node_definition:
		parts.append(graph_node_definition.resource_name)
	if choice_definition:
		parts.append("Choice: %s" % choice_definition.resource_name)
	if location_definition:
		parts.append(location_definition.resource_name)
	if hotspot_definition:
		parts.append("Hotspot: %s" % hotspot_definition.resource_name)
	elif overlay_definition:
		parts.append("Overlay: %s" % overlay_definition.resource_name)
	elif step_definition:
		parts.append("Sequence Step")
	parts.append("Requirement" if operation is ANginRequirementDefinition else "Effect")
	return " / ".join(parts)
