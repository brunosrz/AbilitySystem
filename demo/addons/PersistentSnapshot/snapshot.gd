class_name Snapshot
extends Resource

@export var snapshot: Dictionary = {}
@export var metadata: Dictionary = {}
@export var tag_slots: Dictionary = {}
@export var thumbnail: Resource
@export var version: String = ""
@export var checksum: String = ""


func update_checksum() -> void:
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK:
		checksum = ""
		return
	context.update(
		var_to_bytes(
			{
				"snapshot": snapshot,
				"metadata": metadata,
				"tag_slots": tag_slots,
				"version": version,
			}
		)
	)
	checksum = context.finish().hex_encode()


func has_valid_checksum() -> bool:
	if checksum.is_empty():
		return false
	var stored_checksum := checksum
	update_checksum()
	var is_valid := checksum == stored_checksum
	checksum = stored_checksum
	return is_valid
