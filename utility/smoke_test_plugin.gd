# This file is part of the Ability System project.
# SPDX-License-Identifier: MIT

extends SceneTree

const PLUGIN_CONFIG := "res://addons/ability_system/plugin.cfg"
const REQUIRED_CLASSES := ["ASComponent", "ASAbility", "ASEffect", "ASStateSnapshot", "ASStateCache", "ASStateUtils", "BTPlayer", "LimboHSM"]


func _initialize() -> void:
	var enabled_plugins: PackedStringArray = ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray())
	if not enabled_plugins.has(PLUGIN_CONFIG):
		_fail("The Ability System plugin is not enabled in project.godot.")
		return

	for class_id in REQUIRED_CLASSES:
		if not ClassDB.class_exists(class_id):
			_fail("The packaged extension did not register " + class_id + ".")
			return

	var component: Object = ClassDB.instantiate("ASComponent")
	if component == null:
		_fail("Could not instantiate ASComponent from the packaged plugin.")
		return
	component.free()
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
