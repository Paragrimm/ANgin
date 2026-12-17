@tool
class_name ANginRichTextEditor
extends VBoxContainer
## ANgin Rich Text Editor
##
## A toolbar-enhanced TextEdit for authoring BBCode-formatted passage text.
## Provides bold/italic/underline/strikethrough buttons, a colour picker,
## an effects dropdown, BBCode font-size controls, and an editor font-size adjustment.
##
## Adding a new simple tag button: export it, then call
##   _register_tag_button(my_button, "open_tag", "close_tag")
## once in _setup_toolbar(). No other wiring needed.

signal text_changed

#region Exported child nodes

@export var bold_button: Button
@export var italic_button: Button
@export var underline_button: Button
@export var strikethrough_button: Button
@export var link_button: Button
@export var color_picker_button: ColorPickerButton
@export var effects_option: OptionButton
@export var font_size_decrease_button: Button
@export var font_size_label: Label
@export var font_size_increase_button: Button
@export var editor_font_size_decrease_button: Button
@export var editor_font_size_label: Label
@export var editor_font_size_increase_button: Button
@export var text_edit: TextEdit

#endregion

#region Configurable properties

@export var placeholder_text: String = "":
	set(value):
		placeholder_text = value
		if text_edit:
			text_edit.placeholder_text = value

@export var min_height: float = 300.0:
	set(value):
		min_height = value
		if text_edit:
			text_edit.custom_minimum_size.y = value

#endregion

#region Internal types

## Snapshot of the TextEdit's selection or caret position at the moment focus
## left the editor. Toolbar buttons read from this rather than from the live
## TextEdit state, because clicks move focus away before the action fires.
class TextSelection:
	var from_line: int = 0
	var from_col: int = 0
	var to_line: int = 0
	var to_col: int = 0

	## Returns true when the selection is collapsed to a single caret position
	## (i.e. no text is actually selected).
	func is_collapsed() -> bool:
		return from_line == to_line and from_col == to_col

	## Collapses the selection to a single caret position with no range.
	func collapse_to_caret(line: int, col: int) -> void:
		from_line = line
		from_col = col
		to_line = line
		to_col = col

#endregion

#region Internal state

## BBCode font size applied when wrapping selected text with [font_size=N].
var _bbcode_font_size: int = 16

## Visual font size of the TextEdit itself — does not affect exported BBCode.
var _editor_font_size: int = 14

## Last known selection/caret snapshot, captured when the TextEdit loses focus.
var _stored_selection: TextSelection = TextSelection.new()

const _EFFECT_TAGS: Array[String] = ["wave", "tornado", "rainbow", "shake", "pulse", "fade"]
const _EDITOR_FONT_SIZE_SETTING: String = "addons/angin/rich_text_editor_font_size"

var _link_dialog: AcceptDialog = null
var _link_target_edit: LineEdit = null
var _link_label_edit: LineEdit = null

#endregion


func _ready() -> void:
	_setup_toolbar()
	_setup_text_edit()
	_build_link_dialog()


#region Setup

func _setup_toolbar() -> void:
	# Simple tag buttons are registered in one line each — see _register_tag_button.
	_register_tag_button(bold_button, "b", "b")
	_register_tag_button(italic_button, "i", "i")
	_register_tag_button(underline_button, "u", "u")
	_register_tag_button(strikethrough_button, "s", "s")

	# Color and effects need custom handlers because their tag values are dynamic.
	if color_picker_button:
		color_picker_button.popup_closed.connect(_on_color_popup_closed)
	if effects_option:
		_populate_effects()
		effects_option.item_selected.connect(_on_effect_selected)

	# Font size controls adjust _bbcode_font_size and then wrap/update the tag.
	if font_size_decrease_button:
		font_size_decrease_button.pressed.connect(_on_font_size_decrease)
	if font_size_increase_button:
		font_size_increase_button.pressed.connect(_on_font_size_increase)

	# Editor font size only affects the TextEdit's visual appearance, not BBCode output.
	if editor_font_size_decrease_button:
		editor_font_size_decrease_button.pressed.connect(_on_editor_font_size_decrease)
	if editor_font_size_increase_button:
		editor_font_size_increase_button.pressed.connect(_on_editor_font_size_increase)

	if link_button:
		link_button.icon = ANginUtilities.get_editor_icon("ExternalLink")
		link_button.pressed.connect(_on_link_button_pressed)

	_refresh_font_size_label()


