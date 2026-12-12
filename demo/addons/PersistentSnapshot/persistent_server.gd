extends Node

signal snapshot_saved(slot_name: String, result: Error)
signal snapshot_loaded(slot_name: String, snapshot: Snapshot)
signal snapshot_deleted(slot_name: String, result: Error)

const SAVE_DIRECTORY := "user://persistent_snapshot"
const FILE_EXTENSION := ".tres"
const BACKUP_SUFFIX := ".backup.tres"
const MAX_SLOT_LENGTH := 48
const MAX_MIGRATIONS := 32

var _migrations: Dictionary = {}


func save_snapshot(
	p_slot_name: String,
	p_snapshot: Dictionary,
	p_metadata: Dictionary = {},
	p_tag_slots: Dictionary = {},
	p_thumbnail: Resource = null
) -> Error:
	var slot_name := _sanitize_slot_name(p_slot_name)
	if (
		slot_name.is_empty()
		or not _is_supported_dictionary(p_snapshot)
		or not _is_supported_dictionary(p_metadata)
		or not _is_supported_dictionary(p_tag_slots)
	):
		snapshot_saved.emit(p_slot_name, ERR_INVALID_PARAMETER)
		return ERR_INVALID_PARAMETER

	var saved_snapshot := Snapshot.new()
	saved_snapshot.snapshot = p_snapshot.duplicate(true)
	saved_snapshot.metadata = p_metadata.duplicate(true)
	saved_snapshot.tag_slots = p_tag_slots.duplicate(true)
	saved_snapshot.thumbnail = p_thumbnail
	saved_snapshot.version = _get_application_version()
	saved_snapshot.update_checksum()

	var directory_path := ProjectSettings.globalize_path(SAVE_DIRECTORY)
	var make_dir_error := DirAccess.make_dir_recursive_absolute(directory_path)
	if make_dir_error != OK:
		snapshot_saved.emit(slot_name, make_dir_error)
		return make_dir_error

	var final_path := _slot_path(slot_name)
	var temp_path := _temporary_path(slot_name)
	var backup_path := _backup_path(slot_name)
	var save_error := ResourceSaver.save(saved_snapshot, temp_path)
	if save_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		snapshot_saved.emit(slot_name, save_error)
		return save_error

	var final_absolute := ProjectSettings.globalize_path(final_path)
	var backup_absolute := ProjectSettings.globalize_path(backup_path)
	var temp_absolute := ProjectSettings.globalize_path(temp_path)
	var had_previous_save := FileAccess.file_exists(final_path)
	if had_previous_save:
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(backup_absolute)
		var backup_error := DirAccess.rename_absolute(final_absolute, backup_absolute)
		if backup_error != OK:
			DirAccess.remove_absolute(temp_absolute)
			snapshot_saved.emit(slot_name, backup_error)
			return backup_error

	var replace_error := DirAccess.rename_absolute(temp_absolute, final_absolute)
	if replace_error != OK:
		if had_previous_save:
			DirAccess.rename_absolute(backup_absolute, final_absolute)
		DirAccess.remove_absolute(temp_absolute)
		snapshot_saved.emit(slot_name, replace_error)
		return replace_error

	snapshot_saved.emit(slot_name, OK)
	return OK


func load_snapshot(p_slot_name: String) -> Snapshot:
	var slot_name := _sanitize_slot_name(p_slot_name)
	if slot_name.is_empty():
		snapshot_loaded.emit(p_slot_name, null)
		return null

	var loaded_snapshot := _read_snapshot(_slot_path(slot_name))
	if loaded_snapshot == null:
		loaded_snapshot = _read_snapshot(_backup_path(slot_name))
	if loaded_snapshot == null or not _apply_migrations(loaded_snapshot):
		snapshot_loaded.emit(slot_name, null)
		return null

	snapshot_loaded.emit(slot_name, loaded_snapshot)
	return loaded_snapshot


func delete_snapshot(p_slot_name: String) -> Error:
	var slot_name := _sanitize_slot_name(p_slot_name)
	if slot_name.is_empty():
		snapshot_deleted.emit(p_slot_name, ERR_INVALID_PARAMETER)
		return ERR_INVALID_PARAMETER

	var path := _slot_path(slot_name)
	if not FileAccess.file_exists(path):
		snapshot_deleted.emit(slot_name, ERR_FILE_NOT_FOUND)
		return ERR_FILE_NOT_FOUND

	var remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if remove_error == OK:
		var backup_path := _backup_path(slot_name)
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
	snapshot_deleted.emit(slot_name, remove_error)
	return remove_error


