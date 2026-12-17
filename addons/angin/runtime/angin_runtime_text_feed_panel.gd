class_name ANginRuntimeTextFeedPanel
extends PanelContainer

const TYPEWRITER_CHARS_PER_SEC: float = 20.0

@export var _feed_scroll: ScrollContainer
@export var _feed_container: VBoxContainer

var _active_tween: Tween = null
var _active_label: RichTextLabel = null
var _current_topic_entries: Array[ANginRuntimeTopicEntry] = []

signal topic_selected(link_target: String)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _feed_scroll:
		_feed_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_feed_scroll.get_v_scroll_bar().changed.connect(_scroll_feed_to_bottom)


func append_passage(passage: ANginPassageDefinition) -> void:
	var text_value: String = ""
	if passage:
		text_value = passage.text.strip_edges()
	if text_value.is_empty():
		text_value = "..."
	_append_feed_entry(text_value, false, ANginTheme.COLOR_PRIMARY, _current_topic_entries)


func append_player_choice(text_value: String, color: Color = ANginTheme.COLOR_PRIMARY) -> void:
	var normalized_text: String = text_value.strip_edges()
	if normalized_text.is_empty():
		return
	_append_feed_entry(normalized_text, true, color)


func set_topic_entries(topic_entries: Array[ANginRuntimeTopicEntry]) -> void:
	_current_topic_entries = topic_entries.duplicate()


func _append_feed_entry(
	text_value: String,
	is_player: bool,
	color: Color = ANginTheme.COLOR_PRIMARY,
	topic_entries: Array[ANginRuntimeTopicEntry] = []
) -> void:
	if not _feed_container:
		return

	if _feed_container.get_child_count() > 0:
		_feed_container.add_child(HSeparator.new())

	var label: RichTextLabel = _create_feed_entry(text_value, is_player, color, topic_entries)
	_feed_container.add_child(label)

	if _active_tween and _active_tween.is_running():
		_active_tween.kill()
		if is_instance_valid(_active_label):
			_active_label.visible_ratio = 1.0

	var char_count: int = label.get_total_character_count()
	var duration: float = clamp(char_count / TYPEWRITER_CHARS_PER_SEC, 0.2, 8.0)
	_active_label = label
	_active_tween = create_tween()
	_active_tween.tween_property(label, "visible_ratio", 1.0, duration)


func _scroll_feed_to_bottom() -> void:
	if not _feed_scroll:
		return
	var scroll_bar: ScrollBar = _feed_scroll.get_v_scroll_bar()
	if scroll_bar:
		_feed_scroll.scroll_vertical = int(scroll_bar.max_value)


func _create_feed_entry(
	text: String,
	is_player: bool,
	color: Color = ANginTheme.COLOR_PRIMARY,
	topic_entries: Array[ANginRuntimeTopicEntry] = []
) -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	var prefix: String = ("[color=#%s]>[/color] " % color.to_html(false)) if is_player else ""
	var rendered_text: String = (
		ANginTopicLinkUtilities.render_topic_text(text, topic_entries) if not is_player else text
	)
	label.append_text(prefix + rendered_text)
	label.visible_ratio = 0.0
	if not is_player and not topic_entries.is_empty():
		label.meta_clicked.connect(_on_entry_meta_clicked)
	return label


func _on_entry_meta_clicked(meta: Variant) -> void:
	var link_target: String = ANginTopicLinkUtilities.parse_topic_meta(meta)
	if not link_target.is_empty():
		topic_selected.emit(link_target)
