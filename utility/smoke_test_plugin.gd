# This file is part of the Ability System project.
# SPDX-License-Identifier: MIT

extends SceneTree

const PLUGIN_CONFIG := "res://addons/ability_system/plugin.cfg"
const EXTENSION_CONFIG := "res://addons/ability_system/ability_system.gdextension"
const REQUIRED_CLASSES := ["ASComponent", "ASAbility", "ASContainerField", "ASContainer", "ASEffect", "ASStateSnapshot", "ASStateCache", "ASStateUtils", "BTPlayer", "LimboHSM"]


func _initialize() -> void:
	if not FileAccess.file_exists(PLUGIN_CONFIG):
		_fail("The packaged plugin.cfg file is missing.")
		return
	if not GDExtensionManager.is_extension_loaded(EXTENSION_CONFIG):
		var load_status := GDExtensionManager.load_extension(EXTENSION_CONFIG)
		if load_status != GDExtensionManager.LOAD_STATUS_OK:
			_fail("Could not load the packaged Ability System GDExtension (status %d)." % load_status)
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
