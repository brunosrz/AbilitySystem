extends Panel

const UIStyle = preload("res://scripts/ui/common/interface_style.gd")

const _ACTIVE_MODULATE_COLOR: Color = Color(0.56, 0.77, 0.84, 0.18)
const _INACTIVE_MODULATE_COLOR: Color = Color(0.39, 0.39, 0.39, 0.0)

var _tooltip_texts: Dictionary = {
	"VideoButton": "Configurações de vídeo.",
	"AudioButton": "Configurações de áudio.",
	"LanguageButton": "Configurações de idioma.",
	"InputMapButton": "Configurações de mapeamento de teclas.",
	"BackButton": "Volta para o menu anterior.",
	"ApplyButton": "Salva as configurações e volta para o menu anterior.",
}
var _category_modulates: Array[ColorRect]
var _saved_settings: Dictionary = {}
var _saved_inputs: Dictionary = {}
var _refresh_elapsed := 0.0

@onready var _box: Control = $PanelContainer/Margin/Box

@onready var _label_container: Control = _box.get_node("UPButtons/LabelContainer")
@onready var _video_label: Label = _label_container.get_node("VideoLabel")
@onready var _audio_label: Label = _label_container.get_node("AudioLabel")
var _account_button: Button
var _account_panel: VBoxContainer
var _account_label: Label
var _returning_from_account := false

@onready var _language_label: Label = _label_container.get_node("LanguageLabel")
@onready var _input_map_label: Label = _label_container.get_node("InputMapLabel")

@onready var _content: Control = _box.get_node("ContentHBox/ScrollContent/CategoryContent")
@onready var _video_settings_panel: Control = _content.get_node("VideoSettings")
@onready var _audio_settings_panel: Control = _content.get_node("AudioSettings")
@onready var _input_map_settings_panel: Control = _content.get_node("InputMapSettings")
@onready var _language_settings_panel: Control = _content.get_node("LanguageSettings")

@onready var _category_list: Control = _box.get_node("ContentHBox/ScrollList/CategoryList")
@onready var _video_button: Button = _category_list.get_node("VideoButton")
@onready var _audio_button: Button = _category_list.get_node("AudioButton")
@onready var _input_map_button: Button = _category_list.get_node("InputMapButton")
@onready var _language_button: Button = _category_list.get_node("LanguageButton")

@onready var _back_button: Button = _box.get_node("BottomButtonsContainer/BackButton")
@onready var _apply_button: Button = _box.get_node("BottomButtonsContainer/ApplyButton")

@onready var _video_modulate: ColorRect = _video_button.get_node("VideoModulate")
@onready var _audio_modulate: ColorRect = _audio_button.get_node("AudioModulate")
@onready var _input_modulate: ColorRect = _input_map_button.get_node("InputModulate")
@onready var _language_modulate: ColorRect = _language_button.get_node("LanguageModulate")


