extends Node

# Sinais para atualizar a UI e notificar outros sistemas
signal quest_started(id, title)
signal quest_updated(id, status)
signal quest_completed(id)

# Estados possíveis para uma quest
enum QuestStatus { AVAILABLE, ACTIVE, READY_TO_TURN_IN, COMPLETED }

# Banco de dados simples de quests
var quests = {
	"find_artifact": {
		"title": "Encontrar o Artefato Antigo",
		"status": QuestStatus.AVAILABLE
	}
}

func start_quest(id: String):
	if quests.has(id) and quests[id].status == QuestStatus.AVAILABLE:
		quests[id].status = QuestStatus.ACTIVE
		quest_started.emit(id, quests[id].title)
		quest_updated.emit(id, QuestStatus.ACTIVE)

func set_quest_ready(id: String):
	if quests.has(id) and quests[id].status == QuestStatus.ACTIVE:
		quests[id].status = QuestStatus.READY_TO_TURN_IN
		quest_updated.emit(id, QuestStatus.READY_TO_TURN_IN)

func complete_quest(id: String):
	if quests.has(id) and quests[id].status == QuestStatus.READY_TO_TURN_IN:
		quests[id].status = QuestStatus.COMPLETED
		quest_completed.emit(id)
		quest_updated.emit(id, QuestStatus.COMPLETED)
