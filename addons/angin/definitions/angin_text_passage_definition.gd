@tool
class_name ANginTextPassageDefinition
extends ANginPassageDefinition
## ANgin Text Passage Definition
##
## Defines a single text passage together with all available choices.

const IDENTIFIER: String = "ANginTextPassageDefinition"


func has_content() -> bool:
	return not text.strip_edges().is_empty()


func get_content_summary() -> String:
	var normalized_text: String = _get_normalized_text()
	if normalized_text.is_empty():
		return ""
	var words: PackedStringArray = normalized_text.split(" ", false)
	var preview_words: Array[String] = []
	for word_index: int in range(mini(words.size(), CONTENT_PREVIEW_WORD_LIMIT)):
		preview_words.append(words[word_index])
	var preview: String = " ".join(preview_words)
	if words.size() > CONTENT_PREVIEW_WORD_LIMIT:
		preview += "..."
	return preview


func get_content_tooltip() -> String:
	return text.strip_edges()
