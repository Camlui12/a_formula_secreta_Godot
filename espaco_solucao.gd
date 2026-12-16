extends Area2D

func _on_body_entered(body):
	# Se o jogador entrou na área E ele estiver segurando o item...
	if body.name == "Player" and body.tem_item_da_quest == true:
		
		# Confere no QuestManager se a quest realmente está ativa
		var status = QuestManager.quests["find_artifact"].status
		if status == QuestManager.QuestStatus.ACTIVE:
			
			# Atualiza a quest para "Pronta para entregar"
			QuestManager.set_quest_ready("find_artifact")
			
			# Remove o item do jogador (ele usou o item)
			body.tem_item_da_quest = false 
			
			# Opcional: Destrói essa área para não ativar de novo
			queue_free()
