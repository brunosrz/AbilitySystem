extends Control

const UIStyle = preload("res://scripts/ui/common/interface_style.gd")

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
var room_list: VBoxContainer
var room_list_scroll: ScrollContainer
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
var profile_panel: VBoxContainer
var profile_name_label: Label
var profile_record_label: Label
var singleplayer_capacity: OptionButton
var singleplayer_arena: OptionButton
var singleplayer_name: LineEdit
var continue_button: Button
var signup_toggle: Button
var signup_mode := false
var auth_form: VBoxContainer
var match_result_waiting_for_return := false
var initial_view := ""


func set_initial_view(view_name: String) -> void:
	initial_view = view_name


func _ready() -> void:
	_build_interface()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	GameManager.match_state_received.connect(_on_match_state)
	GameManager.match_notice_received.connect(_on_match_notice)
	GameManager.invite_received.connect(_on_invite_received)
	GameManager.friends_presence_changed.connect(_on_friends_presence_changed)
	GlobalEvents.scene_updated.connect(_on_scene_updated)
	GameManager.flow_view_requested.connect(_set_view)
	GameManager.flow_back_requested.connect(_return_to_main_menu)
	var first_view := initial_view
	if first_view.is_empty():
		first_view = "profile" if GameManager.session != null else "singleplayer"
	if GameManager.session != null:
		status_label.text = tr("GAME_CONNECTED") % GameManager.username
	if GameManager.flow_history.is_empty():
		GameManager.navigate_flow(first_view, true)
	else:
		_set_view(first_view)
	if GameManager.session != null and first_view == "lobby":
		await _refresh_rooms()
		await _refresh_friends()
	elif first_view == "profile":
		_refresh_profile()


