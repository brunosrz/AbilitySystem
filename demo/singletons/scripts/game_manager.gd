extends Node


signal match_state_received(state: Dictionary)
signal match_notice_received(notice: Dictionary)
signal connection_changed(connected: bool)
signal invite_received(invite: Dictionary)
signal friends_presence_changed

const ROOM_CREATE_RPC := "game_create_room"
const ROOM_LIST_RPC := "game_list_rooms"
const PROFILE_RPC := "game_register_profile"
const PROFILE_STATUS_RPC := "game_profile_status"
const SNAPSHOT_SAVE_RPC := "game_save_snapshot"
const SNAPSHOT_LOAD_RPC := "game_load_snapshot"
const INVITE_RPC := "game_invite_friend"
const MATCH_DURATION_SECONDS := 10 * 60
const OP_READY := 1
const OP_START := 2
const OP_INPUT := 3
const OP_KICK := 4
const OP_CANCEL := 5

var client: Variant
var session: Variant
var socket: Variant
var match_id := ""
var username := ""
var requested_view := ""
var local_mode := false
var returning_from_singleplayer := false
var local_capacity := 2
var local_arena_id := "forest_ruins"
var local_player_name := "Player"
var online_friend_ids: Dictionary = {}
var _input_sequence := 0
var latest_state: Dictionary = {}
var _last_saved_match_id := ""
var _followed_friend_ids := PackedStringArray()

enum GameState { MENU, FLOW, PLAYING, PAUSED, SETTINGS, QUIT_CONFIRMATION }

var current_game_state: GameState = GameState.MENU
var _previous_game_state: GameState = GameState.MENU
var _overlay_returns: Array[GameState] = []
var flow_history: Array[String] = []
var flow_return_to_settings := false
signal flow_view_requested(view_name: String)
signal flow_back_requested


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	get_tree().paused = false

	GlobalEvents.request_game_state_change.connect(set_game_state)
	GlobalEvents.return_to_previous_state_requested.connect(_on_return_to_previous_state_requested)
	GlobalEvents.quit_confirmed.connect(_on_quit_confirmed)
	GlobalEvents.quit_cancelled.connect(_on_quit_cancelled)


func set_game_state(state_request_data: Dictionary) -> void:
	var new_state_key = state_request_data.get("new_state", "")
	if new_state_key.is_empty():
		printerr("GameManager: Tentativa de mudar o estado do jogo sem 'new_state' no dicionário.")
		return

	var new_state_index = GameState.keys().find(new_state_key)
	if new_state_index == -1:
		printerr("GameManager: Estado de jogo inválido solicitado: %s" % new_state_key)
		return
	var new_state = GameState.values()[new_state_index]

	if new_state == current_game_state:
		return

	var old_state = current_game_state

	var returning_to_overlay: bool = not _overlay_returns.is_empty() and new_state == _overlay_returns.back()
	if new_state == GameState.PAUSED and old_state != GameState.PLAYING and not returning_to_overlay:
		return
	if old_state in [GameState.SETTINGS, GameState.QUIT_CONFIRMATION] and not _overlay_returns.is_empty() and new_state == _overlay_returns.back():
		_overlay_returns.pop_back()
	elif new_state in [GameState.SETTINGS, GameState.QUIT_CONFIRMATION]:
		_overlay_returns.append(old_state)
	elif new_state in [GameState.MENU, GameState.FLOW, GameState.PLAYING]:
		_overlay_returns.clear()
	_previous_game_state = _overlay_returns.back() if not _overlay_returns.is_empty() else old_state

	current_game_state = new_state
	print(
		(
			"GameManager: Mudando estado de %s para %s. Previous state: %s"
			% [
				GameState.keys()[old_state],
				GameState.keys()[new_state],
				GameState.keys()[_previous_game_state]
			]
		)
	)

	match current_game_state:
		GameState.MENU, GameState.FLOW:
			get_tree().paused = false
			GlobalEvents.hide_quit_confirmation_requested.emit()
		GameState.PLAYING:
			get_tree().paused = false
			GlobalEvents.hide_quit_confirmation_requested.emit()
		GameState.PAUSED:
			get_tree().paused = true
			GlobalEvents.hide_quit_confirmation_requested.emit()
		GameState.SETTINGS:
			get_tree().paused = _overlay_returns.has(GameState.PAUSED) or _overlay_returns.has(GameState.PLAYING)
			GlobalEvents.hide_quit_confirmation_requested.emit()
		GameState.QUIT_CONFIRMATION:
			get_tree().paused = _overlay_returns.has(GameState.PAUSED) or _overlay_returns.has(GameState.PLAYING)
			GlobalEvents.show_quit_confirmation_requested.emit()

	GlobalEvents.game_state_updated.emit(
		{
			"new_state": GameState.keys()[new_state],
			"previous_state": GameState.keys()[old_state],
			"is_paused": get_tree().paused
		}
	)


