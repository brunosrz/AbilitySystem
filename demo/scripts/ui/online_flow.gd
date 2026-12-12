extends Control

const ARENAS := [
	{"id": "forest_ruins", "label": "Ruínas da Mata"},
	{"id": "lantern_harbor", "label": "Porto das Lanternas"},
	{"id": "volcanic_forge", "label": "Forja Vulcânica"},
	{"id": "hanging_garden", "label": "Jardim Suspenso"},
	{"id": "crystal_crypt", "label": "Cripta de Cristal"},
]

var root_column: VBoxContainer
var status_label: Label
var email_field: LineEdit
var password_field: LineEdit
var nickname_field: LineEdit
var birth_date_field: LineEdit
var signup_fields: VBoxContainer
var lobby_panel: VBoxContainer
var room_list: ItemList
var room_name_field: LineEdit
var capacity_select: OptionButton
var arena_select: OptionButton
var private_check: CheckBox
var friend_name_field: LineEdit
var friends_select: OptionButton
var match_panel: VBoxContainer
var ready_button: Button
var pending_invite_id := ""


func _ready() -> void:
	_build_interface()
	DemoOnline.match_state_received.connect(_on_match_state)
	DemoOnline.match_notice_received.connect(_on_match_notice)
	DemoOnline.invite_received.connect(_on_invite_received)
	if DemoOnline.session != null:
		_set_view("lobby")
		status_label.text = tr("DEMO_CONNECTED") % DemoOnline.username
		await _refresh_rooms()
		await _refresh_friends()


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("101723")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	root_column = VBoxContainer.new()
	root_column.add_theme_constant_override("separation", 12)
	panel.add_child(root_column)
	var title := Label.new()
	title.text = tr("DEMO_ONLINE_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	root_column.add_child(title)
	status_label = Label.new()
	status_label.text = tr("DEMO_ONLINE_WELCOME")
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_column.add_child(status_label)
	_build_auth_form()
	_build_lobby_form()
	_build_match_form()
	_set_view("auth")


func _build_auth_form() -> void:
	var auth := VBoxContainer.new()
	auth.name = "AuthForm"
	root_column.add_child(auth)
	email_field = _line_edit(auth, "DEMO_EMAIL", "DEMO_EMAIL_HINT")
	password_field = _line_edit(auth, "DEMO_PASSWORD", "DEMO_PASSWORD_HINT")
	password_field.secret = true
	signup_fields = VBoxContainer.new()
	auth.add_child(signup_fields)
	nickname_field = _line_edit(signup_fields, "DEMO_NICKNAME", "DEMO_NICKNAME_HINT")
	birth_date_field = _line_edit(signup_fields, "DEMO_BIRTH_DATE", "DEMO_BIRTH_DATE_HINT")
	var actions := HBoxContainer.new()
	auth.add_child(actions)
	var login := Button.new()
	login.text = tr("DEMO_LOGIN")
	login.pressed.connect(_on_login_pressed)
	actions.add_child(login)
	var register := Button.new()
	register.text = tr("DEMO_CREATE_ACCOUNT")
	register.pressed.connect(_on_register_pressed)
	actions.add_child(register)
	var note := Label.new()
	note.text = tr("DEMO_PRIVACY_NOTE")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auth.add_child(note)


func _build_lobby_form() -> void:
	lobby_panel = VBoxContainer.new()
	lobby_panel.name = "LobbyPanel"
	root_column.add_child(lobby_panel)
	var room_heading := Label.new()
	room_heading.text = tr("DEMO_PUBLIC_ROOMS")
	lobby_panel.add_child(room_heading)
	room_list = ItemList.new()
	room_list.custom_minimum_size = Vector2(0, 150)
	room_list.item_activated.connect(_on_room_selected)
	lobby_panel.add_child(room_list)
	var refresh := Button.new()
	refresh.text = tr("DEMO_REFRESH_ROOMS")
	refresh.pressed.connect(_refresh_rooms)
	lobby_panel.add_child(refresh)
	var create_heading := Label.new()
	create_heading.text = tr("DEMO_CREATE_ROOM")
	lobby_panel.add_child(create_heading)
	room_name_field = _line_edit(lobby_panel, "DEMO_ROOM_NAME", "DEMO_ROOM_NAME_HINT")
	var settings := HBoxContainer.new()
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
	var friend_actions := HBoxContainer.new()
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
	var refresh_friends := Button.new()
	refresh_friends.text = tr("DEMO_REFRESH_FRIENDS")
	refresh_friends.pressed.connect(_refresh_friends)
	lobby_panel.add_child(refresh_friends)


func _build_match_form() -> void:
	match_panel = VBoxContainer.new()
	match_panel.name = "MatchPanel"
	root_column.add_child(match_panel)
	var ready := Button.new()
	ready.text = tr("DEMO_READY")
	ready.pressed.connect(func() -> void: await DemoOnline.send_room_command(1, {"ready": true}))
	match_panel.add_child(ready)
	ready_button = Button.new()
	ready_button.text = tr("DEMO_START_MATCH")
	ready_button.pressed.connect(func() -> void: await DemoOnline.send_room_command(2, {}))
	match_panel.add_child(ready_button)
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
	var invite_from_room := Button.new()
	invite_from_room.text = tr("DEMO_INVITE_TO_ROOM")
	invite_from_room.pressed.connect(_on_invite_pressed)
	match_panel.add_child(invite_from_room)


func _line_edit(parent: Node, label_key: String, placeholder_key: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = "%s — %s" % [tr(label_key), tr(placeholder_key)]
	field.custom_minimum_size.y = 38
	parent.add_child(field)
	return field


func _set_view(view_name: String) -> void:
	for child in root_column.get_children():
		if child.name in ["AuthForm", "LobbyPanel", "MatchPanel"]:
			child.visible = child.name == {"auth": "AuthForm", "lobby": "LobbyPanel", "match": "MatchPanel"}.get(view_name, "")


func _on_login_pressed() -> void:
	await _authenticate(false)


func _on_register_pressed() -> void:
	await _authenticate(true)


func _authenticate(create: bool) -> void:
	if email_field.text.strip_edges().is_empty() or password_field.text.length() < 8:
		status_label.text = tr("DEMO_INVALID_CREDENTIAL_FIELDS")
		return
	if create and (not nickname_field.text.is_valid_identifier() or nickname_field.text.contains(" ") or birth_date_field.text.is_empty()):
		status_label.text = tr("DEMO_INVALID_REGISTRATION_FIELDS")
		return
	status_label.text = tr("DEMO_CONNECTING")
	var error_message: String = await DemoOnline.authenticate(
		email_field.text, password_field.text, nickname_field.text, birth_date_field.text, create
	)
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
	var result := await DemoOnline.list_rooms()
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
			friends_select.add_item("%s  •  %s" % [friend.user.username, tr(relationship)], friends_select.item_count)
			friends_select.set_item_metadata(friends_select.item_count - 1, {"id": friend.user.id, "state": friend.state})
	if friends_select.item_count > 0:
		friends_select.select(0)


func _on_accept_friend_pressed() -> void:
	if friends_select.selected < 0:
		return
	var friend_data: Dictionary = friends_select.get_item_metadata(friends_select.selected)
	if friend_data.get("state") != 2:
		status_label.text = tr("DEMO_NO_FRIEND_REQUEST")
		return
	status_label.text = await DemoOnline.accept_friend(str(friend_data.get("id", "")))
	await _refresh_friends()


func _on_invite_pressed() -> void:
	if friends_select.item_count == 0 or DemoOnline.match_id.is_empty():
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
	if phase == "lobby":
		_set_view("match")
		status_label.text = tr("DEMO_ROOM_PLAYER_COUNT") % state.get("players", []).size()
	elif phase == "countdown":
		status_label.text = tr("DEMO_MATCH_STARTS_IN") % (float(state.get("countdownTicks", 0)) / 10.0)
	elif phase == "playing":
		if get_tree().current_scene.scene_file_path != "res://scenes/world.tscn":
			get_tree().change_scene_to_file("res://scenes/world.tscn")
	elif phase == "finished":
		status_label.text = tr("DEMO_MATCH_FINISHED") % state.get("winner", tr("DEMO_DRAW"))
		get_tree().change_scene_to_file("res://scenes/ui/online_flow.tscn")


func _on_match_notice(notice: Dictionary) -> void:
	if notice.get("kind") == "countdown":
	status_label.text = tr("DEMO_COUNTDOWN_STARTED")
	elif notice.get("kind") == "finished":
		status_label.text = tr("DEMO_RESULT") % notice.get("winner", tr("DEMO_DRAW"))


func _on_back_to_lobby() -> void:
	await DemoOnline.leave_room()
	_set_view("lobby")
	await _refresh_rooms()


func _on_invite_received(invite: Dictionary) -> void:
	pending_invite_id = str(invite.get("matchId", ""))
	var accept_button := match_panel.get_node("AcceptInviteButton") as Button
	accept_button.visible = not pending_invite_id.is_empty()
	status_label.text = tr("DEMO_INVITE_RECEIVED") % [invite.get("inviter", tr("DEMO_FRIEND")), invite.get("roomName", tr("DEMO_ROOM"))]
	_set_view("match")


func _on_accept_invite_pressed() -> void:
	var error_message: String = await DemoOnline.join_room(pending_invite_id)
	if error_message.is_empty():
		pending_invite_id = ""
		_set_view("match")
		status_label.text = tr("DEMO_INVITE_ACCEPTED")
	else:
		status_label.text = error_message