func _ready() -> void:
	# One content surface over the illustrated background.
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var panel := $PanelContainer as PanelContainer
	UIStyle.apply_glass(panel)
	# ScrollContainer has its own theme panel. Keep it transparent and pad its
	# content and category list independently of the outer panel.
	var scroll_content := $PanelContainer/Margin/Box/ContentHBox/ScrollContent as ScrollContainer
	var scroll_list := $PanelContainer/Margin/Box/ContentHBox/ScrollList as ScrollContainer
	for scroll in [scroll_content, scroll_list]:
		# Clip scrolling controls to the viewport, keeping the footer outside it.
		scroll.clip_contents = true
		scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var content_margin := MarginContainer.new()
	content_margin.name = "ContentMargin"
	for side in ["left", "right", "top", "bottom"]:
		content_margin.add_theme_constant_override("margin_" + side, 16)
	var category_content := scroll_content.get_node("CategoryContent")
	scroll_content.remove_child(category_content)
	scroll_content.add_child(content_margin)
	content_margin.add_child(category_content)
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list_margin := MarginContainer.new()
	list_margin.name = "ListMargin"
	for side in ["left", "right", "top", "bottom"]:
		list_margin.add_theme_constant_override("margin_" + side, 18)
	var category_list := scroll_list.get_node("CategoryList")
	scroll_list.remove_child(category_list)
	scroll_list.add_child(list_margin)
	list_margin.add_child(category_list)
	var margin := $PanelContainer/Margin as MarginContainer
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	_build_account_category(category_list, category_content)
	for button: Button in [_video_button, _audio_button, _input_map_button, _language_button, _account_button]:
		button.focus_mode = Control.FOCUS_ALL
		UIStyle.button_style(button)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_stylebox_override("pressed", UIStyle.box(Color("#46565e"), UIStyle.BORDER, 8))
		button.add_theme_stylebox_override("hover_pressed", UIStyle.box(Color("#46565e"), UIStyle.BORDER, 8))
	# Wheel scrolling belongs to the content area. Do not let it change a selector
	# or slider while the user is scrolling through settings.
	for control in _content.find_children("*", "Control", true, false):
		if control is OptionButton or control is Range:
			control.gui_input.connect(_prevent_wheel_edit.bind(control))
	# Footer actions retain a visible surface in every state.
	UIStyle.button_style(_back_button)
	UIStyle.button_style(_apply_button)
	for button: Button in [_back_button, _apply_button]:
		button.add_theme_stylebox_override("pressed", UIStyle.box(Color("#39434a"), UIStyle.FOCUS, 8))
	visibility_changed.connect(_on_visibility_changed)
	GlobalEvents.setting_changed.connect(_on_options_edited)
	GlobalEvents.language_changed.connect(_on_options_edited)
	_apply_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_apply_button.custom_minimum_size.x = 160
	_back_button.custom_minimum_size.x = 160
	$PanelContainer/Margin/Box/BottomButtonsContainer/VSeparator.hide()
	$PanelContainer/Margin/Box/ContentHBox/VSeparator.hide()
	GlobalEvents.game_state_updated.connect(_on_game_state_updated)

	_category_modulates = [_video_modulate, _audio_modulate, _input_modulate, _language_modulate]
	_account_button.pressed.connect(_show_account)

	_video_button.mouse_entered.connect(_on_button_mouse_entered.bind(_video_button))
	_audio_button.mouse_entered.connect(_on_button_mouse_entered.bind(_audio_button))
	_language_button.mouse_entered.connect(_on_button_mouse_entered.bind(_language_button))
	_input_map_button.mouse_entered.connect(_on_button_mouse_entered.bind(_input_map_button))
	_back_button.mouse_entered.connect(_on_button_mouse_entered.bind(_back_button))
	_apply_button.mouse_entered.connect(_on_button_mouse_entered.bind(_apply_button))

	_video_button.mouse_exited.connect(_on_button_mouse_exited)
	_audio_button.mouse_exited.connect(_on_button_mouse_exited)
	_language_button.mouse_exited.connect(_on_button_mouse_exited)
	_input_map_button.mouse_exited.connect(_on_button_mouse_exited)
	_back_button.mouse_exited.connect(_on_button_mouse_exited)
	_apply_button.mouse_exited.connect(_on_button_mouse_exited)

	GlobalEvents.loading_settings_changed.connect(_on_loading_settings_changed)
	GlobalEvents.loading_language_changed.connect(_on_loading_language_changed)

	GlobalEvents.request_loading_settings_changed.emit()
	GlobalEvents.request_loading_language_changed.emit()

	_update_category_buttons_modulate(_video_modulate)


func _build_account_category(category_list: Control, category_content: Control) -> void:
	_account_button = preload("res://scenes/ui/components/animated_menu_button.tscn").instantiate() as Button
	_account_button.name = "AccountButton"
	_account_button.set("compact", true)
	_account_button.toggle_mode = true
	_account_button.button_group = _video_button.button_group
	_account_button.text = "GAME_ACCOUNT"
	category_list.add_child(_account_button)
	category_list.move_child(_account_button, category_list.get_child_count() - 2)
	_account_panel = VBoxContainer.new()
	_account_panel.name = "AccountSettings"
	_account_panel.hide()
	category_content.add_child(_account_panel)
	_account_label = Label.new()
	_account_panel.add_child(_account_label)
	var open := Button.new()
	open.text = "GAME_ACCOUNT"
	open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UIStyle.button_style(open)
	open.pressed.connect(_open_account)
	_account_panel.add_child(open)


func _show_account() -> void:
	_show_category(false, false, false, false)
	_account_panel.show()
	_account_button.set_pressed_no_signal(true)
	_account_label.text = tr("GAME_CONNECTED") % GameManager.username if GameManager.session != null else tr("GAME_ONLINE_WELCOME")


func _open_account() -> void:
	GameManager.flow_return_to_settings = true
	GameManager.requested_view = "profile" if GameManager.session != null else "auth"
	GameManager.navigate_flow(GameManager.requested_view, true)
	GameManager.set_game_state({"new_state": "FLOW", "reason": "account_from_settings"})
	GlobalEvents.scene_push_requested.emit("res://scenes/ui/online_flow.tscn")


func _prevent_wheel_edit(event: InputEvent, control: Control) -> void:
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		# Forward wheel events to the enclosing scroll container.
		var scroll := $PanelContainer/Margin/Box/ContentHBox/ScrollContent as ScrollContainer
		if event.pressed:
			var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0
			scroll.scroll_vertical += int(direction * 48.0 * event.factor)
		control.accept_event()


