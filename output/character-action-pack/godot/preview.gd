extends Node2D

const ACTIONS = [&"idle", &"walk", &"run", &"attack", &"jump", &"hurt"]

@onready var hero: AnimatedSprite2D = $Hero
@onready var menu: VBoxContainer = $Menu
var buttons: Array[Button] = []


func _ready() -> void:
	for index in ACTIONS.size():
		var button := Button.new()
		button.text = "%d  %s" % [index + 1, ACTIONS[index].capitalize()]
		button.custom_minimum_size.y = 35
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(play_action.bind(index))
		menu.add_child(button)
		buttons.append(button)
	play_action(0)


func play_action(index: int) -> void:
	hero.stop()
	hero.play(ACTIONS[index])
	for button_index in buttons.size():
		buttons[button_index].set_pressed_no_signal(index == button_index)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var index: int = event.physical_keycode - KEY_1
		if index >= 0 and index < ACTIONS.size():
			play_action(index)
			get_viewport().set_input_as_handled()