func _build_interface() -> void:
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		outer.add_theme_constant_override("margin_" + side, 24)
	add_child(outer)
	var center := CenterContainer.new()
	outer.add_child(center)
	card_panel = PanelContainer.new()

	UIStyle.apply_glass(card_panel)
	center.add_child(card_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	card_panel.add_child(scroll)
	var content_margin := MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		content_margin.add_theme_constant_override("margin_" + side, 24)
	scroll.add_child(content_margin)
	root_column = VBoxContainer.new()
	root_column.add_theme_constant_override("separation", 20)
	root_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_child(root_column)
	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	root_column.add_child(header)
	var title := Label.new()
	title.text = tr("GAME_ONLINE_TITLE")
	UIStyle.heading(title)
	header.add_child(title)
	status_label = Label.new()
	status_label.text = tr("GAME_ONLINE_WELCOME")
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIStyle.caption(status_label)
	header.add_child(status_label)
	var divider := HSeparator.new()
	header.add_child(divider)
	_build_singleplayer_form()
	_build_auth_form()
	_build_profile_form()
	_build_lobby_form()
	_build_match_form()
	_apply_browser_control_layout()
	_update_card_size()


func _on_viewport_size_changed() -> void:
	_update_card_size()


func _update_card_size() -> void:
	if card_panel == null:
		return
	var viewport_size := get_viewport_rect().size
	var width := maxf(240, minf(960, viewport_size.x - 48))
	var height := maxf(160, minf(640, viewport_size.y - 48))
	card_panel.custom_minimum_size = Vector2(width, height)


func _apply_browser_control_layout() -> void:
	for control in _get_all_controls(root_column):
		if control is Button and not (control is OptionButton) and not (control is CheckBox):
			if not control.get_parent() is HBoxContainer:
				control.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			UIStyle.button_style(control)
		elif control is LineEdit or control is OptionButton:
			control.custom_minimum_size.y = 44
			control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif control is Label and control.get_parent() is VBoxContainer:
			control.add_theme_color_override("font_color", UIStyle.TEXT)
	# Keep the primary action visually distinct on each page.
	for control in _get_all_controls(root_column):
		if control is Button and control.has_meta("primary"):
			UIStyle.button_style(control, true)
	for primary in [continue_button, ready_button, start_button]:
		UIStyle.button_style(primary, true)

	for control in _get_all_controls(root_column):
		if control is Button and control.has_meta("back_action"):
			control.add_theme_stylebox_override("normal", UIStyle.box(Color("#783d40"), Color("#b16b6b")))
			control.add_theme_stylebox_override("hover", UIStyle.box(Color("#914c50"), Color("#e1a19a")))
			control.add_theme_stylebox_override("pressed", UIStyle.box(Color("#592c30"), Color("#b16b6b")))
			var focus := UIStyle.box(Color("#914c50"), Color("#f0eee5"))
			focus.set_border_width_all(2)
			control.add_theme_stylebox_override("focus", focus)


func _get_all_controls(parent: Node) -> Array[Control]:
	var controls: Array[Control] = []
	for child in parent.get_children():
		if child is Control:
			controls.append(child)
		controls.append_array(_get_all_controls(child))
	return controls


func _build_singleplayer_form() -> void:
	singleplayer_panel = VBoxContainer.new()
	singleplayer_panel.name = "SingleplayerPanel"
	singleplayer_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	singleplayer_panel.add_theme_constant_override("separation", 14)
	root_column.add_child(singleplayer_panel)
	var heading := Label.new()
	heading.text = tr("GAME_SINGLEPLAYER")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.add_theme_font_size_override("font_size", 22)
	singleplayer_panel.add_child(heading)
	singleplayer_name = _line_edit(singleplayer_panel, "GAME_LOCAL_PLAYER_NAME", "GAME_LOCAL_PLAYER_HINT")
	var settings := VBoxContainer.new()
	settings.add_theme_constant_override("separation", 12)
	singleplayer_panel.add_child(settings)
	singleplayer_capacity = OptionButton.new()
	singleplayer_capacity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	singleplayer_capacity.add_item(tr("GAME_MODE_1V1"), 2)
	singleplayer_capacity.add_item(tr("GAME_MODE_2V2"), 4)
	settings.add_child(singleplayer_capacity)
	singleplayer_arena = OptionButton.new()
	singleplayer_arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for arena_index in range(ARENAS.size()):
		singleplayer_arena.add_item(tr("GAME_ARENA_%s" % ARENAS[arena_index].id.to_upper()), arena_index)
	settings.add_child(singleplayer_arena)
	var continue_local := Button.new()
	continue_local.text = tr("GAME_CONTINUE")
	continue_local.set_meta("primary", true)
	continue_local.custom_minimum_size.y = 48
	continue_local.pressed.connect(_on_singleplayer_continue)
	var actions := HBoxContainer.new()
	actions.size_flags_vertical = Control.SIZE_EXPAND_FILL
	actions.alignment = BoxContainer.ALIGNMENT_BEGIN
	singleplayer_panel.add_child(actions)
	continue_local.size_flags_vertical = Control.SIZE_SHRINK_END
	actions.add_child(continue_local)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	var back := Button.new()
	back.text = tr("GAME_BACK")
	back.pressed.connect(_return_to_main_menu)
	back.size_flags_vertical = Control.SIZE_SHRINK_END
	actions.add_child(back)


func _build_auth_form() -> void:
	auth_form = VBoxContainer.new()
	auth_form.name = "AuthForm"
	auth_form.add_theme_constant_override("separation", 10)
	root_column.add_child(auth_form)
	var heading := Label.new()
	heading.text = tr("GAME_PLAY_ONLINE")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.add_theme_font_size_override("font_size", 22)
	auth_form.add_child(heading)
	email_field = _line_edit(auth_form, "GAME_EMAIL", "GAME_EMAIL_HINT")
	email_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	password_field = _line_edit(auth_form, "GAME_PASSWORD", "GAME_PASSWORD_HINT")
	password_field.secret = true
	password_field.secret_character = "●"
	signup_fields = VBoxContainer.new()
	signup_fields.add_theme_constant_override("separation", 10)
	auth_form.add_child(signup_fields)
	signup_fields.visible = false
	nickname_field = _line_edit(signup_fields, "GAME_NICKNAME", "GAME_NICKNAME_HINT")
	birth_date_field = _line_edit(signup_fields, "GAME_BIRTH_DATE", "GAME_BIRTH_DATE_HINT")
	birth_date_field.max_length = 10
	birth_date_field.text_changed.connect(_on_birth_date_changed)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	auth_form.add_child(actions)
	var back := Button.new()
	back.text = tr("GAME_BACK")
	back.set_meta("back_action", true)
	back.pressed.connect(_return_to_main_menu)
	continue_button = Button.new()
	continue_button.text = tr("GAME_CONTINUE")
	continue_button.pressed.connect(_on_continue_pressed)
	actions.add_child(continue_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	actions.add_child(back)
	signup_toggle = Button.new()
	signup_toggle.text = tr("GAME_CREATE_ACCOUNT")
	signup_toggle.pressed.connect(_toggle_signup_mode)
	actions.add_child(signup_toggle)
	var note := Label.new()
	note.text = tr("GAME_PRIVACY_NOTE")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auth_form.add_child(note)


func _build_profile_form() -> void:
	profile_panel = VBoxContainer.new()
	profile_panel.name = "ProfilePanel"
	profile_panel.add_theme_constant_override("separation", 16)
	root_column.add_child(profile_panel)
	var heading := Label.new()
	heading.text = tr("GAME_PROFILE_TITLE")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.add_theme_font_size_override("font_size", 26)
	profile_panel.add_child(heading)
	profile_name_label = Label.new()
	profile_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	profile_panel.add_child(profile_name_label)
	profile_record_label = Label.new()
	profile_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	profile_record_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	profile_panel.add_child(profile_record_label)
	var multiplayer_button := Button.new()
	multiplayer_button.text = tr("GAME_GO_TO_MULTIPLAYER")
	multiplayer_button.pressed.connect(_on_profile_multiplayer_pressed)
	profile_panel.add_child(multiplayer_button)
	var back := Button.new()
	back.text = tr("GAME_BACK")
	back.pressed.connect(_return_to_main_menu)
	profile_panel.add_child(back)
	_refresh_profile()


func _build_lobby_form() -> void:
	lobby_panel = VBoxContainer.new()
	lobby_panel.name = "LobbyPanel"
	root_column.add_child(lobby_panel)
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 12)
	lobby_panel.add_child(tab_bar)
	var pages := Control.new()
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lobby_panel.add_child(pages)
	var rooms := VBoxContainer.new()
	var create_tab := VBoxContainer.new()
	var friends_tab := VBoxContainer.new()
	var tab_pages: Array[Control] = [rooms, create_tab, friends_tab]
	var group := ButtonGroup.new()
	var tab_scene := preload("res://scenes/ui/components/animated_menu_button.tscn")
	var titles := ["GAME_PUBLIC_ROOMS", "GAME_CREATE_ROOM", "GAME_FRIENDS_INVITES"]
	for index in range(tab_pages.size()):
		var page := tab_pages[index]
		pages.add_child(page)
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.visible = index == 0
		var tab := tab_scene.instantiate() as Button
		tab.set("compact", true)
		tab.text = tr(titles[index])
		tab.toggle_mode = true
		tab.button_group = group
		tab.button_pressed = index == 0
		UIStyle.button_style(tab)
		tab.toggled.connect(func(on: bool) -> void:
			if on:
				for candidate in tab_pages:
					candidate.visible = candidate == page
		)
		tab_bar.add_child(tab)
	var room_heading := Label.new()
	room_heading.text = tr("GAME_PUBLIC_ROOMS")
	UIStyle.heading(room_heading)
	rooms.add_child(room_heading)
	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", 12)
	lobby_panel.add_child(navigation)
	var profile := Button.new()
	profile.text = tr("GAME_PROFILE")
	profile.pressed.connect(func() -> void:
		_set_view("profile")
		_refresh_profile()
	)
	navigation.add_child(profile)
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 12)
	rooms.add_child(filters)
	capacity_filter = OptionButton.new()
	capacity_filter.add_item(tr("GAME_FILTER_ANY"), 0)
	for capacity in [2, 3, 4]:
		capacity_filter.add_item(tr("GAME_PLAYER_COUNT") % capacity, capacity)
	filters.add_child(capacity_filter)
	arena_filter = OptionButton.new()
	arena_filter.add_item(tr("GAME_FILTER_ANY_ARENA"), -1)
	for arena_index in range(ARENAS.size()):
		arena_filter.add_item(tr("GAME_ARENA_%s" % ARENAS[arena_index].id.to_upper()), arena_index)
	filters.add_child(arena_filter)
	room_list_scroll = ScrollContainer.new()
	room_list_scroll.custom_minimum_size.y = 180
	room_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rooms.add_child(room_list_scroll)
	room_list = VBoxContainer.new()
	room_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_list.add_theme_constant_override("separation", 10)
	room_list_scroll.add_child(room_list)
	_show_room_placeholder(tr("GAME_PUBLIC_ROOMS"))
	var refresh := Button.new()
	refresh.text = tr("GAME_REFRESH_ROOMS")
	refresh.pressed.connect(_refresh_rooms)
	rooms.add_child(refresh)
	capacity_filter.item_selected.connect(func(_index: int) -> void: await _refresh_rooms())
	arena_filter.item_selected.connect(func(_index: int) -> void: await _refresh_rooms())
	var create_heading := Label.new()
	create_heading.text = tr("GAME_CREATE_ROOM")
	UIStyle.heading(create_heading)
	create_tab.add_child(create_heading)
	room_name_field = _line_edit(create_tab, "GAME_ROOM_NAME", "GAME_ROOM_NAME_HINT")
	room_name_field.max_length = 28
	var settings := VBoxContainer.new()
	settings.add_theme_constant_override("separation", 12)
	create_tab.add_child(settings)
	capacity_select = OptionButton.new()
	for capacity in [2, 3, 4]:
		capacity_select.add_item(tr("GAME_PLAYER_COUNT") % capacity, capacity)
	settings.add_child(capacity_select)
	arena_select = OptionButton.new()
	for arena_index in range(ARENAS.size()):
		arena_select.add_item(tr("GAME_ARENA_%s" % ARENAS[arena_index].id.to_upper()), arena_index)
	settings.add_child(arena_select)
	private_check = CheckBox.new()
	private_check.text = tr("GAME_PRIVATE_ROOM")
	settings.add_child(private_check)
	var create := Button.new()
	create.text = tr("GAME_CREATE_AND_JOIN")
	create.set_meta("primary", true)
	create.pressed.connect(_on_create_room_pressed)
	create_tab.add_child(create)
	var friends_heading := Label.new()
	friends_heading.text = tr("GAME_FRIENDS_INVITES")
	UIStyle.heading(friends_heading)
	friends_tab.add_child(friends_heading)
	friend_name_field = _line_edit(friends_tab, "GAME_FRIEND_NICKNAME", "GAME_FRIEND_HINT")
	var friend_actions := HFlowContainer.new()
	friend_actions.add_theme_constant_override("h_separation", 10)
	friend_actions.add_theme_constant_override("v_separation", 10)
	friends_tab.add_child(friend_actions)
	var add_friend := Button.new()
	add_friend.text = tr("GAME_ADD_FRIEND")
	add_friend.pressed.connect(_on_add_friend_pressed)
	friend_actions.add_child(add_friend)
	friends_select = OptionButton.new()
	friends_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	friend_actions.add_child(friends_select)
	var invite := Button.new()
	invite.text = tr("GAME_INVITE_TO_ROOM")
	invite.pressed.connect(_on_invite_pressed)
	friend_actions.add_child(invite)
	var accept_friend := Button.new()
	accept_friend.text = tr("GAME_ACCEPT_FRIEND")
	accept_friend.pressed.connect(_on_accept_friend_pressed)
	friend_actions.add_child(accept_friend)
	var reject_friend := Button.new()
	reject_friend.text = tr("GAME_REJECT_FRIEND")
	reject_friend.pressed.connect(_on_reject_friend_pressed)
	friend_actions.add_child(reject_friend)
	var block_friend := Button.new()
	block_friend.text = tr("GAME_BLOCK_FRIEND")
	block_friend.pressed.connect(_on_block_friend_pressed)
	friend_actions.add_child(block_friend)
	var refresh_friends := Button.new()
	refresh_friends.text = tr("GAME_REFRESH_FRIENDS")
	refresh_friends.pressed.connect(_refresh_friends)
	friends_tab.add_child(refresh_friends)
	var back := Button.new()
	back.text = tr("GAME_BACK")
	back.pressed.connect(_return_to_main_menu)
	lobby_panel.add_child(back)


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
	ready_button = Button.new()
	ready_button.text = tr("GAME_READY")
	ready_button.visible = false
	ready_button.pressed.connect(_on_ready_pressed)
	match_panel.add_child(ready_button)
	start_button = Button.new()
	start_button.text = tr("GAME_START_MATCH")
	start_button.disabled = true
	start_button.visible = false
	start_button.pressed.connect(func() -> void: await GameManager.send_room_command(GameManager.OP_START, {}))
	match_panel.add_child(start_button)
	var host_actions := VBoxContainer.new()
	match_panel.add_child(host_actions)
	kick_select = OptionButton.new()
	kick_select.visible = false
	kick_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_actions.add_child(kick_select)
	kick_button = Button.new()
	kick_button.text = tr("GAME_REMOVE_PLAYER")
	kick_button.visible = false
	kick_button.pressed.connect(_on_kick_pressed)
	host_actions.add_child(kick_button)
	cancel_room_button = Button.new()
	cancel_room_button.text = tr("GAME_CANCEL_ROOM")
	cancel_room_button.visible = false
	cancel_room_button.pressed.connect(_on_cancel_room_pressed)
	host_actions.add_child(cancel_room_button)
	var back := Button.new()
	back.text = tr("GAME_BACK_TO_LOBBY")
	back.pressed.connect(_on_back_to_lobby)
	match_panel.add_child(back)
	var accept_invite := Button.new()
	accept_invite.name = "AcceptInviteButton"
	accept_invite.text = tr("GAME_ACCEPT_INVITE")
	accept_invite.visible = false
	accept_invite.pressed.connect(_on_accept_invite_pressed)
	match_panel.add_child(accept_invite)
	var decline_invite := Button.new()
	decline_invite.name = "DeclineInviteButton"
	decline_invite.text = tr("GAME_DECLINE_INVITE")
	decline_invite.visible = false
	decline_invite.pressed.connect(_on_decline_invite_pressed)
	match_panel.add_child(decline_invite)
	invite_button = Button.new()
	invite_button.text = tr("GAME_INVITE_TO_ROOM")
	invite_button.visible = false
	invite_button.pressed.connect(_on_invite_pressed)
	match_panel.add_child(invite_button)