func _on_quit_confirmed() -> void:
	get_tree().quit()


func _on_quit_cancelled() -> void:
	print(
		(
			"GameManager: Quit cancelled. Returning to previous state: %s"
			% GameState.keys()[_previous_game_state]
		)
	)

	_on_return_to_previous_state_requested()


func _on_return_to_previous_state_requested() -> void:
	var target: GameState = _overlay_returns.back() if not _overlay_returns.is_empty() else GameState.MENU
	set_game_state({"new_state": GameState.keys()[target], "reason": "return_from_menu"})


func navigate_flow(view_name: String, reset: bool = false) -> void:
	if reset:
		flow_history.clear()
	if flow_history.is_empty() or flow_history.back() != view_name:
		flow_history.append(view_name)
	flow_view_requested.emit(view_name)


func back_from_flow() -> void:
	if flow_history.size() > 1:
		flow_history.pop_back()
		flow_view_requested.emit(flow_history.back())
	else:
		flow_history.clear()
		if flow_return_to_settings:
			flow_return_to_settings = false
			set_game_state({"new_state": "MENU", "reason": "restore_settings_parent"})
			set_game_state({"new_state": "SETTINGS", "reason": "return_from_account"})
		else:
			set_game_state({"new_state": "MENU", "reason": "back_from_flow"})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		match current_game_state:
			GameState.PLAYING:
				set_game_state(
					{"new_state": GameState.keys()[GameState.PAUSED], "reason": "user_pause"}
				)
			GameState.PAUSED:
				set_game_state(
					{"new_state": GameState.keys()[GameState.PLAYING], "reason": "user_unpause"}
				)
			GameState.SETTINGS:
				GlobalEvents.return_to_previous_state_requested.emit()
			GameState.FLOW:
				flow_back_requested.emit()
			GameState.QUIT_CONFIRMATION:
				_on_quit_cancelled()
			GameState.MENU:
				set_game_state({"new_state": "QUIT_CONFIRMATION", "reason": "user_exit"})
		get_viewport().set_input_as_handled()


