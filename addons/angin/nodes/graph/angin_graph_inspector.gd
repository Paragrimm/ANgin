@tool
class_name ANginGraphInspector
extends Control
## ANgin Graph Inspector
##
## An inspector that will be added to a dock in the editor.
## This inspector serves as UI for the ANginGraphDefinition

const IDENTIFIER: String = "ANginGraphInspector"
const DOCK_SLOT: EditorPlugin.DockSlot = EditorPlugin.DOCK_SLOT_RIGHT_UL
static var ICON: Texture2D:
	get():
		return ANginUtilities.get_editor_icon("Control")
	set(value):
		return

static var instance: ANginGraphInspector = null

var definition: ANginGraphDefinition:
	get():
		return (
			ANginUtilities.definition_get_or_create(
				ANginGraphDefinition.IDENTIFIER, ANginGraphDefinition
			)
			as ANginGraphDefinition
		)
	set(value):
		ANginUtilities.definition_update(ANginGraphDefinition.IDENTIFIER, value)

var node_type_container: ANginAvailableNodeTypes

var inspector: ANginInspector


func _init() -> void:
	# Always update instance - old one may be freed on plugin reload
	instance = self

	set_anchors_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	inspector = ANginInspector.new()
	inspector.state.name = IDENTIFIER
	inspector.add_child(self)


func _ready() -> void:
	# Init
	init()

	# Signals
	ANgin.SignalBus.connect_if("editor_chapter_loaded", _on_chapter_loaded, CONNECT_DEFERRED)
	ANgin.SignalBus.connect_if("editor_chapter_unloaded", _on_chapter_unloaded, CONNECT_DEFERRED)


func _exit_tree() -> void:
	if instance == self:
		instance = null


func init() -> void:
	ANginLog.debug(["ANginGraphInspector.init: Starting"])
	if is_instance_valid(node_type_container) and has_node(str(node_type_container.name)):
		ANginLog.debug(["ANginGraphInspector.init: Reusing existing node_type_container"])
		node_type_container.init_tree(definition)
		return
	ANginLog.debug(["ANginGraphInspector.init: Creating new node_type_container"])
	node_type_container = ANginUtilities.scene(ANginAvailableNodeTypes)
	node_type_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	node_type_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node_type_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node_type_container.set_text("Node Types")
	ANginLog.debug(["ANginGraphInspector.init: Calling init_tree on node_type_container"])
	node_type_container.init_tree(definition)

	ANginLog.debug(["ANginGraphInspector.init: Adding node_type_container as child"])
	add_child(node_type_container)
	ANginLog.debug(["ANginGraphInspector.init: Finished"])


func _on_chapter_loaded() -> void:
	ANginLog.debug(["ANginGraphInspector._on_chapter_loaded: Starting"])
	ANginUtilities.free_children_of(self)
	ANginLog.debug(["ANginGraphInspector._on_chapter_loaded: After free_children_of"])
	init()
	ANginLog.debug(["ANginGraphInspector._on_chapter_loaded: Finished"])


func _on_chapter_unloaded() -> void:
	ANginLog.debug(["ANginGraphInspector._on_chapter_unloaded: Starting"])
	ANginUtilities.free_children_of(self)
	ANginLog.debug(["ANginGraphInspector._on_chapter_unloaded: Finished"])