func _line_edit(parent: Node, label_key: String, placeholder_key: String) -> LineEdit:
	var field_group := VBoxContainer.new()
	field_group.add_theme_constant_override("separation", 5)
	parent.add_child(field_group)
	var field_label := Label.new()
	field_label.text = tr(label_key)
	field_group.add_child(field_label)
	var field := LineEdit.new()
	field.placeholder_text = tr(placeholder_key)
	field.add_theme_stylebox_override("normal", UIStyle.box(UIStyle.INSET, UIStyle.BORDER))
	field.custom_minimum_size.y = 44
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.focus_mode = Control.FOCUS_ALL
	field_group.add_child(field)
	return field


func _set_view(view_name: String) -> void:
	for child in root_column.get_children():
		if child.name in ["SingleplayerPanel", "AuthForm", "ProfilePanel", "LobbyPanel", "MatchPanel"]:
			child.visible = child.name == {
				"singleplayer": "SingleplayerPanel",
				"auth": "AuthForm",
				"profile": "ProfilePanel",
				"lobby": "LobbyPanel",
				"match": "MatchPanel",
			}.get(view_name, "")
	if view_name == "auth":
		email_field.call_deferred("grab_focus")
	elif view_name == "singleplayer":
		singleplayer_name.call_deferred("grab_focus")
	elif view_name == "profile":
		_refresh_profile()


