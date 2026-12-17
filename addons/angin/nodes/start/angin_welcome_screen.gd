@tool
class_name ANginWelcomeScreen
extends ANginMainScreenContent
## ANgin Welcome Screen
##
## Shown on the first launch of the plugin (or until the user hides it).
## Presents branding, links, and a "don't show again" checkbox.

const IDENTIFIER: String = "ANginWelcomeScreen"

const _URL_EMAIL: String = "mailto:contact@angin.tools"
const _URL_WEBSITE: String = "https://angin.tools"
const _URL_DOCS: String = "https://angin.tools"

static var instance: ANginWelcomeScreen = null


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	_build_ui()


func activate() -> void:
	ANgin.DockManager.hide_all_docks()


func deactivate() -> void:
	ANgin.DockManager.hide_all_docks()


func get_breadcrumb_segments() -> Array[Dictionary]:
	return [{"label": "ANgin", "callable": Callable()}]


func _build_ui() -> void:
	# Outer scroll so content is reachable on small screens
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	# Horizontal centering via spacers
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(row)

	var _left := Control.new()
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_left)

	# Content column — fixed width for readability
	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(560, 0)
	content.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_theme_constant_override("separation", ANginTheme.SPACING_2)
	row.add_child(content)

	var _right := Control.new()
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_right)

	# ---- Top padding ----
	var top_pad := Control.new()
	top_pad.custom_minimum_size = Vector2(0, ANginTheme.SPACING_4)
	content.add_child(top_pad)

	# ---- Header row: Logo + Title ----
	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", ANginTheme.SPACING_2)
	content.add_child(header)

	var logo := TextureRect.new()
	logo.texture = load(ANginTheme.ICON_LOGO) as Texture2D
	logo.custom_minimum_size = Vector2(64, 64)
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(logo)

	var title := Label.new()
	title.text = "Welcome to ANgin!"
	title.add_theme_font_override("font", load(ANginTheme.FONT_HEADING))
	title.add_theme_font_size_override("font_size", 26)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)

	# ---- Body text ----
	var body := Label.new()
	body.text = (
		"This is the first exclusive test version of ANgin. "
		+ "Contact me with any feedback on QoL improvements, bugs, and anything else.\n\n"
		+ "This test version is free to use. I will use the test phase to polish the addon "
		+ "and prepare it for its first commercial beta release later this year."
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(body)

	# ---- Links row ----
	var links := HBoxContainer.new()
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	links.add_theme_constant_override("separation", ANginTheme.SPACING_2)
	content.add_child(links)

	_add_link_button(links, "Contact Email", _URL_EMAIL)
	_add_link_button(links, "Website", _URL_WEBSITE)
	_add_link_button(links, "Documentation", _URL_DOCS)

	# ---- Version ----
	var ver_string := _read_plugin_version()
	var version := Label.new()
	version.text = "Version: %s" % (ver_string if not ver_string.is_empty() else "dev")
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_color_override("font_color", ANginTheme.COLOR_PRIMARY)
	content.add_child(version)

	# ---- Separator ----
	var sep := HSeparator.new()
	content.add_child(sep)

	# ---- "Don't show again" checkbox ----
	var checkbox := CheckBox.new()
	checkbox.text = "Don't show this again"
	checkbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	checkbox.button_pressed = ANginProjectSettings.get_setting(
		ANginProjectSettings.SETTING_EDITOR_HIDE_WELCOME_SCREEN, false
	)
	checkbox.toggled.connect(_on_hide_toggled)
	content.add_child(checkbox)

	# ---- Get Started button ----
	var start_btn := Button.new()
	start_btn.text = "Get Started  →"
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.pressed.connect(_on_get_started)
	content.add_child(start_btn)

	# ---- Bottom padding ----
	var bot_pad := Control.new()
	bot_pad.custom_minimum_size = Vector2(0, ANginTheme.SPACING_4)
	content.add_child(bot_pad)


func _add_link_button(parent: Control, label: String, url: String) -> void:
	var btn := LinkButton.new()
	btn.text = label
	btn.pressed.connect(func(): OS.shell_open(url))
	parent.add_child(btn)


func _on_hide_toggled(pressed: bool) -> void:
	ANginProjectSettings.set_setting(
		ANginProjectSettings.SETTING_EDITOR_HIDE_WELCOME_SCREEN, pressed
	)
	ANginProjectSettings.save()


func _on_get_started() -> void:
	ANgin.main_screen.container.transition_to(ANginProjectOverview.IDENTIFIER)


static func _read_plugin_version() -> String:
	var cfg := ConfigFile.new()
	if cfg.load("res://addons/angin/plugin.cfg") != OK:
		return ""
	return cfg.get_value("plugin", "version", "")
