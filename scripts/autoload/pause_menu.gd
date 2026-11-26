extends CanvasLayer

const MENU_BOX := preload("res://assets/sprites/menu_box.png")
const SAVE_MESSAGE := "Salvo!"
const SAVE_MESSAGE_GAP := 4.0
const SAVE_MESSAGE_COLOR := Color(0.0, 1.0, 0.53)

var _root: Control
var _first_button: Button
var _message: Label
var _message_timer: SceneTreeTimer
var _options_open := false


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.hide()


func _unhandled_input(event: InputEvent) -> void:
	if _options_open or not event.is_action_pressed(&"pause"):
		return
	if _root.visible:
		close()
	elif GameManager.can_pause and GameManager.gameplay_active:
		open()
	else:
		return
	get_viewport().set_input_as_handled()


func open() -> void:
	_message.text = ""
	_root.show()
	get_tree().paused = true
	_first_button.grab_focus()


func close() -> void:
	_root.hide()
	get_tree().paused = false


func _on_save() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	SaveManager.save_game(get_tree().current_scene.scene_file_path, player.global_position, player.current_health)
	_message.text = SAVE_MESSAGE
	_message_timer = get_tree().create_timer(1.5, true)
	var timer := _message_timer
	await timer.timeout
	if timer == _message_timer:
		_message.text = ""


func _on_options() -> void:
	_options_open = true
	await OptionsMenu.open(self)
	_options_open = false
	_first_button.grab_focus()


func _on_quit() -> void:
	close()
	MusicManager.stop_all(0.5)
	GameManager.go_to_menu()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var box := TextureRect.new()
	box.texture = MENU_BOX
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	center.add_child(box)

	var margin := UIKit.make_margin(10, 8)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(margin)

	var list := VBoxContainer.new()
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override(&"separation", 8)
	margin.add_child(list)

	var title := UIKit.make_label("PAUSADO")
	UIKit.make_compact(title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(title)

	_first_button = _add_button(list, "Continuar", close)

	var save_row := HBoxContainer.new()
	save_row.alignment = BoxContainer.ALIGNMENT_CENTER
	save_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(save_row)
	var save_button := _add_button(save_row, "Salvar", _on_save)

	_message = UIKit.make_label("", UIKit.DEFAULT_SIZE, SAVE_MESSAGE_COLOR)
	UIKit.make_compact(_message)
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.anchor_left = 1.0
	_message.anchor_right = 1.0
	_message.anchor_top = 0.0
	_message.anchor_bottom = 1.0
	_message.offset_left = SAVE_MESSAGE_GAP
	_message.offset_right = SAVE_MESSAGE_GAP
	_message.offset_top = 0.0
	_message.offset_bottom = 0.0
	_message.grow_horizontal = Control.GROW_DIRECTION_END
	save_button.add_child(_message)

	_add_button(list, "Opções", _on_options)
	_add_button(list, "Sair", _on_quit)


func _add_button(parent: Control, text: String, callback: Callable) -> Button:
	var button := UIKit.make_text_button(text)
	UIKit.make_compact(button)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
