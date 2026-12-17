@tool
class_name ANginTheme
extends RefCounted
## ANgin Theme
##
## Provides easy access to everything related theming

## COLORS
# Corporate Design
const COLOR_PRIMARY_LIGHT := Color8(255, 214, 122)  # #FFD67A
const COLOR_PRIMARY := Color8(255, 194, 71)  # #FFC247
const COLOR_ORANGE := Color8(255, 140, 0)  # #FF8C00
const COLOR_COPPER := Color8(138, 79, 0)  # #8A4F00

# Neutral Colors
const COLOR_BG_DARK := Color8(30, 30, 30)  # #1E1E1E
const COLOR_BG := Color8(45, 45, 45)  # #2D2D2D
const COLOR_TEXT_LIGHT := Color8(224, 224, 224)  # #E0E0E0
const COLOR_WHITE := Color8(255, 255, 255)  # #FFFFFF

# Accent Colors
const COLOR_SUCCESS := Color8(76, 175, 80)  # #4CAF50
const COLOR_ERROR := Color8(229, 57, 53)  # #E53935
const COLOR_INFO := Color8(63, 81, 181)  # #3F51B5
## Default color for topic links that the player has already visited.
const COLOR_TOPIC_VISITED := Color8(128, 100, 180)  # #8064B4 — muted indigo

# Editor Colors
const COLOR_TOOLBAR_HOTSPOT := Color8(18, 50, 19)  # #123213
const COLOR_TOOLBAR_CURSOR := Color8(10, 16, 51)  # #0a1033
const COLOR_DISABLED := Color.DARK_GRAY

const COLOR_GRAPH_NODE_BG := Color(0.1, 0.1, 0.1, 0.6)
const COLOR_GRAPH_NODE_BG_SELECTED := Color(0.4, 0.4, 0.4, 0.8)

const COLOR_BORDER_DEFAULT := Color.WHITE_SMOKE

# Game Type Colors
const COLOR_GAME_TYPE_2D := Color8(141, 165, 243)  # #8da5f3
const COLOR_GAME_TYPE_3D := Color8(252, 127, 127)  # #fc7f7f
const COLOR_GAME_TYPE_UI := Color8(142, 239, 151)  # #8eef97

# Color Adjustments
const COLOR_GRAPH_NODE_TITLEBAR_DARKENED_AMOUNT := 0.6
const COLOR_GRAPH_NODE_FOOTER_DARKENED_AMOUNT := 0.75

## Fonts
const FONT_HEADING: String = "res://addons/angin/_assets/GermaniaOne-Regular.ttf"
const FONT_SIZE_H1: int = 18  # Titles, breadcrumb active section
const FONT_SIZE_H2: int = 15  # FoldableContainer-Title, Dialog-Titles
const FONT_SIZE_H3: int = 13  # Sub-Sections, GraphNode-Titles

## Layout
const SIZE_GRAPH_NODE_WIDTH: float = 320.0
const SIZE_TITLEBAR_ICON_BUTTON: Vector2 = Vector2(24, 24)
const SIZE_BREADCRUMB_HEIGHT: float = 30.0
const SIZE_WORKSPACE_INSPECTOR_MIN_WIDTH: float = 300.0

## Icons
const ICON_LOGO: String = "res://addons/angin/_assets/Logo.svg"
const ICON_LOGO_16x16: String = "res://addons/angin/_assets/Logo_16x16.png"
const ICON_LOGO_32x32: String = "res://addons/angin/_assets/Logo_32x32.png"
const ICON_LOGO_WHITE_16x16: String = "res://addons/angin/_assets/Logo_White_16x16.png"

## Sizes
const SIZE_TEXTURE_MIN: Vector2 = Vector2(320, 180)
const SIZE_TEXTURE_MIN_EXPAND_V: Vector2 = Vector2(320, 0)
const SIZE_ICON: Vector2 = Vector2(16, 16)
const SIZE_POLYGON_POINT: Vector2 = Vector2(8, 8)
const SIZE_DIALOG: Vector2i = Vector2i(1270, 768)
const SIZE_BUTTON_HEIGHT: float = 42.0

## Breakpoints
const BREAKPOINT_MOBILE: int = 768

## Spacing
const SPACING_DEFAULT: int = 8
const SPACING_2: int = 16
const SPACING_3: int = 24
const SPACING_4: int = 32
const SPACING_05: int = 4
const SPACING_025: int = 2

## Theme
const THEME: String = "res://addons/angin/_assets/Theme.tres"

const IDENTIFIER: String = "ANginAutoloadTheme"
const SCRIPT_PATH: String = "res://addons/angin/autoloads/angin_theme.gd"

static var theme: Theme


func _enter_tree() -> void:
	if not theme:
		theme = load(THEME)


func _exit_tree() -> void:
	if theme:
		theme = null


static func get_logo() -> Texture2D:
	return load(ICON_LOGO_16x16) as Texture2D


static func get_logo_white() -> Texture2D:
	return load(ICON_LOGO_WHITE_16x16) as Texture2D


## Returns the PNG icon for a GameType ID
static func get_icon_png(game_type_id: StringName) -> Texture2D:
	var config: ANginGameTypesConfig = ANginProjectSettings.get_game_types_config()
	if config:
		return config.get_icon_png(game_type_id)
	return null


## Returns the SVG icon for a GameType ID
static func get_icon_svg(game_type_id: StringName) -> Texture2D:
	var config: ANginGameTypesConfig = ANginProjectSettings.get_game_types_config()
	if config:
		return config.get_icon_svg(game_type_id)
	return null


static func disable(control: Control) -> void:
	control.self_modulate = COLOR_DISABLED


static func disable_multiple(nodes: Array) -> void:
	for node: Node in nodes:
		if not node is Control:
			continue
		var control: Control = node
		disable(control)


static func enable(control: Control) -> void:
	control.self_modulate = COLOR_WHITE


static func enable_multiple(nodes: Array) -> void:
	for node: Node in nodes:
		if not node is Control:
			continue
		var control: Control = node
		enable(control)


static func heading_label(text: String, size: int = FONT_SIZE_H2) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", load(FONT_HEADING))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", COLOR_PRIMARY_LIGHT)
	return label