func list_slots() -> PackedStringArray:
	var slots := PackedStringArray()
	var directory := DirAccess.open(SAVE_DIRECTORY)
	if directory == null:
		return slots
	for file_name in directory.get_files():
		if file_name.ends_with(FILE_EXTENSION) and not file_name.ends_with(BACKUP_SUFFIX):
			slots.append(file_name.trim_suffix(FILE_EXTENSION))
	slots.sort()
	return slots


func has_snapshot(p_slot_name: String) -> bool:
	var slot_name := _sanitize_slot_name(p_slot_name)
	return not slot_name.is_empty() and FileAccess.file_exists(_slot_path(slot_name))


func register_migration(
	p_from_version: String, p_to_version: String, p_migration: Callable
) -> void:
	if p_from_version.is_empty() or p_to_version.is_empty() or not p_migration.is_valid():
		push_error("PersistentSnapshot: migration needs versions and a valid callable.")
		return
	_migrations[p_from_version] = {"to": p_to_version, "callable": p_migration}


func _read_snapshot(p_path: String) -> Snapshot:
	if not FileAccess.file_exists(p_path):
		return null
	var loaded: Resource = ResourceLoader.load(p_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if not loaded is Snapshot:
		return null
	if (
		not _is_supported_dictionary(loaded.snapshot)
		or not _is_supported_dictionary(loaded.metadata)
		or not _is_supported_dictionary(loaded.tag_slots)
		or not loaded.has_valid_checksum()
	):
		return null
	return loaded


func _apply_migrations(p_snapshot: Snapshot) -> bool:
	var target_version := _get_application_version()
	var visited := {}
	var migration_count := 0
	while not target_version.is_empty() and p_snapshot.version != target_version:
		if visited.has(p_snapshot.version) or not _migrations.has(p_snapshot.version):
			push_error("PersistentSnapshot: no migration path from version '%s'." % p_snapshot.version)
			return false
		visited[p_snapshot.version] = true
		var migration: Dictionary = _migrations[p_snapshot.version]
		var migrate: Callable = migration["callable"]
		var migrated: Variant = migrate.call(p_snapshot.snapshot.duplicate(true))
		if not migrated is Dictionary or not _is_supported_dictionary(migrated):
			push_error("PersistentSnapshot: migration returned invalid snapshot data.")
			return false
		p_snapshot.snapshot = migrated
		p_snapshot.version = str(migration["to"])
		migration_count += 1
		if migration_count > MAX_MIGRATIONS:
			push_error("PersistentSnapshot: migration exceeded the maximum chain length.")
			return false
	p_snapshot.update_checksum()
	return true


func _is_supported_dictionary(p_dictionary: Dictionary, p_depth: int = 0) -> bool:
	if p_depth > 64:
		return false
	for key in p_dictionary:
		if typeof(key) != TYPE_STRING or not _is_supported_value(p_dictionary[key], p_depth + 1):
			return false
	return true


func _is_supported_value(p_value: Variant, p_depth: int) -> bool:
	if p_depth > 64:
		return false
	match typeof(p_value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return true
		TYPE_ARRAY:
			for item in p_value:
				if not _is_supported_value(item, p_depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			return _is_supported_dictionary(p_value, p_depth + 1)
		_:
			return false


func _sanitize_slot_name(p_slot_name: String) -> String:
	var slot_name := p_slot_name.strip_edges().to_lower()
	if slot_name.is_empty() or slot_name.length() > MAX_SLOT_LENGTH:
		return ""
	for character in slot_name:
		var codepoint := character.unicode_at(0)
		if not (
			(codepoint >= 48 and codepoint <= 57)
			or (codepoint >= 97 and codepoint <= 122)
			or character == "_"
			or character == "-"
		):
			return ""
	return slot_name


func _get_application_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.1.0"))


func _slot_path(p_slot_name: String) -> String:
	return "%s/%s%s" % [SAVE_DIRECTORY, p_slot_name, FILE_EXTENSION]


func _temporary_path(p_slot_name: String) -> String:
	return "%s/%s.tmp%s" % [SAVE_DIRECTORY, p_slot_name, FILE_EXTENSION]


func _backup_path(p_slot_name: String) -> String:
	return "%s/%s%s" % [SAVE_DIRECTORY, p_slot_name, BACKUP_SUFFIX]
