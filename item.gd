extends Area2D

# Quando algo encostar no item...
func _on_body_entered(body):
	# Verifica se quem encostou foi o jogador
	if body.name == "Player": 
		body.tem_item_da_quest = true # Dá o item para o jogador
		queue_free() # Destrói o item da cena (ele sumiu do chão)
