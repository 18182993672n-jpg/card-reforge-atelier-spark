exec(open("work/polish.py",encoding="utf8").read().split('patch("studio.gd"')[0])
patch("main.gd",('if DisplayServer.get_name()=="headless":return','if demo or DisplayServer.get_name()=="headless":return'),('else:get_tree().quit()','else:leave_game()'),('func _notification(what):\n	if what==NOTIFICATION_WM_CLOSE_REQUEST:get_tree().quit()', '''func leave_game():
	if not is_inside_tree():return
	set_process(false)
	set_process_input(false)
	music.stop()
	for player in sounds:player.stop()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:leave_game()'''))
