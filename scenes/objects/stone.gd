class_name Stone
extends Node2D

signal landed(position: Vector2)

enum Phase { ON_GROUND, FLYING, LANDED }

@export var linger_time: float = 1.5

var phase: Phase = Phase.ON_GROUND


func can_interact(interactor: Node) -> bool:
	var player := interactor as Player
	return phase == Phase.ON_GROUND and player != null and player.stones_carried < player.max_stones


func interact(interactor: Node) -> void:
	if (interactor as Player).collect_stone():
		queue_free()


func throw_to(target: Vector2, speed: float) -> void:
	phase = Phase.FLYING
	var duration := maxf(global_position.distance_to(target) / speed, 0.01)
	var tween := create_tween()
	tween.tween_property(self, "global_position", target, duration)
	tween.tween_callback(_land)


func _land() -> void:
	if phase == Phase.LANDED:
		return
	phase = Phase.LANDED
	landed.emit(global_position)
	get_tree().call_group(&"guards", &"hear_noise", global_position)
	var tween := create_tween()
	tween.tween_interval(maxf(linger_time - 0.3, 0.0))
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)
