@tool
class_name ANginTransition
extends RefCounted
## ANgin Transition
##
## This is a library for transitions

enum Type {
	FADE_TO_BLACK,
	FADE_FROM_BLACK,
	CROSS_FADE,
	SLIDE_LEFT,
	SLIDE_RIGHT,
}

const CANVAS_LAYER_NAME: String = "ANginTransitionLayer"
const COLOR_RECT_NAME: String = "ANginTransitionRect"

static func canvas_fade(type: Type, tween_finished_callable: Callable, duration: float) -> bool:
	var scene_tree := Engine.get_main_loop()
	if not scene_tree or not scene_tree is SceneTree:
		return false
	var root: Node = (scene_tree as SceneTree).root
	var canvas_layer := CanvasLayer.new()
	canvas_layer.name = CANVAS_LAYER_NAME
	root.add_child(canvas_layer)
	var rect := ColorRect.new()
	rect.name = COLOR_RECT_NAME
	rect.color = Color(0,0,0, 1.0 if type == ANginTransition.Type.FADE_FROM_BLACK else 0.0)
	rect.anchor_left = 0.0
	rect.anchor_top = 0.0
	rect.anchor_right = 1.0
	rect.anchor_bottom = 1.0
	rect.offset_left = 0
	rect.offset_top = 0
	rect.offset_right = 0
	rect.offset_bottom = 0
	canvas_layer.add_child(rect)
	
	var tween = root.create_tween()
	var start_alpha := rect.color.a
	var end_alpha := 1.0 if type == ANginTransition.Type.FADE_TO_BLACK else 0.0
	tween.tween_property(rect, "color:a", end_alpha, duration)
	tween.finished.connect(func(): canvas_layer.queue_free(), CONNECT_ONE_SHOT)
	tween.finished.connect(tween_finished_callable, CONNECT_ONE_SHOT)
	return true