func authenticate(email: String, password: String, nickname: String, birth_date: String, create: bool) -> String:
	var host := str(ProjectSettings.get_setting("nakama/host", "127.0.0.1"))
	var port := int(ProjectSettings.get_setting("nakama/port", 7350))
	var scheme := str(ProjectSettings.get_setting("nakama/scheme", "http"))
	var server_key := str(ProjectSettings.get_setting("nakama/server_key", "defaultkey"))
	client = Nakama.create_client(server_key, host, port, scheme, 3, NakamaLogger.LOG_LEVEL.ERROR)
	var auth_username: Variant = nickname if create else null
	session = await client.authenticate_email_async(email.strip_edges(), password, auth_username, create)
	if session.is_exception():
		return str(session.get_exception())
	username = str(session.username)
	if create:
		var profile_result: Variant = await _rpc_async(PROFILE_RPC, {"birthDate": birth_date})
		if profile_result.is_exception():
			return str(profile_result.get_exception())
	else:
		var profile_status: Variant = await _rpc_async(PROFILE_STATUS_RPC, {})
		if profile_status.is_exception():
			return str(profile_status.get_exception())
		var profile_payload: Variant = JSON.parse_string(profile_status.payload)
		if not profile_payload is Dictionary or not profile_payload.get("registered", false):
			if birth_date.strip_edges().is_empty():
				return tr("GAME_PROFILE_SETUP_REQUIRED")
			var profile_result: Variant = await _rpc_async(PROFILE_RPC, {"birthDate": birth_date})
			if profile_result.is_exception():
				return str(profile_result.get_exception())
	PersistentServer.save_snapshot("player_profile", {"username": username})
	socket = Nakama.create_socket_from(client)
	socket.received_match_state.connect(_on_match_state)
	socket.received_notification.connect(_on_notification)
	socket.received_status_presence.connect(_on_status_presence)
	var connect_result: Variant = await socket.connect_async(session, true)
	if connect_result != OK:
		return "Não foi possível conectar o socket do Nakama."
	connection_changed.emit(true)
	await _sync_match_history_from_cloud()
	return ""


func configure_singleplayer(capacity: int, arena_id: String, player_name: String = "Player") -> void:
	local_mode = true
	returning_from_singleplayer = false
	local_capacity = 4 if capacity == 4 else 2
	local_arena_id = arena_id
	local_player_name = player_name.strip_edges().left(24)
	if local_player_name.is_empty():
		local_player_name = "Player"
	match_id = ""
	latest_state = {}


func _rpc_async(rpc_id: String, payload: Dictionary) -> Variant:
	return await client.rpc_async(session, rpc_id, JSON.stringify(payload))


func list_rooms(capacity: int = 0, arena_id: String = "") -> Dictionary:
	var result: Variant = await _rpc_async(ROOM_LIST_RPC, {
		"capacity": capacity if capacity > 0 else null,
		"arenaId": arena_id if not arena_id.is_empty() else null,
	})
	if result.is_exception():
		return {"error": str(result.get_exception()), "rooms": []}
	var parsed: Variant = JSON.parse_string(result.payload)
	return parsed if parsed is Dictionary else {"rooms": []}


func create_room(room_name: String, capacity: int, arena_id: String, private_room: bool) -> String:
	if room_name.strip_edges().is_empty():
		return tr("GAME_ROOM_NAME_REQUIRED")
	var result: Variant = await _rpc_async(ROOM_CREATE_RPC, {
		"name": room_name, "capacity": capacity, "arenaId": arena_id, "private": private_room,
	})
	if result.is_exception():
		return str(result.get_exception())
	var payload: Variant = JSON.parse_string(result.payload)
	if not payload is Dictionary:
		return "Resposta inválida do servidor ao criar sala."
	return await join_room(str(payload.get("matchId", "")))


func join_room(p_match_id: String) -> String:
	if p_match_id.is_empty():
		return "ID da sala inválido."
	if socket == null:
		return "O socket do Nakama não está conectado."
	match_id = p_match_id
	var result: Variant = await socket.join_match_async(p_match_id)
	if result == null:
		match_id = ""
		return "O servidor não respondeu ao pedido para entrar na sala."
	if result.is_exception():
		match_id = ""
		return str(result.get_exception())
	return ""


func leave_room() -> void:
	if socket != null and not match_id.is_empty():
		await socket.leave_match_async(match_id)
	match_id = ""
	local_mode = false


func send_room_command(op_code: int, payload: Dictionary) -> void:
	if socket != null and not match_id.is_empty():
		await socket.send_match_state_async(match_id, op_code, JSON.stringify(payload))


func send_input(axis: float, jump: bool, attack: String = "", aim: Vector2 = Vector2.RIGHT, sprint: bool = false, dash: bool = false) -> void:
	if socket == null or match_id.is_empty():
		return
	_input_sequence += 1
	await socket.send_match_state_async(match_id, OP_INPUT, JSON.stringify({
		"sequence": _input_sequence, "axis": axis, "jump": jump, "attack": attack, "aimX": aim.x, "aimY": aim.y, "sprint": sprint, "dash": dash,
	}))


