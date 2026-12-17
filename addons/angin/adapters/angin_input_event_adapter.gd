@tool
class_name ANginInputEventAdapter
extends RefCounted

var event: InputEvent
var timestamp: int

func _init(event: InputEvent, timestamp: int) -> void:
    self.event = event
    self.timestamp = timestamp