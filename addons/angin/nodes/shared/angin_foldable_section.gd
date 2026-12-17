@tool
class_name ANginFoldableSection
extends FoldableContainer
## A FoldableContainer with a VBoxContainer inner and helper methods
## for building labeled rows.
##
## Usage:
##   var section := ANginFoldableSection.new("Details", true)
##   parent.add_child(section)
##   section.add_row("BGM:", bgm_selector)
##   section.add_node(my_full_width_widget)

var inner: VBoxContainer


func _init(section_title: String = "", collapsed: bool = false) -> void:
	title = section_title
	folded = collapsed
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner = VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(inner)


## Adds a node directly to the inner VBoxContainer (full width, no label).
func add_node(node: Node) -> void:
	inner.add_child(node)


## Creates a labeled row and adds it to the inner container.
## Returns the row so callers can add extra controls or tweak it.
func add_row(
	label_text: String,
	control: Control,
	label_min_width: int = ANginPropertyRow.DEFAULT_LABEL_MIN_WIDTH
) -> ANginPropertyRow:
	var row := ANginPropertyRow.new(label_text, label_min_width)
	row.add_child(control)
	inner.add_child(row)
	return row
