class_name InteractableComponent
extends Area2D

@export var behaviors: Array[InteractionBehavior] = []
@export var prompt_height: float = 8.0

var _prompt: Label


func can_interact(interactor: Node) -> bool:
	return _find_behavior(_make_context(interactor)) != null


func interact(interactor: Node) -> void:
	var context := _make_context(interactor)
	var behavior := _find_behavior(context)
	if behavior != null:
		behavior.execute(context)


func show_prompt(interactor: Node) -> void:
	var behavior := _find_behavior(_make_context(interactor))
	if behavior == null:
		hide_prompt()
		return
	var text := "[E] %s" % behavior.tag_acao
	if _prompt == null:
		_prompt = UIKit.make_label(text)
		_prompt.z_index = 100
		add_child(_prompt)
		_place_prompt()
	elif _prompt.text != text:
		_prompt.text = text
		_place_prompt()
	_prompt.show()


func hide_prompt() -> void:
	if _prompt != null:
		_prompt.hide()


func _place_prompt() -> void:
	var prompt_size := _prompt.get_minimum_size()
	_prompt.size = prompt_size
	_prompt.position = Vector2(-prompt_size.x * 0.5, -prompt_size.y - prompt_height)


func _make_context(interactor: Node) -> InteractionContext:
	var context := InteractionContext.new()
	context.interactor = interactor
	context.target_npc = get_parent()
	return context


func _find_behavior(context: InteractionContext) -> InteractionBehavior:
	for behavior in behaviors:
		if behavior != null and behavior.can_execute(context):
			return behavior
	return null
