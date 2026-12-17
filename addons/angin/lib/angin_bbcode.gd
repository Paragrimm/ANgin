@tool
class_name ANginBBCode
extends RefCounted
## Low-level BBCode parsing and generation utilities.
##
## Handles [link="..."]...[/link] tag discovery and BBCode string formatting.
## Topic-level semantics (target resolution, definition building) live in
## ANginTopicLinkUtilities.

## Opening prefix for ANgin link tags.
const LINK_TAG_OPEN_PREFIX: String = "[link"
## Closing tag for ANgin link tags.
const LINK_TAG_CLOSE: String = "[/link]"

const _LINK_HEADER_PATTERN: String = "^link\\s*=\\s*\"([^\"]+)\"\\s*$"

static var _link_header_regex: RegEx


## Finds all [link="..."]...[/link] occurrences in [text] and returns them in
## source order. Each item contains:
## - start_index / end_index (end is exclusive)
## - raw_target / display_text
## Does NOT resolve targets — callers apply their own semantics.
static func find_link_tags(text: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if text.is_empty():
		return result

	_ensure_link_header_regex()

	var search_from: int = 0
	while true:
		var open_index: int = text.find(LINK_TAG_OPEN_PREFIX, search_from)
		if open_index < 0:
			break
		var tag: Dictionary = _try_parse_tag_at(text, open_index)
		if tag.is_empty():
			search_from = open_index + 1
			continue
		result.append(tag)
		search_from = tag["end_index"]

	return result


## Wraps [display_text] in a BBCode [color] tag using [color].
static func color_wrap(display_text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), display_text]


## Wraps [display_text] as a clickable [url] tag enclosed in a [color] tag.
static func url_color_wrap(display_text: String, url: String, color: Color) -> String:
	return "[color=#%s][url=%s]%s[/url][/color]" % [color.to_html(false), url, display_text]


## Encodes an integer value into a prefixed meta string suitable for a [url] value.
## Decode with [meta_decode_int] using the same prefix.
static func meta_encode(prefix: String, value: int) -> String:
	return "%s%d" % [prefix, value]


## Decodes an integer from a meta value that was encoded with [meta_encode].
## Returns -1 when [meta] does not begin with [prefix] or is not a valid integer.
static func meta_decode_int(meta: Variant, prefix: String) -> int:
	var meta_string: String = str(meta)
	if not meta_string.begins_with(prefix):
		return -1
	var suffix: String = meta_string.substr(prefix.length())
	if suffix.is_empty() or not suffix.is_valid_int():
		return -1
	return int(suffix)


static func _ensure_link_header_regex() -> void:
	if _link_header_regex:
		return
	_link_header_regex = RegEx.new()
	_link_header_regex.compile(_LINK_HEADER_PATTERN)


static func _try_parse_tag_at(text: String, open_index: int) -> Dictionary:
	var header_end_index: int = text.find("]", open_index)
	if header_end_index < 0:
		return {}

	var header: String = text.substr(open_index + 1, header_end_index - open_index - 1)
	var header_match: RegExMatch = _link_header_regex.search(header)
	if header_match == null:
		return {}

	var close_index: int = text.find(LINK_TAG_CLOSE, header_end_index + 1)
	if close_index < 0:
		return {}

	var raw_target: String = header_match.get_string(1).strip_edges()
	var display_text: String = text.substr(header_end_index + 1, close_index - header_end_index - 1)
	return {
		"start_index": open_index,
		"end_index": close_index + LINK_TAG_CLOSE.length(),
		"raw_target": raw_target,
		"display_text": display_text,
	}
