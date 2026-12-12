extends Control

const ARENAS := [
	{"id": "forest_ruins", "label": "Ruínas da Mata"},
	{"id": "lantern_harbor", "label": "Porto das Lanternas"},
	{"id": "volcanic_forge", "label": "Forja Vulcânica"},
	{"id": "hanging_garden", "label": "Jardim Suspenso"},
	{"id": "crystal_crypt", "label": "Cripta de Cristal"},
]

var root_column: VBoxContainer
var card_panel: PanelContainer
var status_label: Label
var email_field: LineEdit
var password_field: LineEdit
var nickname_field: LineEdit
var birth_date_field: LineEdit
var signup_fields: VBoxContainer
var lobby_panel: VBoxContainer
var room_list: ItemList
var room_name_field: LineEdit
var capacity_filter: OptionButton
var arena_filter: OptionButton
var capacity_select: OptionButton
var arena_select: OptionButton
var private_check: CheckBox
var friend_name_field: LineEdit
var friends_select: OptionButton
var match_panel: VBoxContainer
var room_status_label: Label
var players_label: Label
var ready_button: Button
var start_button: Button
var invite_button: Button
var kick_select: OptionButton
var kick_button: Button
var cancel_room_button: Button
var pending_invite_id := ""
var singleplayer_panel: VBoxContainer
var home_panel: VBoxContainer
var singleplayer_capacity: OptionButton
var singleplayer_arena: OptionButton
var singleplayer_name: LineEdit
var continue_button: Button
var signup_toggle: Button
var signup_mode := false
var auth_form: VBoxContainer
var match_result_waiting_for_return := false


