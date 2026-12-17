class_name ANginContextPath
extends RefCounted

const ARRAY_SEGMENT_PREFIX: String = "["
const ARRAY_SEGMENT_SUFFIX: String = "]"
const _KEY_SEPARATOR: String = "\u001f"


static func encode_array_index(index: int) -> String:
	return "%s%d%s" % [ARRAY_SEGMENT_PREFIX, index, ARRAY_SEGMENT_SUFFIX]


static func is_array_segment(segment: String) -> bool:
	if not segment.begins_with(ARRAY_SEGMENT_PREFIX) or not segment.ends_with(ARRAY_SEGMENT_SUFFIX):
		return false
	var body: String = segment.trim_prefix(ARRAY_SEGMENT_PREFIX).trim_suffix(ARRAY_SEGMENT_SUFFIX)
	return body.is_valid_int()


static func decode_array_index(segment: String) -> int:
	if not is_array_segment(segment):
		return -1
	var body: String = segment.trim_prefix(ARRAY_SEGMENT_PREFIX).trim_suffix(ARRAY_SEGMENT_SUFFIX)
	return int(body)


static func to_key(path: Array[String]) -> String:
	return _KEY_SEPARATOR.join(path)


static func from_key(key: String) -> Array[String]:
	if key.is_empty():
		return []
	var result: Array[String] = []
	for segment: String in key.split(_KEY_SEPARATOR):
		result.append(segment)
	return result


static func parse(path: String) -> Array[String]:
	var source: String = path.strip_edges()
	if source.is_empty():
		return []

	var result: Array[String] = []
	var token: String = ""
	var index: int = 0

	while index < source.length():
		var character: String = source[index]
		match character:
			".":
				_append_parsed_segment(result, token)
				token = ""
			"[":
				_append_parsed_segment(result, token)
				token = ""
				var closing_index: int = source.find(ARRAY_SEGMENT_SUFFIX, index)
				if closing_index == -1:
					token = character
				else:
					var array_segment: String = source.substr(index, closing_index - index + 1)
					array_segment = array_segment.strip_edges()
					if is_array_segment(array_segment):
						result.append(array_segment)
						index = closing_index
					else:
						token = array_segment
						index = closing_index
			_:
				token += character
		index += 1

	_append_parsed_segment(result, token)
	return result


static func starts_with(path: Array[String], prefix: Array[String]) -> bool:
	if prefix.size() > path.size():
		return false
	for index: int in range(prefix.size()):
		if path[index] != prefix[index]:
			return false
	return true


static func is_related(path: Array[String], other_path: Array[String]) -> bool:
	if path.is_empty() or other_path.is_empty():
		return true
	return starts_with(path, other_path) or starts_with(other_path, path)


static func parent(path: Array[String]) -> Array[String]:
	if path.is_empty():
		return []
	return path.slice(0, path.size() - 1)


static func format(path: Array[String]) -> String:
	if path.is_empty():
		return "(root)"
	var result: String = ""
	for segment: String in path:
		if is_array_segment(segment):
			result += segment
			continue
		if not result.is_empty():
			result += "."
		result += segment
	return result


static func _append_parsed_segment(output: Array[String], segment: String) -> void:
	var trimmed: String = segment.strip_edges()
	if trimmed.is_empty():
		return
	output.append(trimmed)
