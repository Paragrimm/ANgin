@tool
class_name ANginConnectionStringAdapter
extends RefCounted
## ANgin Connection String Adapter
##
## Adds a string notation to the existing connection

var connection: ANginGraphConnection
var connection_string: String

func _init(connection: ANginGraphConnection = null, connection_string: String = "") -> void:
	self.connection = connection
	self.connection_string = connection_string

static func to_connection_string(to_node: String, separator: String = "", to_port: int = -1) -> String:
	return "%s%s%s" % [to_node, separator, str(to_port)]