func _setup_text_edit() -> void:
	if not text_edit:
		return
	text_edit.text_changed.connect(func() -> void: text_changed.emit())
	# Snapshot the selection on every caret move or selection change.
	# focus_exited would fire too late — Godot clears the selection before
	# that signal, so the snapshot would always be an empty caret.
	text_edit.caret_changed.connect(_store_selection)
	text_edit.custom_minimum_size.y = min_height
	text_edit.placeholder_text = placeholder_text
	_load_editor_font_size()

#endregion

#region Public API


func get_text() -> String:
	return text_edit.text if text_edit else ""


func set_text(value: String) -> void:
	if text_edit:
		text_edit.text = value

#endregion

#region Toolbar registration


## Connects [button] so that pressing it wraps the stored selection in
## [open_tag]...[/close_tag]. For symmetric tags (b, i, u, s) both parameters
## are the same string. For asymmetric ones (e.g. color=#hex / color) they differ.
func _register_tag_button(button: Button, open_tag: String, close_tag: String) -> void:
	if not button:
		return
	button.pressed.connect(func() -> void: _wrap_selection(open_tag, close_tag))

#endregion

#region Toolbar signal handlers


func _on_color_popup_closed() -> void:
	if not color_picker_button:
		return
	var color_hex: String = color_picker_button.color.to_html(false)
	# Use _update_or_wrap so re-picking a color replaces the existing [color] tag
	# rather than nesting a new one inside the old one.
	_update_or_wrap("color", "color=#" + color_hex)


func _on_effect_selected(index: int) -> void:
	if not effects_option or index == 0:
		return
	# index 0 is the placeholder "Text effect..." item, so real tags start at 1.
	var effect_tag_index: int = index - 1
	if effect_tag_index >= 0 and effect_tag_index < _EFFECT_TAGS.size():
		_wrap_selection(_EFFECT_TAGS[effect_tag_index], _EFFECT_TAGS[effect_tag_index])
	effects_option.selected = 0


func _on_font_size_decrease() -> void:
	_bbcode_font_size = maxi(_bbcode_font_size - 2, 6)
	_refresh_font_size_label()
	_update_or_wrap("font_size", "font_size=" + str(_bbcode_font_size))


func _on_font_size_increase() -> void:
	_bbcode_font_size = mini(_bbcode_font_size + 2, 96)
	_refresh_font_size_label()
	_update_or_wrap("font_size", "font_size=" + str(_bbcode_font_size))


func _on_editor_font_size_decrease() -> void:
	_editor_font_size = maxi(_editor_font_size - 2, 8)
	_apply_editor_font_size()
	ProjectSettings.set_setting(_EDITOR_FONT_SIZE_SETTING, _editor_font_size)
	ProjectSettings.save()


func _on_editor_font_size_increase() -> void:
	_editor_font_size = mini(_editor_font_size + 2, 40)
	_apply_editor_font_size()
	ProjectSettings.set_setting(_EDITOR_FONT_SIZE_SETTING, _editor_font_size)
	ProjectSettings.save()


func _on_link_button_pressed() -> void:
	if not _link_dialog:
		return
	var label_prefill: String = ""
	if not _stored_selection.is_collapsed():
		label_prefill = _get_text_in_range(
			_stored_selection.from_line, _stored_selection.from_col,
			_stored_selection.to_line, _stored_selection.to_col
		)
	_link_target_edit.text = ""
	_link_label_edit.text = label_prefill
	_link_dialog.popup_centered()


func _on_link_dialog_confirmed() -> void:
	var link_target: String = _link_target_edit.text.strip_edges()
	if link_target.is_empty():
		return
	var label_text: String = _link_label_edit.text.strip_edges()
	if label_text.is_empty():
		label_text = link_target
	_insert_link_tag(link_target, label_text)

#endregion

#region Internal helpers


