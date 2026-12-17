extends Node


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var options := preload("res://scenes/ui/options_menu.tscn").instantiate()
	add_child(options)
	await get_tree().process_frame
	assert(options._account_button != null)
	options._show_account()
	assert(options._account_panel.visible)
	var account := options.get_node("PanelContainer/Margin/Box/ContentHBox/ScrollContent/ContentMargin/CategoryContent/AccountSettings")
	assert(account.get_node("Credentials").visible)
	account._toggle()
	assert(account.get_node("Credentials/Registration").visible)
	account._toggle()
	assert(not account.get_node("Credentials/Registration").visible)
	options._on_video_button_pressed()
	assert(not options._account_panel.visible)
	print("ACCOUNT SETTINGS CHECK PASSED")
	get_tree().quit()
