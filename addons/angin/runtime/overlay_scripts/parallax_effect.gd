
extends Control

# --- constants (tunable defaults) ------------------------------------------------
const DEFAULT_MOVE_FORCE: float = 4.0
const DEFAULT_SMOOTHING: float = 8.0
const DEFAULT_MAX_OFFSET: Vector2 = Vector2(400, 400)
const DEFAULT_EXTRA_MARGIN: float = 0.05 # 5% extra margin to avoid seams

# multiplier used to convert normalized [-1,1] mouse to pixel offset when
# computing required cover (we already multiply by index elsewhere)
const EDGE_PADDING_MULTIPLIER: float = 2.0


@export var move_force: float = DEFAULT_MOVE_FORCE
@export var smoothing: float = DEFAULT_SMOOTHING
@export var max_offset: Vector2 = DEFAULT_MAX_OFFSET
@export var ensure_cover: bool = true
@export var extra_margin_percent: float = DEFAULT_EXTRA_MARGIN

var index: int = 1
var base_position: Vector2
var base_rect_size: Vector2
var last_viewport_size: Vector2 = Vector2.ZERO

func _ready() -> void:
	index = get_index() + 1
	base_position = position
	base_rect_size = size
	# initial ensure cover
	if ensure_cover:
		_ensure_cover()

func _process(delta: float) -> void:
	# safety
	var screen_rect: Rect2 = get_viewport_rect()
	var half_size: Vector2 = screen_rect.size * 0.5
	if half_size.x <= 0 or half_size.y <= 0:
		return

	# recalc scale if viewport resized
	if ensure_cover and screen_rect.size != last_viewport_size:
		_ensure_cover()

	# normalized mouse offset in range [-1, 1]
	var mouse_pos: Vector2 = get_global_mouse_position()
	var normalized: Vector2 = (mouse_pos - half_size) / half_size
	normalized.x = clamp(normalized.x, -1.0, 1.0)
	normalized.y = clamp(normalized.y, -1.0, 1.0)

	# target offset increases with index (higher index -> appears closer -> moves more)
	var raw_offset: Vector2 = normalized * move_force * float(index)
	var target_offset: Vector2 = Vector2(
		clamp(raw_offset.x, -max_offset.x, max_offset.x),
		clamp(raw_offset.y, -max_offset.y, max_offset.y)
	)

	var target: Vector2 = base_position + target_offset
	# smooth movement using linear interpolation; clamp lerp factor
	var t: float = clamp(delta * smoothing, 0.0, 1.0)
	position = position.lerp(target, t)


func _ensure_cover() -> void:
	# make sure the control is scaled uniformly so that, when shifted by the maximum
	# parallax offset for this layer, the viewport is still covered (no visible seams)
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 0 or vp_size.y <= 0:
		return

	# effective maximum offset for this layer (clamped by max_offset)
	var eff_max_x: float = min(move_force * float(index), max_offset.x)
	var eff_max_y: float = min(move_force * float(index), max_offset.y)

	# required pixel size to cover viewport even when shifted to edge
	var required_width: float = vp_size.x + EDGE_PADDING_MULTIPLIER * abs(eff_max_x)
	var required_height: float = vp_size.y + EDGE_PADDING_MULTIPLIER * abs(eff_max_y)
	# add an extra margin
	required_width *= 1.0 + extra_margin_percent
	required_height *= 1.0 + extra_margin_percent

	# base_rect_size is the unscaled rect size of this Control
	if base_rect_size.x <= 0 or base_rect_size.y <= 0:
		base_rect_size = size
		if base_rect_size.x <= 0 or base_rect_size.y <= 0:
			return

	var scale_x: float = required_width / base_rect_size.x
	var scale_y: float = required_height / base_rect_size.y

	# use uniform scale to preserve aspect ratio
	var uniform: float = max(scale_x, scale_y)
	scale = Vector2(uniform, uniform)

	# compute base_position so the scaled control is centered in the viewport
	# this ensures the maximum offset is available in all directions symmetrically
	var scaled_size: Vector2 = base_rect_size * uniform
	var vp_pos: Vector2 = get_viewport_rect().position
	base_position = vp_pos + (vp_size - scaled_size) * 0.5
	# apply immediately so visual position matches base_position
	position = base_position

	last_viewport_size = vp_size
