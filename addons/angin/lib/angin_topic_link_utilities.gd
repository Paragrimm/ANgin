@tool
class_name ANginTopicLinkUtilities
extends RefCounted
## Utilities for parsing, resolving, and rendering ANgin topic links:
## `[link="GraphNode"]Label[/link]`
## `[link="./GraphNode"]Label[/link]`
## `[link="Chapter/GraphNode"]Label[/link]`
##
## Raw BBCode formatting is delegated to ANginBBCode.
## This class handles only topic-level semantics: target resolution,
## definition building, sync, and display color selection.

## Meta string prefix used for RichTextLabel URL tags that encode topic indices.
const TOPIC_META_PREFIX: String = "angin_topic:"

## Internal context key under which visited topic node names are stored.
## Value is a Dictionary mapping a node-name key (see [visited_key_for]) to true.
## Public so that ANginRuntime2D can build the correct context path.
const VISITED_CONTEXT_KEY: String = "__angin_topic_visited"


## Color bundle passed to _render_topic_segment.
## Groups the three display-state colors to stay within the parameter limit.
class TopicColors:
	extends RefCounted
	var active: Color
	var visited: Color
	var disabled: Color

	func _init(active_color: Color, visited_color: Color, disabled_color: Color) -> void:
		active = active_color
		visited = visited_color
		disabled = disabled_color


## Parses all topic links in [text] and returns an array of dictionaries in
## source order. Each item contains:
## - start_index / end_index (end is exclusive)
## - raw_target / display_text
## - chapter_name / node_name / is_external
## - is_valid_target / target_error (syntax-level validation only)
static func parse_link_tags(text: String) -> Array[Dictionary]:
	var raw_tags: Array[Dictionary] = ANginBBCode.find_link_tags(text)
	var result: Array[Dictionary] = []
	for raw_tag: Dictionary in raw_tags:
		var parsed: ANginParsedTopicTarget = parse_target(raw_tag["raw_target"])
		var enriched: Dictionary = raw_tag.duplicate()
		enriched["chapter_name"] = parsed.chapter_name
		enriched["node_name"] = parsed.node_name
		enriched["is_external"] = parsed.is_external
		enriched["is_valid_target"] = parsed.is_valid
		enriched["target_error"] = parsed.error
		result.append(enriched)
	return result


## Parses one link target into a typed result object.
## Examples:
## - "Node"           -> local
## - "./Node"         -> local
## - "Chapter/Node"   -> external
static func parse_target(raw_target: String) -> ANginParsedTopicTarget:
	var target: String = raw_target.strip_edges()
	if target.is_empty():
		return _invalid_target("Empty target", "", StringName(), false)

	var components: Dictionary = _split_target_components(target)
	var chapter_name: String = components["chapter_name"]
	var node_name_text: String = components["node_name_text"]
	var is_external: bool = components["is_external"]

	if node_name_text.is_empty():
		return _invalid_target("Missing node name", chapter_name, StringName(), is_external)

	if components["slash_without_chapter"]:
		return _invalid_target("Missing chapter name", "", StringName(node_name_text), true)

	var result: ANginParsedTopicTarget = ANginParsedTopicTarget.new()
	result.is_valid = true
	result.chapter_name = chapter_name
	result.node_name = StringName(node_name_text)
	result.is_external = is_external
	return result


## Builds persisted ANginTopicLinkDefinition entries from [text].
## Runtime validity checks are already resolved against local/external graphs.
static func build_topic_link_definitions(
	text: String, local_graph_definition: ANginGraphDefinition
) -> Array[ANginTopicLinkDefinition]:
	var tags: Array[Dictionary] = parse_link_tags(text)
	var result: Array[ANginTopicLinkDefinition] = []
	for index: int in range(tags.size()):
		result.append(_build_single_definition(tags[index], index, local_graph_definition))
	return result


