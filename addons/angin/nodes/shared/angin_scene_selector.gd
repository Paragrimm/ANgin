@tool
class_name ANginSceneSelector
extends Control
## ANgin Scene Selector
##
## Allows the user to select a scene

signal scene_changed

@export var selector: ANginSelector

var scene_definition: ANginSceneDefinition


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Signals
	selector.file_selected.connect(_on_file_selected)
	selector.removed.connect(_on_removed)


func init() -> void:
	_init_selector()


func _init_selector() -> void:
	ANginLog.info(["Init Selector"])
	ANginLog.info([scene_definition.scene], 1)
	selector.text = "Scene"
	selector.allowed_file_extensions = ["*.tscn, *.tres, *.res"]
	if scene_definition and scene_definition.scene:
		selector.init(scene_definition)


# Listeners


func _on_file_selected(resource: Resource) -> void:
	if resource is PackedScene:
		scene_definition.scene = resource
	elif resource is ANginSceneDefinition:
		scene_definition = resource


func _on_removed() -> void:
	ANginLog.info(["On Removed"])
	scene_definition.scene = null
	ANginUtilities.save(scene_definition)