func open_view(view_name: String) -> void:
	GameManager.navigate_flow(view_name)
	if view_name == "lobby" and GameManager.session != null:
		status_label.text = tr("GAME_CONNECTED") % GameManager.username
		_refresh_rooms()
		_refresh_friends()
	elif view_name == "profile":
		_refresh_profile()


func _refresh_profile() -> void:
	if profile_name_label == null:
		return
	profile_name_label.text = GameManager.username
	var saved: Snapshot = PersistentServer.load_snapshot("match_history")
	var history: Dictionary = saved.snapshot if saved != null else {}
	profile_record_label.text = tr("GAME_ACCOUNT_RECORD") % [
		int(history.get("matches", 0)),
		int(history.get("wins", 0)),
		int(history.get("losses", 0)),
		int(history.get("draws", 0)),
	]


func _return_to_main_menu() -> void:
	if not GameManager.flow_history.is_empty() and GameManager.flow_history.back() == "match":
		await _on_back_to_lobby()
		return
	GameManager.back_from_flow()


func _on_profile_multiplayer_pressed() -> void:
	GameManager.navigate_flow("lobby")
	status_label.text = tr("GAME_CONNECTED") % GameManager.username
	await _refresh_rooms()
	await _refresh_friends()


func _on_singleplayer_continue() -> void:
	var arena: Dictionary = ARENAS[singleplayer_arena.get_selected_id()]
	GameManager.configure_singleplayer(
		singleplayer_capacity.get_selected_id(), arena.id, singleplayer_name.text
	)
	GameManager.set_game_state({"new_state": "PLAYING", "reason": "start_match"})
	GlobalEvents.scene_push_requested.emit("res://scenes/world.tscn")