## Snapshot the current selection or collapsed caret into _stored_selection.
## Connected to TextEdit.caret_changed — fires on every caret move or selection
## change while the TextEdit has focus, before any focus-loss clears the selection.
func _store_selection() -> void:
	if not text_edit:
		return
	if text_edit.has_selection():
		_stored_selection.from_line = text_edit.get_selection_from_line()
		_stored_selection.from_col = text_edit.get_selection_from_column()
		_stored_selection.to_line = text_edit.get_selection_to_line()
		_stored_selection.to_col = text_edit.get_selection_to_column()
	else:
		_stored_selection.collapse_to_caret(text_edit.get_caret_line(), text_edit.get_caret_column())


func _populate_effects() -> void:
	if not effects_option:
		return
	effects_option.clear()
	effects_option.add_item("Text effect...")
	effects_option.set_item_disabled(0, true)
	for tag: String in _EFFECT_TAGS:
		effects_option.add_item(tag.capitalize())
	effects_option.selected = 0


func _refresh_font_size_label() -> void:
	if font_size_label:
		font_size_label.text = str(_bbcode_font_size)


func _refresh_editor_font_size_label() -> void:
	if editor_font_size_label:
		editor_font_size_label.text = str(_editor_font_size)


func _load_editor_font_size() -> void:
	if ProjectSettings.has_setting(_EDITOR_FONT_SIZE_SETTING):
		_editor_font_size = int(ProjectSettings.get_setting(_EDITOR_FONT_SIZE_SETTING))
	_apply_editor_font_size()


func _apply_editor_font_size() -> void:
	if text_edit:
		text_edit.add_theme_font_size_override(&"font_size", _editor_font_size)
	_refresh_editor_font_size_label()


## Builds the AcceptDialog used by the link button. Called once from _ready().
## The dialog is added as a child so it lives in the scene tree and can popup.
func _build_link_dialog() -> void:
	_link_dialog = AcceptDialog.new()
	_link_dialog.title = "Topic-Link einfügen"
	_link_dialog.min_size = Vector2i(360, 0)
	add_child(_link_dialog)
	_link_dialog.confirmed.connect(_on_link_dialog_confirmed)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	_link_dialog.add_child(content)

	var target_header: Label = Label.new()
	target_header.text = "Ziel-Node (z. B. Topics/Info 1):"
	content.add_child(target_header)

	_link_target_edit = LineEdit.new()
	_link_target_edit.placeholder_text = "NodeName oder Chapter/NodeName"
	content.add_child(_link_target_edit)

	var label_header: Label = Label.new()
	label_header.text = "Anzeige-Text (leer = Ziel-Node):"
	content.add_child(label_header)

	_link_label_edit = LineEdit.new()
	_link_label_edit.placeholder_text = "Anzeige-Text"
	content.add_child(_link_label_edit)


## Inserts a complete [link="target"]label[/link] tag at the stored caret/selection.
## full_tag contains no newlines, so the result is always on from_line.
func _insert_link_tag(link_target: String, label_text: String) -> void:
	if not text_edit:
		return
	var full_tag: String = '[link="%s"]%s[/link]' % [link_target, label_text]
	if not _stored_selection.is_collapsed():
		text_edit.select(
			_stored_selection.from_line, _stored_selection.from_col,
			_stored_selection.to_line, _stored_selection.to_col
		)
	else:
		text_edit.set_caret_line(_stored_selection.from_line)
		text_edit.set_caret_column(_stored_selection.from_col)
	text_edit.insert_text_at_caret(full_tag)
	_stored_selection.to_line = _stored_selection.from_line
	_stored_selection.to_col = _stored_selection.from_col + full_tag.length()
	text_edit.grab_focus()
	text_edit.select(
		_stored_selection.from_line, _stored_selection.from_col,
		_stored_selection.to_line, _stored_selection.to_col
	)


## Reconstructs the text spanning [from_line:from_col] → [to_line:to_col] by
## reading line content directly. This is independent of the live TextEdit
## selection state, which may have changed since _store_selection was called.
func _get_text_in_range(from_line: int, from_col: int, to_line: int, to_col: int) -> String:
	if from_line == to_line:
		return text_edit.get_line(from_line).substr(from_col, to_col - from_col)
	var result: String = text_edit.get_line(from_line).substr(from_col)
	for line_index: int in range(from_line + 1, to_line):
		result += "\n" + text_edit.get_line(line_index)
	result += "\n" + text_edit.get_line(to_line).substr(0, to_col)
	return result

#endregion

