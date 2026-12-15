@tool
extends EditorPlugin

const AUTOLOAD_NAME := "PersistentServer"
const AUTOLOAD_PATH := "res://addons/PersistentSnapshot/persistent_server.gd"


func _enter_tree() -> void:
	var setting_path := "autoload/%s" % AUTOLOAD_NAME
	if ProjectSettings.has_setting(setting_path):
		if ProjectSettings.get_setting(setting_path) != "*%s" % AUTOLOAD_PATH:
			push_warning("PersistentSnapshot: autoload name is already used by another script.")
		return

	add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)


func _exit_tree() -> void:
	var setting_path := "autoload/%s" % AUTOLOAD_NAME
	if (
		ProjectSettings.has_setting(setting_path)
		and ProjectSettings.get_setting(setting_path) == "*%s" % AUTOLOAD_PATH
	):
		remove_autoload_singleton(AUTOLOAD_NAME)
