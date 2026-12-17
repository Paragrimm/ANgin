@tool
class_name ANginGraphConnection
extends Resource
## ANgin Graph Connection
##
## Model for the Godot Graph Connection

@export var from_node: StringName
@export var from_port: int
@export var to_node: StringName
@export var to_port: int

func _init(from_node: StringName = &"", from_port: int = 0, to_node: StringName = &"", to_port: int = 0) -> void:
    self.from_node = from_node
    self.from_port = from_port
    self.to_node = to_node
    self.to_port = to_port

static func from(connection: Dictionary) -> ANginGraphConnection:
    if not connection or connection.is_empty(): return
    return ANginGraphConnection.new(connection["from_node"], connection["from_port"], connection["to_node"], connection["to_port"])

func equals(connection: ANginGraphConnection) -> bool:
    if  self.from_node == connection.from_node and \
        self.from_port == connection.from_port and \
        self.to_node == connection.to_node and \
        self.to_port == connection.to_port:
            return true
    return false