#region BBCode wrapping


## Inserts [open_tag]...[/close_tag] around the stored selection.
## With no selection: inserts empty tags at the caret so the cursor lands inside.
## After insertion: updates _stored_selection to cover the full wrapped result
## and re-selects it, so repeated toolbar clicks act on the correct range.
func _wrap_selection(open_tag: String, close_tag: String) -> void:
	if not text_edit:
		return

	var opening_tag: String = "[" + open_tag + "]"
	var closing_tag: String = "[/" + close_tag + "]"

	if _stored_selection.is_collapsed():
		# No text selected — place empty tags at caret so the user can type inside.
		text_edit.deselect()
		text_edit.set_caret_line(_stored_selection.from_line)
		text_edit.set_caret_column(_stored_selection.from_col)
		var wrapped_text: String = opening_tag + closing_tag
		text_edit.insert_text_at_caret(wrapped_text)
		_stored_selection.to_col = _stored_selection.from_col + wrapped_text.length()
	else:
		var selection_content: String = _get_text_in_range(
			_stored_selection.from_line, _stored_selection.from_col,
			_stored_selection.to_line, _stored_selection.to_col
		)
		text_edit.select(
			_stored_selection.from_line, _stored_selection.from_col,
			_stored_selection.to_line, _stored_selection.to_col
		)
		var wrapped_text: String = opening_tag + selection_content + closing_tag
		text_edit.insert_text_at_caret(wrapped_text)
		# For single-line selections, recalculate to_col from scratch.
		# For multi-line, only the closing tag was appended to the last line.
		if _stored_selection.from_line == _stored_selection.to_line:
			_stored_selection.to_col = _stored_selection.from_col + wrapped_text.length()
		else:
			_stored_selection.to_col += closing_tag.length()

	text_edit.grab_focus()
	text_edit.select(
		_stored_selection.from_line, _stored_selection.from_col,
		_stored_selection.to_line, _stored_selection.to_col
	)


## Replaces an existing parametrised tag in the stored selection rather than
## nesting a new one. Use this for tags that carry a value (font_size, color, url…).
## Falls back to _wrap_selection when the selection does not already contain that tag.
##
## tag_name     — base tag name for detection and closing:  "font_size", "color"
## new_open_tag — full opening tag body with the new value: "font_size=18", "color=#ff0000"
func _update_or_wrap(tag_name: String, new_open_tag: String) -> void:
	if not text_edit:
		return
	if not _try_replace_existing_tag(tag_name, new_open_tag):
		_wrap_selection(new_open_tag, tag_name)


## Checks whether the stored selection is exactly one [tag_name=…]…[/tag_name]
## block and, if so, replaces the opening tag's value with new_open_tag in-place.
## Returns true when the replacement was performed, false when it was not applicable.
func _try_replace_existing_tag(tag_name: String, new_open_tag: String) -> bool:
	if _stored_selection.is_collapsed():
		return false

	var selection_content: String = _get_text_in_range(
		_stored_selection.from_line, _stored_selection.from_col,
		_stored_selection.to_line, _stored_selection.to_col
	)
	var closing_tag: String = "[/" + tag_name + "]"

	# The selection must begin with the opening tag and end with the closing tag.
	if not selection_content.begins_with("[" + tag_name) or not selection_content.ends_with(closing_tag):
		return false

	# Find the end of the opening bracket to extract the content between the tags.
	var opening_tag_end: int = selection_content.find("]")
	if opening_tag_end <= 0:
		return false

	var tag_content: String = selection_content.substr(
		opening_tag_end + 1,
		selection_content.length() - opening_tag_end - 1 - closing_tag.length()
	)
	var replacement: String = "[" + new_open_tag + "]" + tag_content + closing_tag

	text_edit.select(
		_stored_selection.from_line, _stored_selection.from_col,
		_stored_selection.to_line, _stored_selection.to_col
	)
	text_edit.insert_text_at_caret(replacement)

	if _stored_selection.from_line == _stored_selection.to_line:
		_stored_selection.to_col = _stored_selection.from_col + replacement.length()

	text_edit.grab_focus()
	text_edit.select(
		_stored_selection.from_line, _stored_selection.from_col,
		_stored_selection.to_line, _stored_selection.to_col
	)
	return true

#endregion
