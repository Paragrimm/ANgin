@tool
class_name ANginPolygonUtilities
extends RefCounted
## ANgin Polygon Utilities
##
## Static class as library for polygon related utilities

static func scale(polygon: PackedVector2Array, scale: Vector2) -> PackedVector2Array:
	if polygon.size() == 0: return []
	var scaled_polygon: PackedVector2Array = []
	for point: Vector2 in polygon:
		scaled_polygon.append(point * scale)
	return scaled_polygon

static func unscale(polygon: PackedVector2Array, scale: Vector2) -> PackedVector2Array:
	if polygon.size() == 0: return []
	var scaled_polygon: PackedVector2Array = []
	for point: Vector2 in polygon:
		scaled_polygon.append(point / scale)
	return scaled_polygon

static func get_scale(container_size: Vector2, actual_size: Vector2) -> Vector2:
	return container_size / actual_size

static func get_draw_size(container_size: Vector2, texture_size: Vector2) -> Vector2:
	var texture_aspect: float = texture_size.x / texture_size.y
	var container_aspect: float = container_size.x / container_size.y

	var draw_size: Vector2
	if container_aspect > texture_aspect:
		# Control is wider, image is drawn fully vertical
		draw_size.y = container_size.y
		draw_size.x = texture_aspect * container_size.y
	else:
		# Control is higher, image is drawn fully horizontal
		draw_size.x = container_size.x
		draw_size.y = container_size.x / texture_aspect

	var draw_position: Vector2 = (container_size - draw_size) / 2.0
	return draw_size