func _on_continue_pressed() -> void:
	await _authenticate(signup_mode)


func _toggle_signup_mode() -> void:
	signup_mode = not signup_mode
	signup_fields.visible = signup_mode
	continue_button.text = tr("GAME_CREATE_ACCOUNT") if signup_mode else tr("GAME_CONTINUE")
	signup_toggle.text = tr("GAME_HAVE_ACCOUNT") if signup_mode else tr("GAME_CREATE_ACCOUNT")


func _on_login_pressed() -> void:
	await _authenticate(false)


func _on_register_pressed() -> void:
	await _authenticate(true)


func _on_birth_date_changed(new_text: String) -> void:
	var digits := ""
	for character in new_text:
		if character >= "0" and character <= "9" and digits.length() < 8:
			digits += character

	var formatted_date := digits
	if digits.length() > 2:
		formatted_date = "%s/%s" % [digits.substr(0, 2), digits.substr(2)]
	if digits.length() > 4:
		formatted_date = "%s/%s/%s" % [digits.substr(0, 2), digits.substr(2, 2), digits.substr(4)]
	if birth_date_field.text != formatted_date:
		var digits_before_caret := 0
		for index in range(mini(birth_date_field.caret_column, new_text.length())):
			var character := new_text.substr(index, 1)
			if character >= "0" and character <= "9":
				digits_before_caret += 1
		birth_date_field.text = formatted_date
		var caret_position := digits_before_caret
		if digits_before_caret > 2:
			caret_position += 1
		if digits_before_caret > 4:
			caret_position += 1
		birth_date_field.caret_column = mini(formatted_date.length(), caret_position)


