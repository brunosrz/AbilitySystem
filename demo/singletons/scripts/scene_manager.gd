class_name SceneManager
extends Control

const FLOW_SCENE := "res://scenes/ui/online_flow.tscn"
var _scene_stack: Array[Node] = []
@onready var back_image: Control = $MenuViewportContainer/GameViewport/Control/BackImage

@onready var menu_control: Control = $MenuViewportContainer/GameViewport/Control
@onready var main_menu: Panel = menu_control.get_node("MainMenu")
@onready var pause_menu: Panel = menu_control.get_node("PauseMenu")
@onready var options_menu: Panel = menu_control.get_node("OptionsMenu")
@onready
var quit_confirmation_dialog: PanelContainer = menu_control.get_node("QuitConfirmationDialog")

@onready var game_viewport: SubViewport = $GameViewportContainer/GameViewport
@onready var menu_viewport_container: SubViewportContainer = $MenuViewportContainer


func _ready():
	var cursor_texture := load("res://assets/ui/kenney/cursors/cursor_arrow.png") as Texture2D
	if cursor_texture != null:
		Input.set_custom_mouse_cursor(cursor_texture, Input.CURSOR_ARROW, Vector2(2, 2))
	GlobalEvents.scene_push_requested.connect(_on_scene_push_requested)
	GlobalEvents.scene_pop_requested.connect(_on_scene_pop_requested)
	GlobalEvents.game_state_updated.connect(_on_game_state_updated)
	SoundSys.emit_signal("request_audio_start")


func _on_scene_push_requested(path: String):
	"\n\tCarrega uma cena e a adiciona à pilha, ou a traz para frente se já carregada.\n\t"

	if path.is_empty():
		printerr("SceneManager: Recebido pedido para carregar cena com caminho vazio.")
		return
	var requested_view := GameManager.requested_view
	GameManager.requested_view = ""

	for i in range(_scene_stack.size()):
		var existing_scene = _scene_stack[i]
		if existing_scene.scene_file_path == path:
			print("SceneManager: Cena '%s' já está na pilha. Trazendo para frente." % path)

			if not _scene_stack.is_empty():
				_scene_stack.back().hide()

			_scene_stack.remove_at(i)
			_scene_stack.push_back(existing_scene)

			existing_scene.visible = path != FLOW_SCENE or GameManager.current_game_state == GameManager.GameState.FLOW
			existing_scene.process_mode = Node.PROCESS_MODE_INHERIT
			if not requested_view.is_empty() and existing_scene.has_method("open_view"):
				existing_scene.call("open_view", requested_view)
			GlobalEvents.scene_updated.emit({"path": path, "type": "game_world"})
			return

	if not ResourceLoader.exists(path):
		printerr("SceneManager: Caminho da cena inválido ou não encontrado: ", path)
		return

	if not _scene_stack.is_empty():
		_scene_stack.back().hide()

	var new_scene = load(path).instantiate()
	if not requested_view.is_empty() and new_scene.has_method("set_initial_view"):
		new_scene.call("set_initial_view", requested_view)

	var parent: Node = menu_control if path == FLOW_SCENE else game_viewport
	parent.add_child(new_scene)
	if path == FLOW_SCENE:
		new_scene.visible = GameManager.current_game_state == GameManager.GameState.FLOW
	_scene_stack.append(new_scene)

	GlobalEvents.scene_updated.emit({"path": path, "type": "game_world"})


func _on_game_state_updated(state_data: Dictionary) -> void:
	var new_state: String = str(state_data.get("new_state", ""))
	var is_paused: bool = bool(state_data.get("is_paused", false))
	var menu_is_interactive: bool = new_state in ["MENU", "FLOW", "PAUSED", "SETTINGS", "QUIT_CONFIRMATION"]
	menu_viewport_container.visible = menu_is_interactive
	back_image.visible = menu_is_interactive
	back_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_control.mouse_filter = Control.MOUSE_FILTER_STOP if menu_is_interactive else Control.MOUSE_FILTER_IGNORE
	menu_viewport_container.mouse_filter = (
		Control.MOUSE_FILTER_STOP if menu_is_interactive else Control.MOUSE_FILTER_IGNORE
	)

	main_menu.visible = false
	pause_menu.visible = false
	options_menu.visible = false
	quit_confirmation_dialog.visible = false

	match new_state:
		"MENU":
			main_menu.visible = true
			for scene in _scene_stack:
				if scene != null and is_instance_valid(scene):
					scene.hide()
		"PLAYING":
			pass
		"PAUSED":
			pause_menu.visible = true
		"SETTINGS":
			options_menu.visible = true
		"QUIT_CONFIRMATION":
			quit_confirmation_dialog.visible = true

	for scene in _scene_stack:
		if scene != null and is_instance_valid(scene):
			if scene.scene_file_path == FLOW_SCENE:
				scene.visible = new_state == "FLOW"
			scene.process_mode = (
				Node.PROCESS_MODE_INHERIT if not is_paused else Node.PROCESS_MODE_DISABLED
			)


func _on_scene_pop_requested():
	"\n\tRemove a cena atual da pilha e retorna à cena anterior.\n\t"

	if _scene_stack.size() <= 1:
		printerr("SceneManager: Não há cenas para remover da pilha.")

		get_tree().quit()
		return

	var current_scene = _scene_stack.pop_back()
	current_scene.queue_free()

	if not _scene_stack.is_empty():
		var previous_scene = _scene_stack.back()
		previous_scene.visible = previous_scene.scene_file_path != FLOW_SCENE or GameManager.current_game_state == GameManager.GameState.FLOW
		previous_scene.process_mode = Node.PROCESS_MODE_INHERIT
		GlobalEvents.scene_updated.emit(
			{"path": previous_scene.scene_file_path, "type": "game_world"}
		)
