extends Area2D

const QUEST_ID := "find_artifact"


func _on_body_entered(body: Node2D) -> void:
	if can_interact(body):
		interact(body)


func can_interact(interactor: Node) -> bool:
	var player := interactor as Player
	if player == null or not player.tem_item_da_quest:
		return false
	return QuestManager.quests[QUEST_ID].status == QuestManager.QuestStatus.ACTIVE


func interact(interactor: Node) -> void:
	QuestManager.set_quest_ready(QUEST_ID)
	(interactor as Player).tem_item_da_quest = false
	queue_free()