func invite_friend(friend_id: String) -> String:
	var result: Variant = await _rpc_async(INVITE_RPC, {"matchId": match_id, "friendId": friend_id.strip_edges()})
	return str(result.get_exception()) if result.is_exception() else ""


func add_friend(username_or_id: String) -> String:
	var result: Variant = await client.add_friends_async(session, PackedStringArray(), PackedStringArray([username_or_id.strip_edges()]))
	return str(result.get_exception()) if result.is_exception() else "Solicitação de amizade enviada."


func accept_friend(user_id: String) -> String:
	var result: Variant = await client.add_friends_async(session, PackedStringArray([user_id]), PackedStringArray())
	return str(result.get_exception()) if result.is_exception() else "Solicitação aceita."


func reject_friend_request(user_id: String) -> String:
	var result: Variant = await client.delete_friends_async(session, PackedStringArray([user_id]))
	return str(result.get_exception()) if result.is_exception() else "Pedido de amizade recusado."


func remove_friend(user_id: String) -> String:
	var result: Variant = await client.delete_friends_async(session, PackedStringArray([user_id]))
	return str(result.get_exception()) if result.is_exception() else "Amizade removida."


func block_friend(user_id: String) -> String:
	var result: Variant = await client.block_friends_async(session, PackedStringArray([user_id]))
	return str(result.get_exception()) if result.is_exception() else "Usuário bloqueado."


func list_friends() -> Array:
	var result: Variant = await client.list_friends_async(session, 0, 100)
	if result.is_exception():
		return []
	var friends: Array = result.friends if result.friends is Array else []
	var accepted_ids := PackedStringArray()
	for friend: Variant in friends:
		if friend.user != null and friend.state == 0:
			accepted_ids.append(str(friend.user.id))
	if socket != null:
		var no_longer_friends := PackedStringArray()
		var new_friends := PackedStringArray()
		for user_id: String in _followed_friend_ids:
			if not accepted_ids.has(user_id):
				no_longer_friends.append(user_id)
				online_friend_ids.erase(user_id)
		for user_id: String in accepted_ids:
			if not _followed_friend_ids.has(user_id):
				new_friends.append(user_id)
		if not no_longer_friends.is_empty():
			await socket.unfollow_users_async(no_longer_friends)
		_followed_friend_ids = accepted_ids
		if not new_friends.is_empty():
			var statuses: Variant = await socket.follow_users_async(new_friends, PackedStringArray())
			if not statuses.is_exception():
				for presence: Variant in statuses.presences:
					online_friend_ids[str(presence.user_id)] = true
	return friends


func is_friend_online(user_id: String) -> bool:
	return online_friend_ids.has(user_id)


func _on_match_state(message: Variant) -> void:
	if message.match_id != match_id:
		return
	var parsed: Variant = JSON.parse_string(message.data)
	if not parsed is Dictionary:
		return
	if message.op_code == 101:
		latest_state = parsed
		if parsed.get("phase") == "finished" and message.match_id != _last_saved_match_id:
			_save_match_result(parsed)
			_last_saved_match_id = message.match_id
		match_state_received.emit(parsed)
	elif message.op_code == 102:
		match_notice_received.emit(parsed)


func _on_notification(_notification: Variant) -> void:
	if _notification.code != 103:
		return
	var payload: Variant = JSON.parse_string(_notification.content)
	if payload is Dictionary:
		payload["inviter"] = payload.get("inviterName", _notification.sender_id)
		invite_received.emit(payload)


func _on_status_presence(event: Variant) -> void:
	if event.joins is Array:
		for presence: Variant in event.joins:
			online_friend_ids[str(presence.user_id)] = true
	if event.leaves is Array:
		for presence: Variant in event.leaves:
			online_friend_ids.erase(str(presence.user_id))
	friends_presence_changed.emit()


