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


func _ready() -> void:
	_build_interface()
	DemoOnline.match_state_received.connect(_on_match_state)
	DemoOnline.match_notice_received.connect(_on_match_notice)
	DemoOnline.invite_received.connect(_on_invite_received)
	DemoOnline.friends_presence_changed.connect(_on_friends_presence_changed)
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
	panel.custom_minimum_size = Vector2(640, minf(760.0, get_viewport_rect().size.y - 48.0))
	center.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	root_column = VBoxContainer.new()
	root_column.add_theme_constant_override("separation", 12)
	scroll.add_child(root_column)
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
	var filters := HBoxContainer.new()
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
	var host_actions := HBoxContainer.new()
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
		if get_tree().current_scene.scene_file_path != "res://scenes/world.tscn":
			get_tree().change_scene_to_file("res://scenes/world.tscn")
	elif phase == "finished":
		if get_tree().current_scene.scene_file_path != "res://scenes/world.tscn":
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
