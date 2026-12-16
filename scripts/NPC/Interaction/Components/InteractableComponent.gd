class_name InteractableComponent
extends Area2D

@export var behaviors: Array[InteractionBehavior] = []

func interact(interactor: Node) -> void:
	var context := InteractionContext.new()
	context.interactor = interactor
	context.target_npc = get_parent()
	
	for behavior in behaviors:
		if behavior != null and behavior.can_execute(context):
			behavior.execute(context)
			break
