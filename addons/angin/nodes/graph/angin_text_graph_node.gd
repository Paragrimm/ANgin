@tool
class_name ANginTextGraphNode
extends ANginPassageGraphNode
## ANgin Text Graph Node
##
## Graph node used to author text passages and their success/fail choice routes.

const CONTENT_LABEL_PRESENT_PREFIX: String = "Text: "
const CONTENT_LABEL_EMPTY: String = "Text: (none)"
const CONTENT_LABEL_PREVIEW_LENGTH: int = 28

static var ICON: Texture2D:
	get():
		return ANginUtilities.get_editor_icon("FontItem")
	set(value):
		return

var _content_label: Label


## The base class assumes exactly one child as the content row at index 0 so
## the slot mapping in _init_slots() lines up (input slot + optional direct
## output, then choice rows). The audio variant supplies an ANginAudioSelector
## there; without a counterpart on the text variant every subsequent slot
## (success/fail/add-choice) shifts up by one row. We add a single Label that
## doubles as a "text present" indicator.
func _build_content_row() -> void:
	_content_label = Label.new()
	_content_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_label.clip_text = true
	_content_label.tooltip_text = "Edit text via the Workspace button below."
	add_child(_content_label)
	_refresh_content_label()


func _refresh_content_button() -> void:
	super()
	_refresh_content_label()


func _refresh_content_label() -> void:
	if not _content_label:
		return
	var passage_text: String = _passage_definition.text if _passage_definition else ""
	var stripped: String = passage_text.strip_edges()
	if stripped.is_empty():
		_content_label.text = CONTENT_LABEL_EMPTY
		_content_label.add_theme_color_override("font_color", ANginTheme.COLOR_DISABLED)
		return
	_content_label.text = CONTENT_LABEL_PRESENT_PREFIX + _make_text_preview(stripped)
	_content_label.add_theme_color_override("font_color", ANginTheme.COLOR_TEXT_LIGHT)


func _make_text_preview(stripped_text: String) -> String:
	var single_line: String = stripped_text.replace("\n", " ").replace("\t", " ")
	if single_line.length() <= CONTENT_LABEL_PREVIEW_LENGTH:
		return single_line
	return single_line.substr(0, CONTENT_LABEL_PREVIEW_LENGTH) + "…"


func _get_passage_definition_script() -> GDScript:
	return ANginTextPassageDefinition


func _get_content_editor_script() -> GDScript:
	return ANginTextContentEditor


func _get_content_dialog_title() -> String:
	return "Text Content"


func _get_details_dialog_title() -> String:
	return "Text Details"


func _get_choice_dialog_title() -> String:
	return "Choice Details"


func _get_content_icon_name(_has_content: bool) -> String:
	return "FontItem"


func _configure_new_passage_definition() -> void:
	if _passage_definition:
		_passage_definition.has_direct_output_port = true