func _on_visibility_changed() -> void:
	if visible and is_node_ready():
		_saved_settings = SettingsManager.settings.duplicate(true)
		_saved_inputs = _capture_inputs()
		_refresh_apply_style()


func _capture_inputs() -> Dictionary:
	var result := {}
	for action in InputMap.get_actions():
		if not str(action).begins_with("ui_"):
			var events: Array[String] = []
			for event in InputMap.action_get_events(action):
				events.append(event.as_text())
			result[action] = events
	return result


func _on_options_edited(_change: Dictionary) -> void:
	# SettingsManager receives the same signal and updates its values synchronously.
	_refresh_apply_style.call_deferred()


func _process(delta: float) -> void:
	if visible:
		_refresh_elapsed += delta
		if _refresh_elapsed >= 0.2:
			_refresh_elapsed = 0.0
			_refresh_apply_style()


func _refresh_apply_style() -> void:
	var changed := SettingsManager.settings != _saved_settings or _capture_inputs() != _saved_inputs
	if _apply_button.get_meta("pending", false) == changed:
		return
	_apply_button.set_meta("pending", changed)
	if changed:
		var normal := UIStyle.box(Color("#786044"), UIStyle.ACCENT, 8)
		_apply_button.add_theme_stylebox_override("normal", normal)
		_apply_button.add_theme_color_override("font_color", Color("#fff1d9"))
	else:
		_apply_button.add_theme_stylebox_override("normal", UIStyle.control_surface())
		_apply_button.add_theme_color_override("font_color", UIStyle.TEXT)


func _update_category_buttons_modulate(active_modulate: ColorRect) -> void:
	for modulate_rect in _category_modulates:
		modulate_rect.visible = false
		var button := modulate_rect.get_parent() as Button
		button.button_pressed = modulate_rect == active_modulate


func _on_loading_settings_changed(settings_data: Dictionary) -> void:
	if _video_settings_panel.has_method("_update_ui"):
		_video_settings_panel._update_ui(settings_data.get("video", {}))
	if _audio_settings_panel.has_method("_update_ui"):
		_audio_settings_panel._update_ui(settings_data.get("audio", {}))


func _on_loading_language_changed(language_data: Dictionary) -> void:
	if _language_settings_panel.has_method("_update_ui"):
		_language_settings_panel._update_ui(language_data.get("language", {}))


func _show_category(
	video_visible: bool, audio_visible: bool, input_map_visible: bool, language_visible: bool
) -> void:
	_account_panel.hide()
	_account_button.set_pressed_no_signal(false)
	_video_settings_panel.visible = video_visible
	_audio_settings_panel.visible = audio_visible
	_input_map_settings_panel.visible = input_map_visible
	_language_settings_panel.visible = language_visible
	_video_label.visible = video_visible
	_audio_label.visible = audio_visible
	_input_map_label.visible = input_map_visible
	_language_label.visible = language_visible


func _on_video_button_pressed() -> void:
	_show_category(true, false, false, false)
	_update_category_buttons_modulate(_video_modulate)


func _on_audio_button_pressed() -> void:
	_show_category(false, true, false, false)
	_update_category_buttons_modulate(_audio_modulate)


func _on_language_button_pressed() -> void:
	_show_category(false, false, false, true)
	_update_category_buttons_modulate(_language_modulate)


func _on_input_map_button_pressed() -> void:
	_show_category(false, false, true, false)
	_update_category_buttons_modulate(_input_modulate)


func _on_back_button_pressed() -> void:
	print(
		(
			"[OptionsMenu] Botão 'Voltar' pressionado. "
			+ "Revertendo configurações e voltando ao estado anterior."
		)
	)

	GlobalEvents.request_loading_settings_changed.emit()
	GlobalEvents.request_loading_language_changed.emit()

	GlobalEvents.return_to_previous_state_requested.emit()


func _on_apply_button_pressed() -> void:
	print("[OptionsMenu] Botão 'Aplicar' pressionado. Solicitando salvamento de configurações.")

	GlobalEvents.request_saving_settings_changed.emit()
	GlobalEvents.request_saving_language_changed.emit()

	GlobalEvents.return_to_previous_state_requested.emit()


func _on_button_mouse_entered(button: Button) -> void:
	var button_name = button.name
	if _tooltip_texts.has(button_name):
		GlobalEvents.show_tooltip_requested.emit(
			{
				"text": _tooltip_texts[button_name],
				"position": get_global_mouse_position() + Vector2(10, 10)
			}
		)


func _on_button_mouse_exited() -> void:
	GlobalEvents.hide_tooltip_requested.emit()


func _on_game_state_updated(state_data: Dictionary) -> void:
	var new_state_key = state_data.get("new_state", "")
	visible = (new_state_key == GameManager.GameState.keys()[GameManager.GameState.SETTINGS])