func _authenticate(create: bool) -> void:
	var email_pattern := RegEx.new()
	email_pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")
	if email_pattern.search(email_field.text.strip_edges()) == null or password_field.text.length() < 8:
		status_label.text = tr("GAME_INVALID_CREDENTIAL_FIELDS")
		return
	var birth_date_iso := ""
	if create or not birth_date_field.text.strip_edges().is_empty():
		var nickname_pattern := RegEx.new()
		nickname_pattern.compile("^[A-Za-z0-9_]{3,24}$")
		if create and nickname_pattern.search(nickname_field.text) == null:
			status_label.text = tr("GAME_INVALID_REGISTRATION_FIELDS")
			return
		var birth_date_pattern := RegEx.new()
		birth_date_pattern.compile("^\\d{2}/\\d{2}/\\d{4}$")
		if birth_date_pattern.search(birth_date_field.text.strip_edges()) == null:
			status_label.text = tr("GAME_INVALID_REGISTRATION_FIELDS")
			return
		var date_parts := birth_date_field.text.split("/")
		var day := int(date_parts[0])
		var month := int(date_parts[1])
		var year := int(date_parts[2])
		var days_in_month := [31, 29 if _is_leap_year(year) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
		if year < 1 or month < 1 or month > 12 or day < 1 or day > days_in_month[month - 1]:
			status_label.text = tr("GAME_INVALID_REGISTRATION_FIELDS")
			return
		birth_date_iso = "%04d-%02d-%02d" % [year, month, day]
	status_label.text = tr("GAME_CONNECTING")
	continue_button.disabled = true
	signup_toggle.disabled = true
	var error_message: String = await GameManager.authenticate(
		email_field.text,
		password_field.text,
		nickname_field.text,
		birth_date_iso,
		create
	)
	continue_button.disabled = false
	signup_toggle.disabled = false
	if not error_message.is_empty():
		status_label.text = error_message
		return
	status_label.text = tr("GAME_CONNECTED") % GameManager.username
	GameManager.navigate_flow("profile")
	_refresh_profile()


func _is_leap_year(year: int) -> bool:
	return year % 400 == 0 or (year % 4 == 0 and year % 100 != 0)


func _refresh_rooms() -> void:
	if GameManager.session == null:
		return
	var selected_arena := arena_filter.get_selected_id()
	var arena_id := str(ARENAS[selected_arena].id) if selected_arena >= 0 else ""
	var result := await GameManager.list_rooms(capacity_filter.get_selected_id(), arena_id)
	for child in room_list.get_children():
		room_list.remove_child(child)
		child.queue_free()
	for room: Dictionary in result.get("rooms", []):
		_add_room_card(room)
	if room_list.get_child_count() == 0:
		_show_room_placeholder(str(result.error) if result.has("error") else tr("GAME_PUBLIC_ROOMS") + " · 0")
	if result.has("error"):
		status_label.text = str(result.error)


func _show_room_placeholder(message: String) -> void:
	var placeholder := Label.new()
	placeholder.text = message
	placeholder.custom_minimum_size.y = 72
	placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIStyle.caption(placeholder)
	room_list.add_child(placeholder)


func _add_room_card(room: Dictionary) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.INSET, UIStyle.BORDER, 10, 16))
	room_list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 2)
	row.add_child(details)
	var name_label := Label.new()
	name_label.text = str(room.get("name", ""))
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	details.add_child(name_label)
	var info := Label.new()
	info.text = "%s  ·  %s/%s" % [room.get("arenaId", ""), room.get("players", 0), room.get("capacity", 0)]
	UIStyle.caption(info)
	details.add_child(info)
	var join := Button.new()
	join.text = tr("GAME_CONTINUE")
	UIStyle.button_style(join, true)
	join.pressed.connect(_on_room_selected.bind(str(room.get("matchId", ""))))
	row.add_child(join)


func _on_room_selected(match_id: String) -> void:
	var error_message: String = await GameManager.join_room(match_id)
	if error_message.is_empty():
		GameManager.navigate_flow("match")
		status_label.text = tr("GAME_ROOM_JOINED")
	else:
		status_label.text = error_message


func _on_create_room_pressed() -> void:
	if room_name_field.text.strip_edges().is_empty():
		status_label.text = tr("GAME_ROOM_NAME_REQUIRED")
		room_name_field.grab_focus()
		return
	var arena: Dictionary = ARENAS[arena_select.get_selected_id()]
	status_label.text = tr("GAME_CONNECTING")
	var error_message: String = await GameManager.create_room(
		room_name_field.text.strip_edges(), capacity_select.get_item_id(capacity_select.selected), arena.id, private_check.button_pressed
	)
	if error_message.is_empty():
		GameManager.navigate_flow("match")
		status_label.text = tr("GAME_ROOM_CREATED")
	else:
		status_label.text = error_message


func _on_add_friend_pressed() -> void:
	status_label.text = await GameManager.add_friend(friend_name_field.text)
	await _refresh_friends()


