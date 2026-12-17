class_name ANginChoiceTextureButton
extends TextureButton
## ANgin Choice Texture Button
##
## A Button that emits hover SFX signals via the SignalBus, so the runtime
## audio controller plays the configured hotspot enter/exit sounds on hover.


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	pressed.connect(_on_pressed)


func _on_mouse_entered() -> void:
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_choice_mouse_entered.emit()


func _on_mouse_exited() -> void:
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_choice_mouse_exited.emit()


func _on_pressed() -> void:
	if ANgin.SignalBus:
		ANgin.SignalBus.runtime_choice_pressed.emit()
