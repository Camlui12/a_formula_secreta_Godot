class_name InteractionBehavior
extends Resource

@export var tag_acao: String = "Interagir"
@export var acao_entrada: String = "interact"

func can_execute(context: InteractionContext) -> bool:
	return true

func execute(context: InteractionContext) -> void:
	push_warning("InteractionBehavior.execute() não foi sobrescrito.")
