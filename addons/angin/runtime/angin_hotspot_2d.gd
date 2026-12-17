class_name ANginHotspot2D
extends Area2D
## ANgin Hotspot 2D
##
## This is the node that is responsible for initializing a clickable hotspot based on the hotspot definition

var collision: CollisionPolygon2D = CollisionPolygon2D.new()
var definition: ANginHotspotDefinition

var is_hovering: bool = false

var _scale: Vector2
var _offset: Vector2


func _init(
	hotspot_definition: ANginHotspotDefinition = null,
	scale: Vector2 = Vector2.ONE,
	offset: Vector2 = Vector2.ZERO
) -> void:
	if not hotspot_definition:
		return
	if not hotspot_definition.resource_name.is_empty():
		self.name = hotspot_definition.resource_name
	self.definition = hotspot_definition
	self._scale = scale
	self._offset = offset

	self.monitorable = false
	add_child(self.collision)


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Init
	collision.polygon = ANginPolygonUtilities.scale(definition.polygon, _scale)

	# Signals
	ANgin.InputManager.gui_interact.connect(_on_interact)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


# Listeners


func _on_interact() -> void:
	if not is_hovering:
		return
	ANgin.SignalBus.interact_hotspot.emit(definition)


func _on_mouse_entered():
	ANginLog.debug(["Mouse entered: " + name])
	is_hovering = true
	ANgin.InputManager.cursor = definition.cursor
	ANgin.SignalBus.runtime_hotspot_mouse_entered.emit(definition)


func _on_mouse_exited():
	ANginLog.debug(["Mouse exited: " + name])
	is_hovering = false
	ANgin.InputManager.cursor = null
	ANgin.SignalBus.runtime_hotspot_mouse_exited.emit(definition)
