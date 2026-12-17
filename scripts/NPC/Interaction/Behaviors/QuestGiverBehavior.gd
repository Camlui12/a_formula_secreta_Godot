class_name QuestGiverBehavior
extends InteractionBehavior

@export var quest_id: String = "find_artifact"

@export_group("Dialogues")
@export_multiline var offer_line: String = "Por favor, me ajude a encontrar o artefato!"
@export_multiline var active_line: String = "Você ainda não encontrou o artefato?"
@export_multiline var turn_in_line: String = "Muito obrigado! Aqui está sua recompensa."
@export_multiline var completed_line: String = ""

func can_execute(_context: InteractionContext) -> bool:
	if quest_id.is_empty() or not QuestManager.quests.has(quest_id):
		return false

	var status: int = QuestManager.quests[quest_id].status
	match status:
		QuestManager.QuestStatus.AVAILABLE, QuestManager.QuestStatus.READY_TO_TURN_IN:
			return true
		QuestManager.QuestStatus.ACTIVE:
			return not active_line.is_empty()
		QuestManager.QuestStatus.COMPLETED:
			return not completed_line.is_empty()
		_:
			return false

func execute(context: InteractionContext) -> void:
	if quest_id.is_empty() or not QuestManager.quests.has(quest_id):
		push_warning("QuestGiverBehavior: quest_id '%s' não encontrado no QuestManager." % quest_id)
		return

	var status: int = QuestManager.quests[quest_id].status
	match status:
		QuestManager.QuestStatus.AVAILABLE:
			_emit_line(context, offer_line)
			QuestManager.start_quest(quest_id)
		QuestManager.QuestStatus.ACTIVE:
			_emit_line(context, active_line)
		QuestManager.QuestStatus.READY_TO_TURN_IN:
			_emit_line(context, turn_in_line)
			QuestManager.complete_quest(quest_id)
		QuestManager.QuestStatus.COMPLETED:
			_emit_line(context, completed_line)

func _emit_line(context: InteractionContext, line: String) -> void:
	if not line.is_empty():
		EventBus.npc_bark_requested.emit(context.target_npc, line)
