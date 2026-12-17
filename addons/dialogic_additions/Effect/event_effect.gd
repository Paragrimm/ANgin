@tool
class_name DialogicEffectEvent
extends DialogicEvent

# Define properties of the event here
var property_path: String = ""
var operator: int = -1
var value_type: int = -1
var value: Variant = null


func _execute() -> void:
	ANginLog.info(["Execute:"])
	ANginLog.info([property_path], 1)
	ANginLog.info([operator], 1)
	ANginLog.info([value_type], 1)
	ANginLog.info([value], 1)

	var property_path_array: Array[String] = []
	for part in property_path.split(","):
		# Skip empty segments so an empty path yields [] instead of [""]
		# (consistent with _parse_property_path in angin_dialogic_effect.gd).
		if part != "":
			property_path_array.append(part)

	var effect_definition: ANginEffectDefinition = ANginEffectDefinition.new()
	effect_definition.property_path = property_path_array
	effect_definition.operator = operator
	effect_definition.value = value
	effect_definition.value_type = value_type

	effect_definition.apply(ANgin.ChapterManager.get_context())
	ANginLog.info([ANgin.ChapterManager.get_context()])

	# This will execute when the event is reached
	finish()  # called to continue with the next event


#region INITIALIZE
################################################################################
# Set fixed settings of this event
func _init() -> void:
	event_name = "Effect"
	event_category = "ANgin"
	set_default_color("Color9")


#endregion


#region SAVING/LOADING
################################################################################
func get_shortcode() -> String:
	return "effect"


func get_shortcode_parameters() -> Dictionary:
	return {
		"path": {"property": "property_path", "default": ""},
		"operator": {"property": "operator", "default": -1},
		"value_type": {"property": "value_type", "default": -1},
		"value": {"property": "value", "default": null},
	}


# You can alternatively overwrite these 3 functions: to_text(), from_text(), is_valid_event()
#endregion

#region EDITOR REPRESENTATION
################################################################################


func build_event_editor() -> void:
	add_header_label("E:")
	add_header_edit(
		"property_path",
		ValueType.CUSTOM,
		{
			"path": "res://addons/dialogic_additions/Effect/angin_dialogic_effect.tscn",
			"data":
			{
				"property_path": property_path,
				"operator": operator,
				"value_type": value_type,
				"value": value,
			},
		}
	)


func _get_icon() -> Resource:
	return load(ANgin.ThemeLib.ICON_LOGO)

#endregion
