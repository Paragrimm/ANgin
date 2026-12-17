@tool
class_name ANginAutoHotspotMeta
extends Resource
## ANgin Auto Hotspot Meta
##
## Stores automation metadata for generated hotspots.

const CUSTOM_KEY: StringName = &"angin_auto_hotspot"

@export var hotspot_type: StringName = &""
@export var source_from_node: StringName = &""
@export var source_from_port: int = -1
@export var source_to_node: StringName = &""
@export var source_to_port: int = -1
@export var polygon_auto: bool = true
@export var cursor_auto: bool = true


func matches_source(connection: ANginGraphConnection) -> bool:
	if not connection:
		return false
	return (
		source_from_node == connection.from_node
		and source_from_port == connection.from_port
		and source_to_node == connection.to_node
		and source_to_port == connection.to_port
	)
