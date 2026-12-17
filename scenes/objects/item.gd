extends Area2D


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		interact(body)


func interact(interactor: Node) -> void:
	(interactor as Player).tem_item_da_quest = true
	queue_free()
