@tool
class_name ANginControlFactory
extends RefCounted
## ANgin Control Factory
##
## Factory for control nodes

#
# Nodes that will be created and initialized with default values
#

# Editor

static func GraphNodeLineEdit(title: String = "<SET TITLE>", placeholder_text: String = "Set Name...") -> LineEdit:
	var line_edit: LineEdit = LineEdit.new()
	line_edit.placeholder_text = placeholder_text
	line_edit.text = title
	line_edit.select_all()
	line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line_edit

static func GraphNodeIcon(texture: Texture) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.texture = texture
	icon.size = ANginTheme.SIZE_ICON
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.set_anchors_preset(TextureRect.LayoutPreset.PRESET_CENTER)
	return icon

static func PreviewTextureRect(texture: Texture = null) -> TextureRect:
	var texture_rect: TextureRect = TextureRect.new()
	texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	texture_rect.set_anchors_preset(TextureRect.LayoutPreset.PRESET_FULL_RECT)
	texture_rect.texture = texture
	return texture_rect

# Runtime

static func RuntimeTextureRect(texture: Texture = null) -> TextureRect:
	var texture_rect: TextureRect = TextureRect.new()
	InitRuntimeTextureRect(texture_rect)
	texture_rect.texture = texture
	return texture_rect

static func RuntimeOverlay(texture: Texture = null) -> TextureRect:
	var texture_rect: TextureRect = RuntimeTextureRect(texture)
	InitRuntimeOverlay(texture_rect)
	return texture_rect

static func RuntimeControl() -> Control:
	var control: Control = Control.new()
	control.set_anchors_preset(Control.LayoutPreset.PRESET_FULL_RECT)
	return control

#
# Nodes that will be initialized and shall not be created here
#

static func InitGraphNodeLocationTextureButton(texture_button: TextureButton) -> void:
	texture_button.size = ANginTheme.SIZE_TEXTURE_MIN
	texture_button.custom_minimum_size = ANginTheme.SIZE_TEXTURE_MIN
	texture_button.ignore_texture_size = true
	texture_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED

static func InitRuntimeTextureRect(texture_rect: TextureRect) -> void:
	texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	texture_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texture_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	texture_rect.set_anchors_preset(TextureRect.LayoutPreset.PRESET_FULL_RECT)

static func InitRuntimeOverlay(texture_rect: TextureRect) -> void:
	texture_rect.use_parent_material = true