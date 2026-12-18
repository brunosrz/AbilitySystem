extends Control

const ARENAS := [
	{"id": "forest_ruins", "label": "Ruínas da Mata"},
	{"id": "lantern_harbor", "label": "Porto das Lanternas"},
	{"id": "volcanic_forge", "label": "Forja Vulcânica"},
	{"id": "hanging_garden", "label": "Jardim Suspenso"},
	{"id": "crystal_crypt", "label": "Cripta de Cristal"},
]

var pending_invite_id := ""
var signup_mode := false
var match_result_waiting_for_return := false
var initial_view := ""


@onready var status_label: Label = $Outer/Center/Card/Scroll/Margin/Column/Status
@onready var email_field: LineEdit = $Outer/Center/Card/Scroll/Margin/Column/AuthForm/EmailGroup/Email
@onready var password_field: LineEdit = $Outer/Center/Card/Scroll/Margin/Column/AuthForm/PasswordGroup/Password
@onready var nickname_field: LineEdit = $Outer/Center/Card/Scroll/Margin/Column/AuthForm/Registration/NicknameGroup/Nickname
@onready var birth_date_field: LineEdit = $Outer/Center/Card/Scroll/Margin/Column/AuthForm/Registration/BirthDateGroup/BirthDate
@onready var signup_fields: VBoxContainer = $Outer/Center/Card/Scroll/Margin/Column/AuthForm/Registration
@onready var lobby_panel: VBoxContainer = $Outer/Center/Card/Scroll/Margin/Column/LobbyPanel
@onready var room_list: ItemList = $Outer/Center/Card/Scroll/Margin/Column/LobbyPanel/Pages/Rooms/RoomList
@onready var room_name_field: LineEdit = $Outer/Center/Card/Scroll/Margin/Column/LobbyPanel/Pages/Create/NameGroup/Name
@onready var capacity_filter: OptionButton = $Outer/Center/Card/Scroll/Margin/Column/LobbyPanel/Pages/Rooms/Filters/Capacity
@onready var arena_filter: OptionButton = $Outer/Center/Card/Scroll/Margin/Column/LobbyPanel/Pages/Rooms/Filters/Arena
@onready var capacity_select: OptionButton = $Outer/Center/Card/Scroll/Margin/Column/LobbyPanel/Pages/Create/Capacity
@onready var arena_select: OptionButton = $Outer/Center/Card/Scroll/Margin/Column/LobbyPanel/Pages/Create/Arena
@onready var private_check: CheckBox = $Outer/Center/Card/Scroll/Margin/Column/LobbyPanel/Pages/Create/Private
@onready var friend_name_field: LineEdit = $Outer/Center/Card/Scroll/Margin/Column/LobbyPanel/Pages/Friends/NameGroup/Name
@onready var friends_select: OptionButton = $Outer/Center/Card/Scroll/Margin/Column/LobbyPanel/Pages/Friends/Select
@onready var match_panel: VBoxContainer = $Outer/Center/Card/Scroll/Margin/Column/MatchPanel
@onready var room_status_label: Label = $Outer/Center/Card/Scroll/Margin/Column/MatchPanel/Status
@onready var players_label: Label = $Outer/Center/Card/Scroll/Margin/Column/MatchPanel/Players
@onready var ready_button: Button = $Outer/Center/Card/Scroll/Margin/Column/MatchPanel/Ready
@onready var start_button: Button = $Outer/Center/Card/Scroll/Margin/Column/MatchPanel/Start
@onready var kick_select: OptionButton = $Outer/Center/Card/Scroll/Margin/Column/MatchPanel/KickSelect
@onready var kick_button: Button = $Outer/Center/Card/Scroll/Margin/Column/MatchPanel/Kick
@onready var cancel_room_button: Button = $Outer/Center/Card/Scroll/Margin/Column/MatchPanel/Cancel
@onready var singleplayer_panel: VBoxContainer = $Outer/Center/Card/Scroll/Margin/Column/SingleplayerPanel
@onready var profile_panel: VBoxContainer = $Outer/Center/Card/Scroll/Margin/Column/ProfilePanel
@onready var profile_name_label: Label = $Outer/Center/Card/Scroll/Margin/Column/ProfilePanel/Name
@onready var profile_record_label: Label = $Outer/Center/Card/Scroll/Margin/Column/ProfilePanel/Record
@onready var singleplayer_capacity: OptionButton = $Outer/Center/Card/Scroll/Margin/Column/SingleplayerPanel/Capacity
@onready var singleplayer_arena: OptionButton = $Outer/Center/Card/Scroll/Margin/Column/SingleplayerPanel/Arena
@onready var singleplayer_name: LineEdit = $Outer/Center/Card/Scroll/Margin/Column/SingleplayerPanel/NameGroup/Name
@onready var continue_button: Button = $Outer/Center/Card/Scroll/Margin/Column/AuthForm/Actions/Continue
@onready var signup_toggle: Button = $Outer/Center/Card/Scroll/Margin/Column/AuthForm/Actions/Toggle
@onready var auth_form: VBoxContainer = $Outer/Center/Card/Scroll/Margin/Column/AuthForm
@onready var root_column: VBoxContainer = $Outer/Center/Card/Scroll/Margin/Column
@onready var card_panel: PanelContainer = $Outer/Center/Card
@onready var invite_button: Button = $Outer/Center/Card/Scroll/Margin/Column/MatchPanel/Invite

func set_initial_view(view_name: String) -> void:
	initial_view = view_name


func _ready() -> void:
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


func _show_lobby_tab_0() -> void:
	_show_lobby_tab(0)


func _show_lobby_tab_1() -> void:
	_show_lobby_tab(1)


func _show_lobby_tab_2() -> void:
	_show_lobby_tab(2)


func _show_lobby_tab(index: int) -> void:
	var pages := lobby_panel.get_node("Pages")
	for i in range(pages.get_child_count()):
		pages.get_child(i).visible = i == index


func _refresh_rooms_for_filter(_index: int) -> void:
	await _refresh_rooms()


func _join_selected_room() -> void:
	var selected := room_list.get_selected_items()
	if not selected.is_empty():
		await _on_room_selected(str(room_list.get_item_metadata(selected[0])))


func _start_match() -> void:
	await GameManager.send_room_command(GameManager.OP_START, {})


func _set_view(view_name: String) -> void:
	if view_name == "singleplayer":
		status_label.text = ""
	elif view_name == "auth":
		status_label.text = tr("GAME_ONLINE_WELCOME")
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
	room_list.clear()
	for room: Dictionary in result.get("rooms", []):
		var index := room_list.add_item("%s  ·  %s  ·  %s/%s" % [
			room.get("name", ""), room.get("arenaId", ""), room.get("players", 0), room.get("capacity", 0)
		])
		room_list.set_item_metadata(index, str(room.get("matchId", "")))
	if result.has("error"):
		status_label.text = str(result.error)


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
