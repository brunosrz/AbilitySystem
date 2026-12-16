extends GridContainer

const UIStyle = preload("res://scripts/ui/common/interface_style.gd")


func _ready() -> void:
	for button: Button in get_children():
		UIStyle.button_style(button)
		button.toggle_mode = true
		button.pressed.connect(_on_language_button_pressed.bind(str(button.get_meta("locale", ""))))
	GlobalEvents.loading_language_changed.connect(_on_language_data_received)
	GlobalEvents.language_changed.connect(_on_language_data_received)
	_update_selection(TranslationServer.get_locale())


func _on_language_button_pressed(locale_code: String) -> void:
	GlobalEvents.language_changed.emit({"language": {"locale": locale_code}})


func _on_language_data_received(data: Dictionary) -> void:
	_update_selection(str(data.get("language", {}).get("locale", TranslationServer.get_locale())))


func _update_selection(locale_code: String) -> void:
	for button: Button in get_children():
		button.set_pressed_no_signal(str(button.get_meta("locale", "")) == locale_code)
