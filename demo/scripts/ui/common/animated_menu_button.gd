extends Button

@export var compact := false
var animation_player: AnimationPlayer

func _ready() -> void:
	animation_player = get_node_or_null("AnimationPlayer")
	if compact:
		_build_compact_animation()
		toggled.connect(_on_toggled)
		mouse_entered.connect(grab_focus)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)


func _build_compact_animation() -> void:
	animation_player = AnimationPlayer.new()
	animation_player.name = "AnimationPlayer"
	add_child(animation_player)
	var library := AnimationLibrary.new()
	var animation := Animation.new()
	animation.length = 0.36
	# Keep glyph rasterization stable while the container changes size.
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, NodePath(".:custom_minimum_size"))
	animation.track_insert_key(track, 0.0, Vector2(204, 40), 1.3)
	animation.track_insert_key(track, 0.36, Vector2(210, 43))
	library.add_animation("focus", animation)
	animation_player.add_animation_library("", library)
	custom_minimum_size = Vector2(204, 40)
	add_theme_font_size_override("font_size", 18)


func _on_focus_entered() -> void:
	animation_player.play("focus", -1.0, 1.0)


func _on_focus_exited() -> void:
	animation_player.play("focus", -1.0, -1.0, true)


func _on_toggled(_on: bool) -> void:
	# Persistent selection uses the pressed style; only navigation focus grows.
	pass