func _refresh_friends() -> void:
	friends_select.clear()
	for friend: Variant in await GameManager.list_friends():
		if friend.user != null:
			var relationship := "GAME_FRIEND_ACCEPTED" if friend.state == 0 else "GAME_FRIEND_REQUEST_RECEIVED" if friend.state == 2 else "GAME_FRIEND_REQUEST_SENT"
			var presence := tr("GAME_ONLINE") if GameManager.is_friend_online(str(friend.user.id)) else tr("GAME_OFFLINE")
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
		var presence := tr("GAME_ONLINE") if GameManager.is_friend_online(friend_id) else tr("GAME_OFFLINE")
		friends_select.set_item_text(item_index, "%s  •  %s" % [friend_data.get("username", tr("GAME_FRIEND")), presence])


func _on_accept_friend_pressed() -> void:
	if friends_select.selected < 0:
		return
	var friend_data: Dictionary = friends_select.get_item_metadata(friends_select.selected)
	if friend_data.get("state") != 2:
		status_label.text = tr("GAME_NO_FRIEND_REQUEST")
		return
	status_label.text = await GameManager.accept_friend(str(friend_data.get("id", "")))
	await _refresh_friends()


func _on_reject_friend_pressed() -> void:
	if friends_select.selected < 0:
		return
	var friend_data: Dictionary = friends_select.get_item_metadata(friends_select.selected)
	var friend_id := str(friend_data.get("id", ""))
	if friend_data.get("state") == 2:
		status_label.text = await GameManager.reject_friend_request(friend_id)
	elif friend_data.get("state") == 0:
		status_label.text = await GameManager.remove_friend(friend_id)
	else:
		status_label.text = tr("GAME_NO_FRIEND_REQUEST")
	await _refresh_friends()


func _on_block_friend_pressed() -> void:
	if friends_select.selected < 0:
		return
	var friend_data: Dictionary = friends_select.get_item_metadata(friends_select.selected)
	status_label.text = await GameManager.block_friend(str(friend_data.get("id", "")))
	await _refresh_friends()


func _on_invite_pressed() -> void:
	if friends_select.item_count == 0 or friends_select.selected < 0 or GameManager.match_id.is_empty():
		status_label.text = tr("GAME_INVITE_REQUIRES_ROOM_FRIEND")
		return
	var friend_data: Dictionary = friends_select.get_item_metadata(friends_select.selected)
	if friend_data.get("state") != 0:
		status_label.text = tr("GAME_ONLY_FRIENDS_CAN_BE_INVITED")
		return
	var friend_id := str(friend_data.get("id", ""))
	var error_message := await GameManager.invite_friend(friend_id)
	status_label.text = tr("GAME_INVITE_SENT") if error_message.is_empty() else error_message


func _on_match_state(state: Dictionary) -> void:
	var phase := str(state.get("phase", ""))
	GameManager.latest_state = state
	if phase == "lobby":
		if GameManager.flow_history.is_empty() or GameManager.flow_history.back() != "match":
			GameManager.navigate_flow("match")
		await _update_lobby(state)
	elif phase == "countdown":
		status_label.text = tr("GAME_MATCH_STARTS_IN") % (float(state.get("countdownTicks", 0)) / 10.0)
		start_button.disabled = true
		ready_button.disabled = true
	elif phase == "playing":
		GameManager.set_game_state({"new_state": "PLAYING", "reason": "start_match"})
		GlobalEvents.scene_push_requested.emit("res://scenes/world.tscn")
	elif phase == "finished":
		var world := get_tree().root.find_child("World", true, false)
		if world != null:
			match_result_waiting_for_return = true
		else:
			_set_view("lobby")
			var reason := str(state.get("finishReason", ""))
			if reason == "lobby_timeout":
				status_label.text = tr("GAME_LOBBY_EXPIRED")
			elif reason == "host_cancelled":
				status_label.text = tr("GAME_ROOM_CANCELLED")
			elif reason == "empty_lobby":
				status_label.text = tr("GAME_EMPTY_LOBBY_CLOSED")
			else:
				status_label.text = tr("GAME_MATCH_FINISHED") % _winner_name(state)
			await GameManager.leave_room()
			GameManager.match_id = ""
			GameManager.latest_state = {}
			await _refresh_rooms()


func _on_scene_updated(scene_data: Dictionary) -> void:
	if str(scene_data.get("path", "")) != "res://scenes/ui/online_flow.tscn":
		return
	if GameManager.returning_from_singleplayer:
		GameManager.returning_from_singleplayer = false
		_set_view("singleplayer")
		return
	if not match_result_waiting_for_return:
		return
	match_result_waiting_for_return = false
	_set_view("lobby")
	GameManager.latest_state = {}
	await _refresh_rooms()


