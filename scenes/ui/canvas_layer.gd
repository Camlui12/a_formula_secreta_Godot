extends CanvasLayer

# Referências para os nós da interface
@onready var quest_panel = $Panel
@onready var quest_label = $Panel/Label
@onready var toggle_button = $BotaoQuest

func _ready():
	# Esconde a janela de quests quando o jogo começa
	quest_panel.visible = false
	
	# Conecta o clique do botão via código
	toggle_button.pressed.connect(_on_botao_pressionado)
	
	# Conecta os sinais do Singleton (Autoload)
	QuestManager.quest_started.connect(atualizar_log.unbind(2))
	QuestManager.quest_updated.connect(atualizar_log.unbind(2))
	QuestManager.quest_completed.connect(atualizar_log.unbind(1))
	
	atualizar_log()

func _on_botao_pressionado():
	# Inverte a visibilidade: se está true, vira false; se false, vira true.
	quest_panel.visible = not quest_panel.visible

func atualizar_log():
	var texto_log = "=== QUEST LOG ===\n\n"
	var tem_quest_ativa = false
	
	for id in QuestManager.quests:
		var q = QuestManager.quests[id]
		
		if q.status != QuestManager.QuestStatus.AVAILABLE:
			tem_quest_ativa = true
			var status_texto = ""
			
			match q.status:
				QuestManager.QuestStatus.ACTIVE:
					status_texto = "[Em Andamento]"
				QuestManager.QuestStatus.READY_TO_TURN_IN:
					status_texto = "[Objetivo Concluído]"
				QuestManager.QuestStatus.COMPLETED:
					status_texto = "[Concluída]"
					
			texto_log += "- " + q.title + " " + status_texto + "\n"
			
	if not tem_quest_ativa:
		texto_log += "Nenhuma quest iniciada."
		
	quest_label.text = texto_log
