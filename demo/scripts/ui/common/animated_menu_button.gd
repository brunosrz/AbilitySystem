extends Button

@export var compact := false
var animation_player: AnimationPlayer

func _ready() -> void:
	clip_text = false
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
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
	var tracks := ["custom_minimum_size", "theme_override_font_sizes/font_size"]
	var values := [[Vector2(204, 40), Vector2(210, 43)], [18, 19]]
	for i in range(tracks.size()):
		var track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(track, NodePath(".:" + tracks[i]))
		animation.track_insert_key(track, 0.0, values[i][0], 1.3)
		animation.track_insert_key(track, 0.36, values[i][1])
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
