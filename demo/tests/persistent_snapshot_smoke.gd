extends Node

const SERVER_SCRIPT := preload("res://addons/PersistentSnapshot/persistent_server.gd")

var server: Node
var test_slot := "snapshot-test-%d" % Time.get_ticks_usec()
var failed := false


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	server = SERVER_SCRIPT.new()
	add_child(server)
	var save_error: Error = server.save_snapshot(test_slot, {"score": 3}, {"source": "smoke"})
	_expect(save_error == OK, "initial snapshot save")
	var saved: Snapshot = server.load_snapshot(test_slot)
	_expect(saved != null and saved.snapshot.get("score") == 3, "snapshot reload")
	_expect(server.list_slots().has(test_slot), "slot listing")
	_expect(saved.has_valid_checksum(), "valid snapshot checksum")
	saved.metadata["source"] = "tampered"
	_expect(not saved.has_valid_checksum(), "metadata checksum coverage")

	server.save_snapshot(test_slot, {"score": 9})
	var main_path := "user://persistent_snapshot/%s.tres" % test_slot
	var corrupted := ResourceLoader.load(main_path, "", ResourceLoader.CACHE_MODE_IGNORE) as Snapshot
	_expect(corrupted != null, "load main save for corruption check")
	corrupted.snapshot["score"] = 10
	_expect(ResourceSaver.save(corrupted, main_path) == OK, "write checksum-invalid main save")
	var recovered: Snapshot = server.load_snapshot(test_slot)
	_expect(recovered != null and recovered.snapshot.get("score") == 3, "backup recovery")

	var original_version := str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	server.save_snapshot("%s-migration" % test_slot, {"legacy_score": 4})
	ProjectSettings.set_setting("application/config/version", "snapshot-smoke-2")
	server.register_migration(original_version, "snapshot-smoke-2", Callable(self, "_migrate_snapshot"))
	var migrated: Snapshot = server.load_snapshot("%s-migration" % test_slot)
	_expect(migrated != null and migrated.snapshot.get("score") == 4, "snapshot migration")
	_expect(migrated.version == "snapshot-smoke-2", "migration version update")
	ProjectSettings.set_setting("application/config/version", original_version)

	server.delete_snapshot(test_slot)
	server.delete_snapshot("%s-migration" % test_slot)
	get_tree().quit(1 if failed else 0)


func _migrate_snapshot(old_snapshot: Dictionary) -> Dictionary:
	return {"score": old_snapshot.get("legacy_score", 0)}


func _expect(condition: bool, check_name: String) -> void:
	if condition:
		return
	failed = true
	push_error("PersistentSnapshot smoke check failed: %s" % check_name)
