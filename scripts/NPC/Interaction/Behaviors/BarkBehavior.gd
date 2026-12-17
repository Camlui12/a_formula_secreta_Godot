class_name BarkBehavior
extends InteractionBehavior

@export_multiline var lines: Array[String] = []
@export var randomize: bool = true

func execute(context: InteractionContext) -> void:
	if lines.is_empty():
		var npc_name: String = String(context.target_npc.name) if context.target_npc != null else "null"
		push_warning("BarkBehavior em '%s' não possui falas configuradas em 'lines'." % npc_name)
		return
	var chosen_line: String = lines.pick_random() if randomize else lines[0]
	EventBus.npc_bark_requested.emit(context.target_npc, chosen_line)
