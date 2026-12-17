class_name TargetActionBehavior
extends InteractionBehavior


func can_execute(context: InteractionContext) -> bool:
	var target := context.target_npc
	if target == null or target.is_queued_for_deletion() or not target.has_method(&"interact"):
		return false
	return not target.has_method(&"can_interact") or target.call(&"can_interact", context.interactor)


func execute(context: InteractionContext) -> void:
	context.target_npc.call(&"interact", context.interactor)