func _on_match_notice(notice: Dictionary) -> void:
	if notice.get("kind") == "countdown":
		status_label.text = tr("GAME_COUNTDOWN_STARTED")
	elif notice.get("kind") == "finished":
		status_label.text = tr("GAME_RESULT") % notice.get("winner", tr("GAME_DRAW"))


func _update_lobby(state: Dictionary) -> void:
	var players: Array = state.get("players", [])
	var capacity := int(state.get("capacity", players.size()))
	var owner_id := str(state.get("ownerId", ""))
	var is_owner := GameManager.session != null and owner_id == str(GameManager.session.user_id)
	var local_ready := false
	var ready_count := 0
	var names: PackedStringArray = []
	for player: Dictionary in players:
		var is_player_ready: bool = bool(player.get("ready", false))
		if is_player_ready:
			ready_count += 1
		var player_name := str(player.get("username", tr("GAME_FRIEND")))
		names.append("%s  •  %s" % [player_name, tr("GAME_READY") if is_player_ready else tr("GAME_NOT_READY")])
		if GameManager.session != null and str(player.get("userId", "")) == str(GameManager.session.user_id):
			local_ready = is_player_ready
			if not player.get("connected", true):
				await GameManager.leave_room()
				GameManager.latest_state = {}
				_set_view("lobby")
				status_label.text = tr("GAME_REMOVED_FROM_ROOM")
				await _refresh_rooms()
				return
	var arena_id := str(state.get("arenaId", ""))
	var arena_name := arena_id
	for arena: Dictionary in ARENAS:
		if arena.id == arena_id:
			arena_name = tr("GAME_ARENA_%s" % arena_id.to_upper())
	room_status_label.text = tr("GAME_LOBBY_ROOM_STATUS") % [state.get("roomName", tr("GAME_ROOM")), arena_name, players.size(), capacity]
	players_label.text = "\n".join(names)
	if players.size() < capacity:
		players_label.text += "\n" + (tr("GAME_WAITING_FOR_PLAYERS") % (capacity - players.size()))
	ready_button.text = tr("GAME_UNREADY") if local_ready else tr("GAME_READY")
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
	status_label.text = tr("GAME_ROOM_PLAYER_COUNT") % players.size()


func _on_ready_pressed() -> void:
	var current_state := GameManager.latest_state
	var local_id := str(GameManager.session.user_id) if GameManager.session != null else ""
	var currently_ready := false
	for player: Dictionary in current_state.get("players", []):
		if str(player.get("userId", "")) == local_id:
			currently_ready = player.get("ready", false)
			break
	await GameManager.send_room_command(GameManager.OP_READY, {"ready": not currently_ready})


func _on_kick_pressed() -> void:
	if kick_select.selected < 0:
		return
	await GameManager.send_room_command(GameManager.OP_KICK, {"userId": kick_select.get_item_metadata(kick_select.selected)})


func _on_cancel_room_pressed() -> void:
	await GameManager.send_room_command(GameManager.OP_CANCEL, {})


func _winner_name(state: Dictionary) -> String:
	var winner := str(state.get("winner", ""))
	if winner == "team_0":
		return tr("GAME_TEAM_ONE")
	if winner == "team_1":
		return tr("GAME_TEAM_TWO")
	if winner.is_empty() or winner == "draw":
		return tr("GAME_DRAW")
	for player: Dictionary in state.get("players", []):
		if str(player.get("userId", "")) == winner:
			return str(player.get("username", winner))
	return winner


func _on_back_to_lobby() -> void:
	await GameManager.leave_room()
	GameManager.latest_state = {}
	GameManager.back_from_flow()
	await _refresh_rooms()


func _on_invite_received(invite: Dictionary) -> void:
	pending_invite_id = str(invite.get("matchId", ""))
	var accept_button := match_panel.get_node("AcceptInviteButton") as Button
	var decline_button := match_panel.get_node("DeclineInviteButton") as Button
	accept_button.visible = not pending_invite_id.is_empty()
	decline_button.visible = not pending_invite_id.is_empty()
	status_label.text = tr("GAME_INVITE_RECEIVED") % [
		invite.get("inviter", tr("GAME_FRIEND")),
		invite.get("roomName", tr("GAME_ROOM")),
		invite.get("remainingLobbySeconds", 0),
	]
	_set_view("match")


func _on_accept_invite_pressed() -> void:
	var error_message: String = await GameManager.join_room(pending_invite_id)
	if error_message.is_empty():
		pending_invite_id = ""
		_set_view("match")
		status_label.text = tr("GAME_INVITE_ACCEPTED")
	else:
		status_label.text = error_message


func _on_decline_invite_pressed() -> void:
	pending_invite_id = ""
	match_panel.get_node("AcceptInviteButton").visible = false
	match_panel.get_node("DeclineInviteButton").visible = false
	_set_view("lobby")
	status_label.text = tr("GAME_INVITE_DECLINED")
