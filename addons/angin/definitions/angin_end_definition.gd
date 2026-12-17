@tool
class_name ANginEndDefinition
extends ANginDefinition
## ANgin End Definition
##
## Defines the end and serves as sub_definition of a graph node.
##
## A target chapter can be addressed by either:
##   - chapter_index (positional reference into GameDefinition.chapters), or
##   - chapter_name  (lookup by ANginChapterDefinition.resource_name).
##
## When chapter_name is non-empty it wins over chapter_index, which keeps the
## index intact as a fallback for graphs authored before the name field
## existed. Name lookup makes endings robust against chapter reordering.

const IDENTIFIER: String = "ANginEndDefinition"

@export var chapter_index: int = 0
## Resolved by name against ANgin.GameDefinition.chapters at runtime.
## Falls back to chapter_index when empty or unresolved.
@export var chapter_name: String = ""


## Returns the chapter index that should be loaded when this end is reached.
## Prefers chapter_name; falls back to chapter_index when no resolution is
## possible (no GameDefinition loaded or name not found).
func get_target_chapter_index() -> int:
	if chapter_name.is_empty() or not ANgin.GameDefinition:
		return chapter_index
	var resolved_index: int = ANgin.GameDefinition.chapters.find(
		ANgin.GameDefinition.get_chapter_by_name(chapter_name)
	)
	if resolved_index < 0:
		return chapter_index
	return resolved_index
