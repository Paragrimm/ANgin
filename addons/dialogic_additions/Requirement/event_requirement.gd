@tool
class_name DialogicRequirementEvent
extends DialogicEvent

enum ConditionTypes { IF, ELIF, ELSE }

# Define properties of the event here
var condition_type := ConditionTypes.IF
var condition: String = ""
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

	if condition_type == ConditionTypes.ELSE:
		finish()
		return

	var property_path_array: Array[String] = []
	for part in property_path.split(","):
		# Skip empty segments so an empty path yields [] instead of [""]
		# (consistent with _parse_property_path in angin_dialogic_effect.gd).
		if part != "":
			property_path_array.append(part)

	var requirement_definition: ANginRequirementDefinition = ANginRequirementDefinition.new()
	requirement_definition.property_path = property_path_array
	requirement_definition.operator = operator
	requirement_definition.value = value
	requirement_definition.value_type = value_type

	if not requirement_definition.check(ANgin.GameDefinition.context):
		ANginLog.info(["CHECK FAILED"])
		dialogic.current_event_idx = get_end_branch_index()
	else:
		ANginLog.info([ANgin.GameDefinition.context])
		ANginLog.info(["CHECK PASSED"])

	# This will execute when the event is reached
	finish()  # called to continue with the next event


func _is_branch_starter() -> bool:
	return condition_type == ConditionTypes.IF


#region INITIALIZE
################################################################################
# Set fixed settings of this event
func _init() -> void:
	event_name = "Requirement"
	event_category = "ANgin"
	set_default_color("Color9")
	can_contain_events = true


# return a control node that should show on the END BRANCH node
func _get_end_branch_control() -> Control:
	return (
		load(get_script().resource_path.get_base_dir().path_join("ui_requirement_end.tscn"))
		. instantiate()
	)


#endregion

#region SAVING/LOADING
################################################################################
# func get_shortcode() -> String:
# 	return "requirement"

# func get_shortcode_parameters() -> Dictionary:
# 	return {
# 		"path": {"property": "property_path", "default": ""},
# 		"operator": {"property": "operator", "default": -1},
# 		"value_type": {"property": "value_type", "default": -1},
# 		"value": {"property": "value", "default": null},
# 	}


func to_text() -> String:
	var result_string := ""

	var condition: String = _get_condition_string()

	match condition_type:
		ConditionTypes.IF:
			result_string = "ANgin_if " + condition + ":"
		ConditionTypes.ELIF:
			result_string = "ANgin_elif " + condition + ":"
		ConditionTypes.ELSE:
			result_string = "ANgin_else:"

	return result_string


# if Nested,A 0 1.0:
func from_text(string: String) -> void:
	if string.strip_edges().begins_with("ANgin_if"):
		condition = string.strip_edges().trim_prefix("ANgin_if ").trim_suffix(":").strip_edges()
		condition_type = ConditionTypes.IF
	elif string.strip_edges().begins_with("ANgin_elif"):
		condition = string.strip_edges().trim_prefix("ANgin_elif ").trim_suffix(":").strip_edges()
		condition_type = ConditionTypes.ELIF
	elif string.strip_edges().begins_with("ANgin_else"):
		condition = ""
		condition_type = ConditionTypes.ELSE

	_parse_condition(condition)


func is_valid_event(string: String) -> bool:
	if (
		string.strip_edges() in ["ANgin_if", "ANgin_elif", "ANgin_else"]
		or (
			string.strip_edges().begins_with("ANgin_if ")
			or string.strip_edges().begins_with("ANgin_elif ")
			or string.strip_edges().begins_with("ANgin_else")
		)
	):
		return true
	return false


# You can alternatively overwrite these 3 functions: to_text(), from_text(), is_valid_event()
#endregion

#region EDITOR REPRESENTATION
################################################################################


func build_event_editor() -> void:
	add_header_edit(
		"condition_type",
		ValueType.FIXED_OPTIONS,
		{
			"options":
			[
				{
					"label": "IF",
					"value": ConditionTypes.IF,
				},
				{
					"label": "ELIF",
					"value": ConditionTypes.ELIF,
				},
				{
					"label": "ELSE",
					"value": ConditionTypes.ELSE,
				}
			],
			"disabled": true
		}
	)
	add_header_edit(
		"property_path",
		ValueType.CUSTOM,
		{
			"path": "res://addons/dialogic_additions/Requirement/angin_dialogic_requirement.tscn",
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


func _get_condition_string() -> String:
	return "%s %s %s %s" % [property_path, operator, value, value_type]


func _parse_condition(condition_string: String) -> void:
	ANginLog.info(["Parse Condition"], 2)
	ANginLog.info([condition_string], 3)

	if condition_string.is_empty():
		return

	var parts: PackedStringArray = condition_string.split(" ")
	ANginLog.info([parts], 3)

	if parts.size() < 4:
		ANginLog.warn(
			["Invalid requirement condition format (expected 4 parts): %s" % condition_string]
		)
		return

	property_path = parts[0]
	operator = int(parts[1])
	value_type = int(parts[3])
	value = ANginOperator.coerce_value(parts[2], value_type)
	ANginLog.info([value], 3)