func _ready() -> void:
	_build_interface()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	DemoOnline.match_state_received.connect(_on_match_state)
	DemoOnline.match_notice_received.connect(_on_match_notice)
	DemoOnline.invite_received.connect(_on_invite_received)
	DemoOnline.friends_presence_changed.connect(_on_friends_presence_changed)
	GlobalEvents.scene_updated.connect(_on_scene_updated)
	if DemoOnline.session != null:
		_set_view("lobby")
		status_label.text = tr("DEMO_CONNECTED") % DemoOnline.username
		await _refresh_rooms()
		await _refresh_friends()


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("101a26")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	card_panel = PanelContainer.new()
	card_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("1b2a3a")
	card_style.border_color = Color("7896b0")
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(18)
	card_style.content_margin_left = 24
	card_style.content_margin_right = 24
	card_style.content_margin_top = 20
	card_style.content_margin_bottom = 20
	card_panel.add_theme_stylebox_override("panel", card_style)
	center.add_child(card_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_panel.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	scroll.add_child(margin)
	root_column = VBoxContainer.new()
	root_column.add_theme_constant_override("separation", 12)
	root_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_column.theme = _create_ui_theme()
	margin.add_child(root_column)
	var title := Label.new()
	title.text = tr("DEMO_ONLINE_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("dceaf5"))
	root_column.add_child(title)
	status_label = Label.new()
	status_label.text = tr("DEMO_ONLINE_WELCOME")
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color("b8c9d8"))
	root_column.add_child(status_label)
	_build_home_form()
	_build_singleplayer_form()
	_build_auth_form()
	_build_lobby_form()
	_build_match_form()
	_set_view("home")
	_apply_browser_control_layout()
	_update_card_size()


func _on_viewport_size_changed() -> void:
	_update_card_size()
	_apply_browser_control_layout()


func _update_card_size() -> void:
	if card_panel == null:
		return
	var viewport_size := get_viewport_rect().size
	card_panel.custom_minimum_size = Vector2(
		clampf(viewport_size.x - 32.0, 280.0, 760.0),
		clampf(viewport_size.y - 32.0, 320.0, 760.0)
	)


func _create_ui_theme() -> Theme:
	var theme := Theme.new()
	theme.set_color("font_color", "Label", Color("e5edf4"))
	theme.set_color("font_color", "Button", Color("f1f6fb"))
	theme.set_color("font_hover_color", "Button", Color("ffffff"))
	theme.set_color("font_pressed_color", "Button", Color("ffffff"))
	theme.set_color("font_disabled_color", "Button", Color("91a3b3"))
	theme.set_color("font_color", "LineEdit", Color("f1f6fb"))
	theme.set_color("font_placeholder_color", "LineEdit", Color("9fb1c1"))
	theme.set_color("font_color", "OptionButton", Color("f1f6fb"))
	theme.set_color("font_hover_color", "OptionButton", Color("ffffff"))
	theme.set_font_size("font_size", "Button", 17)
	theme.set_font_size("font_size", "LineEdit", 16)
	theme.set_font_size("font_size", "OptionButton", 15)
	var button_normal := StyleBoxFlat.new()
	button_normal.bg_color = Color("30465b")
	button_normal.border_color = Color("7292ae")
	button_normal.set_border_width_all(1)
	button_normal.set_corner_radius_all(10)
	button_normal.content_margin_left = 16
	button_normal.content_margin_right = 16
	button_normal.content_margin_top = 10
	button_normal.content_margin_bottom = 10
	var button_hover := button_normal.duplicate() as StyleBoxFlat
	button_hover.bg_color = Color("3f5b74")
	button_hover.border_color = Color("a8c9e4")
	var button_pressed := button_normal.duplicate() as StyleBoxFlat
	button_pressed.bg_color = Color("24384b")
	var button_disabled := button_normal.duplicate() as StyleBoxFlat
	button_disabled.bg_color = Color("293542")
	button_disabled.border_color = Color("48596a")
	for style_entry in [
		["normal", button_normal],
		["hover", button_hover],
		["pressed", button_pressed],
		["disabled", button_disabled],
		["focus", button_hover],
	]:
		theme.set_stylebox(style_entry[0], "Button", style_entry[1])
		theme.set_stylebox(style_entry[0], "OptionButton", style_entry[1])
	var field_style := StyleBoxFlat.new()
	field_style.bg_color = Color("111d29")
	field_style.border_color = Color("586f84")
	field_style.set_border_width_all(1)
	field_style.set_corner_radius_all(8)
	field_style.content_margin_left = 12
	field_style.content_margin_right = 12
	field_style.content_margin_top = 8
	field_style.content_margin_bottom = 8
	var field_focus := field_style.duplicate() as StyleBoxFlat
	field_focus.border_color = Color("8fc8f0")
	theme.set_stylebox("normal", "LineEdit", field_style)
	theme.set_stylebox("focus", "LineEdit", field_focus)
	return theme


func _apply_browser_control_layout() -> void:
	for control in _get_all_controls(root_column):
		if control is Button:
			control.custom_minimum_size.y = maxf(control.custom_minimum_size.y, 44.0)
			control.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			control.custom_minimum_size.x = minf(
				280.0, maxf(200.0, get_viewport_rect().size.x - 64.0)
			)
		elif control is LineEdit:
			control.custom_minimum_size.y = 46.0
			control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif control is ItemList:
			control.custom_minimum_size.y = 160.0
			control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif control is OptionButton:
			control.custom_minimum_size.y = 44.0
			control.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _get_all_controls(parent: Node) -> Array[Control]:
	var controls: Array[Control] = []
	for child in parent.get_children():
		if child is Control:
			controls.append(child)
		controls.append_array(_get_all_controls(child))
	return controls


func _build_home_form() -> void:
	home_panel = VBoxContainer.new()
	home_panel.name = "HomePanel"
	home_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	home_panel.add_theme_constant_override("separation", 14)
	root_column.add_child(home_panel)
	var welcome := Label.new()
	welcome.text = tr("DEMO_HOME_COPY")
	welcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	welcome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_panel.add_child(welcome)
	var local_button := Button.new()
	local_button.text = tr("DEMO_SINGLEPLAYER")
	local_button.custom_minimum_size.y = 48
	local_button.pressed.connect(func() -> void: _set_view("singleplayer"))
	home_panel.add_child(local_button)
	var online_button := Button.new()
	online_button.text = tr("DEMO_PLAY_ONLINE")
	online_button.custom_minimum_size.y = 48
	online_button.pressed.connect(func() -> void: _set_view("auth"))
	home_panel.add_child(online_button)
	var history := Label.new()
	history.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var saved: Snapshot = PersistentServer.load_snapshot("match_history")
	var matches := int(saved.snapshot.get("matches", 0)) if saved != null else 0
	var wins := int(saved.snapshot.get("wins", 0)) if saved != null else 0
	history.text = tr("DEMO_MATCH_RECORD") % [matches, wins]
	home_panel.add_child(history)


func _build_singleplayer_form() -> void:
	singleplayer_panel = VBoxContainer.new()
	singleplayer_panel.name = "SingleplayerPanel"
	singleplayer_panel.add_theme_constant_override("separation", 14)
	root_column.add_child(singleplayer_panel)
	var heading := Label.new()
	heading.text = tr("DEMO_SINGLEPLAYER")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	singleplayer_panel.add_child(heading)
	singleplayer_name = _line_edit(singleplayer_panel, "DEMO_LOCAL_PLAYER_NAME", "DEMO_LOCAL_PLAYER_HINT")
	var settings := VBoxContainer.new()
	settings.add_theme_constant_override("separation", 12)
	singleplayer_panel.add_child(settings)
	singleplayer_capacity = OptionButton.new()
	singleplayer_capacity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	singleplayer_capacity.add_item(tr("DEMO_MODE_1V1"), 2)
	singleplayer_capacity.add_item(tr("DEMO_MODE_2V2"), 4)
	settings.add_child(singleplayer_capacity)
	singleplayer_arena = OptionButton.new()
	singleplayer_arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for arena_index in range(ARENAS.size()):
		singleplayer_arena.add_item(tr("DEMO_ARENA_%s" % ARENAS[arena_index].id.to_upper()), arena_index)
	settings.add_child(singleplayer_arena)
	var continue_local := Button.new()
	continue_local.text = tr("DEMO_CONTINUE")
	continue_local.custom_minimum_size.y = 48
	continue_local.pressed.connect(_on_singleplayer_continue)
	singleplayer_panel.add_child(continue_local)
	var back := Button.new()
	back.text = tr("DEMO_BACK")
	back.pressed.connect(func() -> void: _set_view("home"))
	singleplayer_panel.add_child(back)


func _build_auth_form() -> void:
	auth_form = VBoxContainer.new()
	auth_form.name = "AuthForm"
	auth_form.add_theme_constant_override("separation", 10)
	root_column.add_child(auth_form)
	var heading := Label.new()
	heading.text = tr("DEMO_PLAY_ONLINE")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	auth_form.add_child(heading)
	email_field = _line_edit(auth_form, "DEMO_EMAIL", "DEMO_EMAIL_HINT")
	email_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	password_field = _line_edit(auth_form, "DEMO_PASSWORD", "DEMO_PASSWORD_HINT")
	password_field.secret = true
	password_field.secret_character = "●"
	signup_fields = VBoxContainer.new()
	signup_fields.add_theme_constant_override("separation", 10)
	auth_form.add_child(signup_fields)
	signup_fields.visible = false
	nickname_field = _line_edit(signup_fields, "DEMO_NICKNAME", "DEMO_NICKNAME_HINT")
	birth_date_field = _line_edit(signup_fields, "DEMO_BIRTH_DATE", "DEMO_BIRTH_DATE_HINT")
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	auth_form.add_child(actions)
	continue_button = Button.new()
	continue_button.text = tr("DEMO_CONTINUE")
	continue_button.custom_minimum_size.y = 48
	continue_button.pressed.connect(_on_continue_pressed)
	actions.add_child(continue_button)
	signup_toggle = Button.new()
	signup_toggle.text = tr("DEMO_CREATE_ACCOUNT")
	signup_toggle.pressed.connect(_toggle_signup_mode)
	actions.add_child(signup_toggle)
	var back := Button.new()
	back.text = tr("DEMO_BACK")
	back.pressed.connect(func() -> void: _set_view("home"))
	actions.add_child(back)
	var note := Label.new()
	note.text = tr("DEMO_PRIVACY_NOTE")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auth_form.add_child(note)


func _build_lobby_form() -> void:
	lobby_panel = VBoxContainer.new()
	lobby_panel.name = "LobbyPanel"
	root_column.add_child(lobby_panel)
	var room_heading := Label.new()
	room_heading.text = tr("DEMO_PUBLIC_ROOMS")
	lobby_panel.add_child(room_heading)
	var local_play := Button.new()
	local_play.text = tr("DEMO_SINGLEPLAYER")
	local_play.pressed.connect(func() -> void: _set_view("singleplayer"))
	lobby_panel.add_child(local_play)
	var filters := VBoxContainer.new()
	lobby_panel.add_child(filters)
	capacity_filter = OptionButton.new()
	capacity_filter.add_item(tr("DEMO_FILTER_ANY"), 0)
	for capacity in [2, 3, 4]:
		capacity_filter.add_item(tr("DEMO_PLAYER_COUNT") % capacity, capacity)
	filters.add_child(capacity_filter)
	arena_filter = OptionButton.new()
	arena_filter.add_item(tr("DEMO_FILTER_ANY_ARENA"), -1)
	for arena_index in range(ARENAS.size()):
		arena_filter.add_item(tr("DEMO_ARENA_%s" % ARENAS[arena_index].id.to_upper()), arena_index)
	filters.add_child(arena_filter)
	room_list = ItemList.new()
	room_list.custom_minimum_size = Vector2(0, 150)
	room_list.item_activated.connect(_on_room_selected)
	lobby_panel.add_child(room_list)
	var refresh := Button.new()
	refresh.text = tr("DEMO_REFRESH_ROOMS")
	refresh.pressed.connect(_refresh_rooms)
	lobby_panel.add_child(refresh)
	capacity_filter.item_selected.connect(func(_index: int) -> void: await _refresh_rooms())
	arena_filter.item_selected.connect(func(_index: int) -> void: await _refresh_rooms())
	var create_heading := Label.new()
	create_heading.text = tr("DEMO_CREATE_ROOM")
	lobby_panel.add_child(create_heading)
	room_name_field = _line_edit(lobby_panel, "DEMO_ROOM_NAME", "DEMO_ROOM_NAME_HINT")
	var settings := VBoxContainer.new()
	lobby_panel.add_child(settings)
	capacity_select = OptionButton.new()
	for capacity in [2, 3, 4]:
		capacity_select.add_item(tr("DEMO_PLAYER_COUNT") % capacity, capacity)
	settings.add_child(capacity_select)
	arena_select = OptionButton.new()
	for arena_index in range(ARENAS.size()):
		arena_select.add_item(tr("DEMO_ARENA_%s" % ARENAS[arena_index].id.to_upper()), arena_index)
	settings.add_child(arena_select)
	private_check = CheckBox.new()
	private_check.text = tr("DEMO_PRIVATE_ROOM")
	settings.add_child(private_check)
	var create := Button.new()
	create.text = tr("DEMO_CREATE_AND_JOIN")
	create.pressed.connect(_on_create_room_pressed)
	lobby_panel.add_child(create)
	var friends_heading := Label.new()
	friends_heading.text = tr("DEMO_FRIENDS_INVITES")
	lobby_panel.add_child(friends_heading)
	friend_name_field = _line_edit(lobby_panel, "DEMO_FRIEND_NICKNAME", "DEMO_FRIEND_HINT")
	var friend_actions := VBoxContainer.new()
	lobby_panel.add_child(friend_actions)
	var add_friend := Button.new()
	add_friend.text = tr("DEMO_ADD_FRIEND")
	add_friend.pressed.connect(_on_add_friend_pressed)
	friend_actions.add_child(add_friend)
	friends_select = OptionButton.new()
	friends_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	friend_actions.add_child(friends_select)
	var invite := Button.new()
	invite.text = tr("DEMO_INVITE_TO_ROOM")
	invite.pressed.connect(_on_invite_pressed)
	friend_actions.add_child(invite)
	var accept_friend := Button.new()
	accept_friend.text = tr("DEMO_ACCEPT_FRIEND")
	accept_friend.pressed.connect(_on_accept_friend_pressed)
	friend_actions.add_child(accept_friend)
	var reject_friend := Button.new()
	reject_friend.text = tr("DEMO_REJECT_FRIEND")
	reject_friend.pressed.connect(_on_reject_friend_pressed)
	friend_actions.add_child(reject_friend)
	var block_friend := Button.new()
	block_friend.text = tr("DEMO_BLOCK_FRIEND")
	block_friend.pressed.connect(_on_block_friend_pressed)
	friend_actions.add_child(block_friend)
	var refresh_friends := Button.new()
	refresh_friends.text = tr("DEMO_REFRESH_FRIENDS")
	refresh_friends.pressed.connect(_refresh_friends)
	lobby_panel.add_child(refresh_friends)


func _build_match_form() -> void:
	match_panel = VBoxContainer.new()
	match_panel.name = "MatchPanel"
	root_column.add_child(match_panel)
	room_status_label = Label.new()
	room_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	match_panel.add_child(room_status_label)
	players_label = Label.new()
	players_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	match_panel.add_child(players_label)
	var ready := Button.new()
	ready.text = tr("DEMO_READY")
	ready_button = ready
	ready_button.visible = false
	ready_button.pressed.connect(_on_ready_pressed)
	match_panel.add_child(ready_button)
	start_button = Button.new()
	start_button.text = tr("DEMO_START_MATCH")
	start_button.disabled = true
	start_button.visible = false
	start_button.pressed.connect(func() -> void: await DemoOnline.send_room_command(DemoOnline.OP_START, {}))
	match_panel.add_child(start_button)
	var host_actions := VBoxContainer.new()
	match_panel.add_child(host_actions)
	kick_select = OptionButton.new()
	kick_select.visible = false
	kick_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_actions.add_child(kick_select)
	kick_button = Button.new()
	kick_button.text = tr("DEMO_REMOVE_PLAYER")
	kick_button.visible = false
	kick_button.pressed.connect(_on_kick_pressed)
	host_actions.add_child(kick_button)
	cancel_room_button = Button.new()
	cancel_room_button.text = tr("DEMO_CANCEL_ROOM")
	cancel_room_button.visible = false
	cancel_room_button.pressed.connect(_on_cancel_room_pressed)
	host_actions.add_child(cancel_room_button)
	var back := Button.new()
	back.text = tr("DEMO_BACK_TO_LOBBY")
	back.pressed.connect(_on_back_to_lobby)
	match_panel.add_child(back)
	var accept_invite := Button.new()
	accept_invite.name = "AcceptInviteButton"
	accept_invite.text = tr("DEMO_ACCEPT_INVITE")
	accept_invite.visible = false
	accept_invite.pressed.connect(_on_accept_invite_pressed)
	match_panel.add_child(accept_invite)
	var decline_invite := Button.new()
	decline_invite.name = "DeclineInviteButton"
	decline_invite.text = tr("DEMO_DECLINE_INVITE")
	decline_invite.visible = false
	decline_invite.pressed.connect(_on_decline_invite_pressed)
	match_panel.add_child(decline_invite)
	invite_button = Button.new()
	invite_button.text = tr("DEMO_INVITE_TO_ROOM")
	invite_button.visible = false
	invite_button.pressed.connect(_on_invite_pressed)
	match_panel.add_child(invite_button)


func _line_edit(parent: Node, label_key: String, placeholder_key: String) -> LineEdit:
	var field_group := VBoxContainer.new()
	field_group.add_theme_constant_override("separation", 5)
	parent.add_child(field_group)
	var field_label := Label.new()
	field_label.text = tr(label_key)
	field_label.add_theme_color_override("font_color", Color("b8cad9"))
	field_group.add_child(field_label)
	var field := LineEdit.new()
	field.placeholder_text = tr(placeholder_key)
	field.custom_minimum_size.y = 38
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.focus_mode = Control.FOCUS_ALL
	field_group.add_child(field)
	return field


func _set_view(view_name: String) -> void:
	for child in root_column.get_children():
		if child.name in ["HomePanel", "SingleplayerPanel", "AuthForm", "LobbyPanel", "MatchPanel"]:
			child.visible = child.name == {
				"home": "HomePanel",
				"singleplayer": "SingleplayerPanel",
				"auth": "AuthForm",
				"lobby": "LobbyPanel",
				"match": "MatchPanel",
			}.get(view_name, "")
	if view_name == "auth":
		email_field.call_deferred("grab_focus")
	elif view_name == "singleplayer":
		singleplayer_name.call_deferred("grab_focus")


func _on_singleplayer_continue() -> void:
	var arena: Dictionary = ARENAS[singleplayer_arena.get_selected_id()]
	DemoOnline.configure_singleplayer(
		singleplayer_capacity.get_selected_id(), arena.id, singleplayer_name.text
	)
	GlobalEvents.scene_push_requested.emit("res://scenes/world.tscn")


func _on_continue_pressed() -> void:
	await _authenticate(signup_mode)


func _toggle_signup_mode() -> void:
	signup_mode = not signup_mode
	signup_fields.visible = signup_mode
	continue_button.text = tr("DEMO_CREATE_ACCOUNT") if signup_mode else tr("DEMO_CONTINUE")
	signup_toggle.text = tr("DEMO_HAVE_ACCOUNT") if signup_mode else tr("DEMO_CREATE_ACCOUNT")


func _on_login_pressed() -> void:
	await _authenticate(false)


func _on_register_pressed() -> void:
	await _authenticate(true)


func _authenticate(create: bool) -> void:
	var email_pattern := RegEx.new()
	email_pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")
	if email_pattern.search(email_field.text.strip_edges()) == null or password_field.text.length() < 8:
		status_label.text = tr("DEMO_INVALID_CREDENTIAL_FIELDS")
		return
	if create:
		var nickname_pattern := RegEx.new()
		nickname_pattern.compile("^[A-Za-z0-9_]{3,24}$")
		if nickname_pattern.search(nickname_field.text) == null:
			status_label.text = tr("DEMO_INVALID_REGISTRATION_FIELDS")
			return
		var birth_date_pattern := RegEx.new()
		birth_date_pattern.compile("^\\d{4}-\\d{2}-\\d{2}$")
		if birth_date_pattern.search(birth_date_field.text.strip_edges()) == null:
			status_label.text = tr("DEMO_INVALID_REGISTRATION_FIELDS")
			return
	status_label.text = tr("DEMO_CONNECTING")
	continue_button.disabled = true
	signup_toggle.disabled = true
	var error_message: String = await DemoOnline.authenticate(
		email_field.text, password_field.text, nickname_field.text, birth_date_field.text, create
	)
	continue_button.disabled = false
	signup_toggle.disabled = false
	if not error_message.is_empty():
		status_label.text = error_message
		return
	status_label.text = tr("DEMO_CONNECTED") % DemoOnline.username
	_set_view("lobby")
	await _refresh_rooms()
	await _refresh_friends()


func _refresh_rooms() -> void:
	if DemoOnline.session == null:
		return
	var selected_arena := arena_filter.get_selected_id()
	var arena_id := str(ARENAS[selected_arena].id) if selected_arena >= 0 else ""
	var result := await DemoOnline.list_rooms(capacity_filter.get_selected_id(), arena_id)
	room_list.clear()
	for room: Dictionary in result.get("rooms", []):
		var item_index := room_list.add_item("%s  •  %d/%d  •  %s" % [room.name, room.players, room.capacity, room.arenaId])
		room_list.set_item_metadata(item_index, room.matchId)
	if result.has("error"):
		status_label.text = str(result.error)


func _on_room_selected(index: int) -> void:
	var match_id: String = room_list.get_item_metadata(index)
	var error_message: String = await DemoOnline.join_room(match_id)
	if error_message.is_empty():
		_set_view("match")
		status_label.text = tr("DEMO_ROOM_JOINED")
	else:
		status_label.text = error_message


func _on_create_room_pressed() -> void:
	var arena: Dictionary = ARENAS[arena_select.get_selected_id()]
	var error_message: String = await DemoOnline.create_room(
		room_name_field.text.strip_edges(), capacity_select.get_item_id(capacity_select.selected), arena.id, private_check.button_pressed
	)
	if error_message.is_empty():
		_set_view("match")
		status_label.text = tr("DEMO_ROOM_CREATED")
	else:
		status_label.text = error_message


func _on_add_friend_pressed() -> void:
	status_label.text = await DemoOnline.add_friend(friend_name_field.text)
	await _refresh_friends()


func _refresh_friends() -> void:
	friends_select.clear()
	for friend: Variant in await DemoOnline.list_friends():
		if friend.user != null:
			var relationship := "DEMO_FRIEND_ACCEPTED" if friend.state == 0 else "DEMO_FRIEND_REQUEST_RECEIVED" if friend.state == 2 else "DEMO_FRIEND_REQUEST_SENT"
			var presence := tr("DEMO_ONLINE") if DemoOnline.is_friend_online(str(friend.user.id)) else tr("DEMO_OFFLINE")
			var detail := presence if friend.state == 0 else tr(relationship)
			friends_select.add_item("%s  •  %s" % [friend.user.username, detail], friends_select.item_count)
			friends_select.set_item_metadata(friends_select.item_count - 1, {"id": friend.user.id, "state": friend.state, "username": friend.user.username})
	if friends_select.item_count > 0:
		friends_select.select(0)


func _on_friends_presence_changed() -> void:
	for item_index in range(friends_select.item_count):
		var friend_data: Dictionary = friends_select.get_item_metadata(item_index)
		if friend_data.get("state") != 0:
			continue
		var friend_id := str(friend_data.get("id", ""))
		var presence := tr("DEMO_ONLINE") if DemoOnline.is_friend_online(friend_id) else tr("DEMO_OFFLINE")
		friends_select.set_item_text(item_index, "%s  •  %s" % [friend_data.get("username", tr("DEMO_FRIEND")), presence])


func _on_accept_friend_pressed() -> void:
	if friends_select.selected < 0:
		return
	var friend_data: Dictionary = friends_select.get_item_metadata(friends_select.selected)
	if friend_data.get("state") != 2:
		status_label.text = tr("DEMO_NO_FRIEND_REQUEST")
		return
	status_label.text = await DemoOnline.accept_friend(str(friend_data.get("id", "")))
	await _refresh_friends()


func _on_reject_friend_pressed() -> void:
	if friends_select.selected < 0:
		return
	var friend_data: Dictionary = friends_select.get_item_metadata(friends_select.selected)
	var friend_id := str(friend_data.get("id", ""))
	if friend_data.get("state") == 2:
		status_label.text = await DemoOnline.reject_friend_request(friend_id)
	elif friend_data.get("state") == 0:
		status_label.text = await DemoOnline.remove_friend(friend_id)
	else:
		status_label.text = tr("DEMO_NO_FRIEND_REQUEST")
	await _refresh_friends()


func _on_block_friend_pressed() -> void:
	if friends_select.selected < 0:
		return
	var friend_data: Dictionary = friends_select.get_item_metadata(friends_select.selected)
	status_label.text = await DemoOnline.block_friend(str(friend_data.get("id", "")))
	await _refresh_friends()


func _on_invite_pressed() -> void:
	if friends_select.item_count == 0 or friends_select.selected < 0 or DemoOnline.match_id.is_empty():
		status_label.text = tr("DEMO_INVITE_REQUIRES_ROOM_FRIEND")
		return
	var friend_data: Dictionary = friends_select.get_item_metadata(friends_select.selected)
	if friend_data.get("state") != 0:
		status_label.text = tr("DEMO_ONLY_FRIENDS_CAN_BE_INVITED")
		return
	var friend_id := str(friend_data.get("id", ""))
	var error_message := await DemoOnline.invite_friend(friend_id)
	status_label.text = tr("DEMO_INVITE_SENT") if error_message.is_empty() else error_message


func _on_match_state(state: Dictionary) -> void:
	var phase := str(state.get("phase", ""))
	DemoOnline.latest_state = state
	if phase == "lobby":
		_set_view("match")
		await _update_lobby(state)
	elif phase == "countdown":
		status_label.text = tr("DEMO_MATCH_STARTS_IN") % (float(state.get("countdownTicks", 0)) / 10.0)
		start_button.disabled = true
		ready_button.disabled = true
	elif phase == "playing":
		GlobalEvents.scene_push_requested.emit("res://scenes/world.tscn")
	elif phase == "finished":
		var world := get_tree().root.find_child("World", true, false)
		if world != null:
			match_result_waiting_for_return = true
		else:
			_set_view("lobby")
			var reason := str(state.get("finishReason", ""))
			if reason == "lobby_timeout":
				status_label.text = tr("DEMO_LOBBY_EXPIRED")
			elif reason == "host_cancelled":
				status_label.text = tr("DEMO_ROOM_CANCELLED")
			elif reason == "empty_lobby":
				status_label.text = tr("DEMO_EMPTY_LOBBY_CLOSED")
			else:
				status_label.text = tr("DEMO_MATCH_FINISHED") % _winner_name(state)
			await DemoOnline.leave_room()
			DemoOnline.match_id = ""
			DemoOnline.latest_state = {}
			await _refresh_rooms()


func _on_scene_updated(scene_data: Dictionary) -> void:
	if str(scene_data.get("path", "")) != "res://scenes/ui/online_flow.tscn":
		return
	if DemoOnline.returning_from_singleplayer:
		DemoOnline.returning_from_singleplayer = false
		_set_view("singleplayer")
		return
	if not match_result_waiting_for_return:
		return
	match_result_waiting_for_return = false
	_set_view("lobby")
	DemoOnline.latest_state = {}
	await _refresh_rooms()


func _on_match_notice(notice: Dictionary) -> void:
	if notice.get("kind") == "countdown":
		status_label.text = tr("DEMO_COUNTDOWN_STARTED")
	elif notice.get("kind") == "finished":
		status_label.text = tr("DEMO_RESULT") % notice.get("winner", tr("DEMO_DRAW"))


func _update_lobby(state: Dictionary) -> void:
	var players: Array = state.get("players", [])
	var capacity := int(state.get("capacity", players.size()))
	var owner_id := str(state.get("ownerId", ""))
	var is_owner := DemoOnline.session != null and owner_id == str(DemoOnline.session.user_id)
	var local_ready := false
	var ready_count := 0
	var names: PackedStringArray = []
	for player: Dictionary in players:
		var is_player_ready: bool = bool(player.get("ready", false))
		if is_player_ready:
			ready_count += 1
		var player_name := str(player.get("username", tr("DEMO_FRIEND")))
		names.append("%s  •  %s" % [player_name, tr("DEMO_READY") if is_player_ready else tr("DEMO_NOT_READY")])
		if DemoOnline.session != null and str(player.get("userId", "")) == str(DemoOnline.session.user_id):
			local_ready = is_player_ready
			if not player.get("connected", true):
				await DemoOnline.leave_room()
				DemoOnline.latest_state = {}
				_set_view("lobby")
				status_label.text = tr("DEMO_REMOVED_FROM_ROOM")
				await _refresh_rooms()
				return
	var arena_id := str(state.get("arenaId", ""))
	var arena_name := arena_id
	for arena: Dictionary in ARENAS:
		if arena.id == arena_id:
			arena_name = tr("DEMO_ARENA_%s" % arena_id.to_upper())
	room_status_label.text = tr("DEMO_LOBBY_ROOM_STATUS") % [state.get("roomName", tr("DEMO_ROOM")), arena_name, players.size(), capacity]
	players_label.text = "\n".join(names)
	if players.size() < capacity:
		players_label.text += "\n" + (tr("DEMO_WAITING_FOR_PLAYERS") % (capacity - players.size()))
	ready_button.text = tr("DEMO_UNREADY") if local_ready else tr("DEMO_READY")
	ready_button.disabled = state.get("phase") != "lobby"
	start_button.visible = is_owner
	start_button.disabled = not is_owner or players.size() != capacity or ready_count != capacity
	invite_button.visible = is_owner and state.get("phase") == "lobby"
	kick_select.clear()
	for player: Dictionary in players:
		var player_id := str(player.get("userId", ""))
		if player_id != owner_id and player.get("connected", true):
			var item := kick_select.item_count
			kick_select.add_item(str(player.get("username", player_id)), item)
			kick_select.set_item_metadata(item, player_id)
	kick_select.visible = is_owner and state.get("phase") == "lobby"
	kick_button.visible = kick_select.visible
	kick_button.disabled = kick_select.item_count == 0
	cancel_room_button.visible = is_owner and state.get("phase") == "lobby"
	status_label.text = tr("DEMO_ROOM_PLAYER_COUNT") % players.size()


func _on_ready_pressed() -> void:
	var current_state := DemoOnline.latest_state
	var local_id := str(DemoOnline.session.user_id) if DemoOnline.session != null else ""
	var currently_ready := false
	for player: Dictionary in current_state.get("players", []):
		if str(player.get("userId", "")) == local_id:
			currently_ready = player.get("ready", false)
			break
	await DemoOnline.send_room_command(DemoOnline.OP_READY, {"ready": not currently_ready})


func _on_kick_pressed() -> void:
	if kick_select.selected < 0:
		return
	await DemoOnline.send_room_command(DemoOnline.OP_KICK, {"userId": kick_select.get_item_metadata(kick_select.selected)})


func _on_cancel_room_pressed() -> void:
	await DemoOnline.send_room_command(DemoOnline.OP_CANCEL, {})


func _winner_name(state: Dictionary) -> String:
	var winner := str(state.get("winner", ""))
	if winner == "team_0":
		return tr("DEMO_TEAM_ONE")
	if winner == "team_1":
		return tr("DEMO_TEAM_TWO")
	if winner.is_empty() or winner == "draw":
		return tr("DEMO_DRAW")
	for player: Dictionary in state.get("players", []):
		if str(player.get("userId", "")) == winner:
			return str(player.get("username", winner))
	return winner


func _on_back_to_lobby() -> void:
	await DemoOnline.leave_room()
	DemoOnline.latest_state = {}
	_set_view("lobby")
	await _refresh_rooms()


func _on_invite_received(invite: Dictionary) -> void:
	pending_invite_id = str(invite.get("matchId", ""))
	var accept_button := match_panel.get_node("AcceptInviteButton") as Button
	var decline_button := match_panel.get_node("DeclineInviteButton") as Button
	accept_button.visible = not pending_invite_id.is_empty()
	decline_button.visible = not pending_invite_id.is_empty()
	status_label.text = tr("DEMO_INVITE_RECEIVED") % [
		invite.get("inviter", tr("DEMO_FRIEND")),
		invite.get("roomName", tr("DEMO_ROOM")),
		invite.get("remainingLobbySeconds", 0),
	]
	_set_view("match")


func _on_accept_invite_pressed() -> void:
	var error_message: String = await DemoOnline.join_room(pending_invite_id)
	if error_message.is_empty():
		pending_invite_id = ""
		_set_view("match")
		status_label.text = tr("DEMO_INVITE_ACCEPTED")
	else:
		status_label.text = error_message


func _on_decline_invite_pressed() -> void:
	pending_invite_id = ""
	match_panel.get_node("AcceptInviteButton").visible = false
	match_panel.get_node("DeclineInviteButton").visible = false
	_set_view("lobby")
	status_label.text = tr("DEMO_INVITE_DECLINED")