func _save_match_result(state: Dictionary) -> void:
	var winner := str(state.get("winner", "draw"))
	var local_team := -1
	var local_deaths := 0
	var local_respawns := 0
	for player: Dictionary in state.get("players", []):
		if str(player.get("userId", "")) == str(session.user_id):
			local_team = int(player.get("team", -1))
			local_deaths = int(player.get("deaths", 0))
			local_respawns = int(player.get("respawns", 0))
			break
	var won := winner == str(session.user_id) or (winner == "team_0" and local_team == 0) or (winner == "team_1" and local_team == 1)
	var elapsed_ticks := maxi(0, MATCH_DURATION_SECONDS * 10 - int(state.get("remainingTicks", 0)))
	_record_result({
		"winner": winner,
		"won": won,
		"arena": state.get("arenaId", ""),
		"duration_seconds": elapsed_ticks / 10,
		"deaths": local_deaths,
		"respawns": local_respawns,
		"played_at": Time.get_datetime_string_from_system(true),
	})


func record_singleplayer_result(result: Dictionary) -> void:
	_record_result(result)


func _record_result(result: Dictionary) -> void:
	var previous: Snapshot = PersistentServer.load_snapshot("match_history")
	var history: Dictionary = previous.snapshot.duplicate(true) if previous != null else {"matches": 0, "wins": 0, "draws": 0, "losses": 0, "recent": []}
	history["matches"] = int(history.get("matches", 0)) + 1
	if result.get("winner", "") == "draw":
		history["draws"] = int(history.get("draws", 0)) + 1
	elif result.get("won", false):
		history["wins"] = int(history.get("wins", 0)) + 1
	else:
		history["losses"] = int(history.get("losses", 0)) + 1
	var recent: Array = history.get("recent", [])
	var entry := result.duplicate(true)
	entry.erase("won")
	recent.push_front(entry)
	if recent.size() > 20:
		recent.resize(20)
	history["recent"] = recent
	var updated_at := Time.get_unix_time_from_system()
	PersistentServer.save_snapshot("match_history", history, {"updated_at": updated_at})
	if session != null and client != null:
		_save_snapshot_to_cloud("match_history")


func _save_snapshot_to_cloud(slot: String) -> void:
	var local: Snapshot = PersistentServer.load_snapshot(slot)
	if local == null or session == null or client == null:
		return
	var payload := {
		"snapshot": {
			"snapshot": local.snapshot,
			"metadata": local.metadata,
			"tag_slots": local.tag_slots,
			"version": local.version,
			"checksum": local.checksum,
		},
		"slot": slot,
	}
	var response: Variant = await _rpc_async(SNAPSHOT_SAVE_RPC, payload)
	if response.is_exception():
		push_warning("Nakama snapshot sync failed: %s" % response.get_exception())


func _sync_match_history_from_cloud() -> void:
	if session == null or client == null:
		return
	var response: Variant = await _rpc_async(SNAPSHOT_LOAD_RPC, {"slot": "match_history"})
	if response.is_exception():
		return
	var parsed: Variant = JSON.parse_string(response.payload)
	if not parsed is Dictionary or not parsed.get("snapshot") is Dictionary:
		await _save_snapshot_to_cloud("match_history")
		return
	var remote: Dictionary = parsed.snapshot
	var remote_metadata: Dictionary = remote.get("metadata", {})
	var local: Snapshot = PersistentServer.load_snapshot("match_history")
	var local_updated_at := float(local.metadata.get("updated_at", 0.0)) if local != null else 0.0
	var remote_updated_at := float(remote_metadata.get("updated_at", 0.0))
	if remote_updated_at > local_updated_at and remote.get("snapshot") is Dictionary:
		PersistentServer.save_snapshot(
			"match_history",
			remote.snapshot,
			remote_metadata,
			remote.get("tag_slots", {})
		)
	elif local != null:
		await _save_snapshot_to_cloud("match_history")