## Compares two topic definition arrays by semantic content.
static func topic_link_arrays_equal(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for index: int in range(a.size()):
		var left: ANginTopicLinkDefinition = a[index] as ANginTopicLinkDefinition
		var right: ANginTopicLinkDefinition = b[index] as ANginTopicLinkDefinition
		if not _single_definitions_equal(left, right):
			return false
	return true


## Resolves a topic target into graph + node references.
static func resolve_topic_target(
	local_graph_definition: ANginGraphDefinition,
	chapter_name: String,
	node_name: StringName,
	is_external: bool
) -> ANginTopicResolutionResult:
	var result: ANginTopicResolutionResult = ANginTopicResolutionResult.new()
	result.graph_definition = local_graph_definition
	result.chapter_name = (
		ANgin.ChapterManager.get_chapter_name() if ANgin.ChapterManager else ""
	)

	if is_external:
		result.graph_definition = _resolve_external_graph_definition(chapter_name)
		result.chapter_name = chapter_name

	result.node_definition = (
		result.graph_definition.get_node_definition(node_name)
		if result.graph_definition
		else null
	)
	return result


## Returns the primary passage definition for a node.
## Prefers slot 0; falls back to the first passage in sub_definitions.
static func get_primary_passage_definition(
	node_definition: ANginGraphNodeDefinition
) -> ANginPassageDefinition:
	if not node_definition:
		return null

	var slot_zero: Resource = node_definition.get_definition_by_slot(0)
	if slot_zero and slot_zero is ANginPassageDefinition:
		return slot_zero as ANginPassageDefinition

	for sub_definition: Resource in node_definition.sub_definitions:
		if sub_definition and sub_definition is ANginPassageDefinition:
			return sub_definition as ANginPassageDefinition

	return null


## Returns the text passage for a node (slot 0 preferred).
static func get_text_passage_definition(
	node_definition: ANginGraphNodeDefinition
) -> ANginTextPassageDefinition:
	if not node_definition:
		return null

	var slot_zero: Resource = node_definition.get_definition_by_slot(0)
	if slot_zero and slot_zero is ANginTextPassageDefinition:
		return slot_zero as ANginTextPassageDefinition

	for sub_definition: Resource in node_definition.sub_definitions:
		if sub_definition and sub_definition is ANginTextPassageDefinition:
			return sub_definition as ANginTextPassageDefinition

	return null


## Returns the audio passage for a node (slot 0 preferred).
static func get_audio_passage_definition(
	node_definition: ANginGraphNodeDefinition
) -> ANginAudioPassageDefinition:
	if not node_definition:
		return null

	var slot_zero: Resource = node_definition.get_definition_by_slot(0)
	if slot_zero and slot_zero is ANginAudioPassageDefinition:
		return slot_zero as ANginAudioPassageDefinition

	for sub_definition: Resource in node_definition.sub_definitions:
		if sub_definition and sub_definition is ANginAudioPassageDefinition:
			return sub_definition as ANginAudioPassageDefinition

	return null


## Renders [source_text] by replacing every `[link]...[/link]` tag with a
## coloured BBCode segment — a clickable `[url]` when the entry is active,
## or plain colored text when disabled.
## Colors are pulled from ANginGameDefinition when available, with
## ANginTheme constants as fallback.
## The meta URL encodes the topic index using TOPIC_META_PREFIX.
static func render_topic_text(
	source_text: String,
	entries: Array[ANginRuntimeTopicEntry]
) -> String:
	var tags: Array[Dictionary] = parse_link_tags(source_text)
	if tags.is_empty():
		return source_text

	var active_color: Color = ANginTheme.COLOR_INFO
	var visited_color: Color = ANginTheme.COLOR_TOPIC_VISITED
	var disabled_color: Color = ANginTheme.COLOR_DISABLED
	if ANgin.GameDefinition:
		active_color = ANgin.GameDefinition.topic_link_color_active
		visited_color = ANgin.GameDefinition.topic_link_color_visited
		disabled_color = ANgin.GameDefinition.topic_link_color_disabled

	var colors: TopicColors = TopicColors.new(active_color, visited_color, disabled_color)
	var result: String = ""
	var cursor: int = 0
	for topic_index: int in range(tags.size()):
		var tag: Dictionary = tags[topic_index]
		var start_index: int = tag["start_index"]
		if start_index > cursor:
			result += source_text.substr(cursor, start_index - cursor)
		result += _render_topic_segment(topic_index, tag["display_text"], entries, colors)
		cursor = tag["end_index"]

	if cursor < source_text.length():
		result += source_text.substr(cursor)

	return result


## Extracts the link_target from a RichTextLabel meta value produced by
## render_topic_text. Returns an empty string when the meta is not a topic URL.
static func parse_topic_meta(meta: Variant) -> String:
	var meta_string: String = str(meta)
	if not meta_string.begins_with(TOPIC_META_PREFIX):
		return ""
	return meta_string.substr(TOPIC_META_PREFIX.length())


## Syncs the topic link definitions on [passage_definition] from its current text.
## No-ops when the definitions have not changed.
## Call this whenever the passage text is edited.
static func sync_passage_topic_links(
	passage_definition: ANginPassageDefinition,
	graph_node_definition: ANginGraphNodeDefinition
) -> void:
	if not passage_definition or not graph_node_definition:
		return
	var graph_definition: ANginGraphDefinition = _read_local_graph_definition()
	if not graph_definition:
		return

	var previous_topics: Array = passage_definition.topic_link_definitions.duplicate()
	var next_topics: Array[ANginTopicLinkDefinition] = build_topic_link_definitions(
		passage_definition.text, graph_definition
	)
	if topic_link_arrays_equal(previous_topics, next_topics):
		return

	passage_definition.topic_link_definitions = next_topics
	_notify_graph_node_ui_changed(graph_node_definition)


## Builds the internal context key used to track visited state for a topic entry.
## External topics are keyed as "chapter:node" to avoid collisions with local ones.
static func visited_key_for(chapter_name: String, node_name: StringName, is_external: bool) -> String:
	if is_external and not chapter_name.is_empty():
		return "%s:%s" % [chapter_name, node_name]
	return str(node_name)


#region Helpers

static func _split_target_components(target: String) -> Dictionary:
	if target.begins_with("./"):
		return {
			"chapter_name": "",
			"node_name_text": target.substr(2).strip_edges(),
			"is_external": false,
			"slash_without_chapter": false,
		}

	var slash_index: int = target.find("/")
	if slash_index < 0:
		return {
			"chapter_name": "",
			"node_name_text": target,
			"is_external": false,
			"slash_without_chapter": false,
		}

	var chapter_name: String = target.substr(0, slash_index).strip_edges()
	var node_name_text: String = target.substr(slash_index + 1).strip_edges()
	var is_external: bool = not chapter_name.is_empty() and chapter_name != "."
	# A slash was found but chapter name is empty — malformed target.
	var slash_without_chapter: bool = chapter_name.is_empty()
	return {
		"chapter_name": chapter_name,
		"node_name_text": node_name_text,
		"is_external": is_external,
		"slash_without_chapter": slash_without_chapter,
	}


static func _invalid_target(
	error: String, chapter_name: String, node_name: StringName, is_external: bool
) -> ANginParsedTopicTarget:
	var result: ANginParsedTopicTarget = ANginParsedTopicTarget.new()
	result.is_valid = false
	result.error = error
	result.chapter_name = chapter_name
	result.node_name = node_name
	result.is_external = is_external
	return result


static func _build_single_definition(
	tag: Dictionary, index: int, local_graph_definition: ANginGraphDefinition
) -> ANginTopicLinkDefinition:
	var definition: ANginTopicLinkDefinition = ANginTopicLinkDefinition.new()
	definition.order_index = index
	definition.link_target = tag["raw_target"]
	definition.display_text = tag["display_text"]
	definition.valid_target = false
	definition.unresolved_reason = ""

	if not tag["is_valid_target"]:
		definition.unresolved_reason = tag["target_error"]
		return definition

	var resolution: ANginTopicResolutionResult = resolve_topic_target(
		local_graph_definition, tag["chapter_name"], tag["node_name"], tag["is_external"]
	)
	definition.valid_target = resolution.node_definition != null
	if not definition.valid_target:
		definition.unresolved_reason = _unresolved_reason_for(tag)

	return definition


static func _unresolved_reason_for(tag: Dictionary) -> String:
	if tag["is_external"]:
		return "Node not found in chapter '%s'" % tag["chapter_name"]
	return "Node not found in current chapter"


static func _single_definitions_equal(
	left: ANginTopicLinkDefinition, right: ANginTopicLinkDefinition
) -> bool:
	if not left and not right:
		return true
	if not left or not right:
		return false
	return (
		left.order_index == right.order_index
		and left.link_target == right.link_target
		and left.display_text == right.display_text
		and left.valid_target == right.valid_target
		and left.unresolved_reason == right.unresolved_reason
	)


static func _render_topic_segment(
	topic_index: int,
	display_text: String,
	entries: Array[ANginRuntimeTopicEntry],
	colors: TopicColors
) -> String:
	var entry: ANginRuntimeTopicEntry = (
		entries[topic_index] if not ANginUtilities.is_out_of_bounds(entries, topic_index) else null
	)

	if not entry or entry.disabled:
		return ANginBBCode.color_wrap(display_text, colors.disabled)

	# Encode the link_target directly so the URL is self-describing and
	# independent of the current position in the graph.
	var url: String = TOPIC_META_PREFIX + entry.link_target
	var link_color: Color = colors.visited if entry.visited else colors.active
	return ANginBBCode.url_color_wrap(display_text, url, link_color)


## Returns the local graph definition for the currently loaded chapter.
## Returns null when no chapter is loaded — never creates a new definition.
static func _read_local_graph_definition() -> ANginGraphDefinition:
	if not ANgin.ChapterManager or not ANgin.ChapterManager.current:
		return null
	var definition: Variant = ANgin.ChapterManager.current.read(
		ANginGraphDefinition.IDENTIFIER, ANginGraphDefinition.IDENTIFIER
	)
	if definition and definition is ANginGraphDefinition:
		return definition as ANginGraphDefinition
	return null


## Notifies the editor that a passage graph node needs to rebuild its UI.
## Uses the signal bus so ANginTopicLinkUtilities has no direct dependency on
## ANginPassageGraphNode.
static func _notify_graph_node_ui_changed(graph_node_definition: ANginGraphNodeDefinition) -> void:
	if not ANgin.SignalBus:
		return
	ANgin.SignalBus.editor_passage_node_ui_invalidated.emit(graph_node_definition)


static func _resolve_external_graph_definition(chapter_name: String) -> ANginGraphDefinition:
	if chapter_name.is_empty() or not ANgin.GameDefinition:
		return null
	var chapter: Variant = ANgin.GameDefinition.get_chapter_by_name(chapter_name)
	if chapter == null or not chapter.has_method("read"):
		return null
	var graph_definition: Variant = chapter.read(
		ANginGraphDefinition.IDENTIFIER, ANginGraphDefinition.IDENTIFIER
	)
	if graph_definition and graph_definition is ANginGraphDefinition:
		return graph_definition as ANginGraphDefinition
	return null

#endregion
