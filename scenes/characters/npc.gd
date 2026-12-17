extends Area2D

@export var quest_id: String = "find_artifact"

# Exemplo usando clique do mouse no NPC para interagir
func _on_input_event(viewport, event, shape_idx):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		interact()

func interact():
	var current_status = QuestManager.quests[quest_id].status
	
	match current_status:
		QuestManager.QuestStatus.AVAILABLE:
			print("NPC: Por favor, me ajude a encontrar o artefato!")
			QuestManager.start_quest(quest_id)
			
		QuestManager.QuestStatus.ACTIVE:
			print("NPC: Você ainda não encontrou o artefato?")
			
		QuestManager.QuestStatus.READY_TO_TURN_IN:
			print("NPC: Muito obrigado! Aqui está sua recompensa.")
			QuestManager.complete_quest(quest_id)
			
		QuestManager.QuestStatus.COMPLETED:
			print("NPC: Olá novamente, herói!")
