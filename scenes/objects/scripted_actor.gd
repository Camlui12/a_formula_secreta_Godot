class_name ScriptedActor
extends Node2D

const WALK_FRAMES: Array[int] = [0, 1, 2, 1]
const IDLE_FRAME := 1
const COLUMNS := 3
const ROWS := {&"down": 0, &"left": 1, &"right": 2, &"up": 3}

@export var texture: Texture2D:
	set(value):
		texture = value
		_apply_look()
@export var tint: Color = Color.WHITE:
	set(value):
		tint = value
		_apply_look()
@export var facing: StringName = &"down":
	set(value):
		facing = value
		_update_frame()
@export var walk_speed: float = 60.0
@export var anim_fps: float = 6.0

@onready var sprite: Sprite2D = get_node_or_null(^"Sprite2D")
@onready var animated_sprite: AnimatedSprite2D = get_node_or_null(^"AnimatedSprite2D")

var is_walking := false
var _anim_time := 0.0
var _walk_tween: Tween


func _ready() -> void:
	_apply_look()
	_update_frame()


func _process(delta: float) -> void:
	if not is_walking:
		return
	_anim_time += delta
	_update_frame()


func face(direction: StringName) -> void:
	facing = direction


func face_towards(point: Vector2) -> void:
	facing = Facing.from_vector(point - global_position, facing)


func walk_to(target: Vector2, speed: float = -1.0) -> void:
	var offset := target - global_position
	if offset.is_zero_approx():
		return
	if _walk_tween != null and _walk_tween.is_valid():
		_walk_tween.kill()
	facing = Facing.from_vector(offset, facing)
	is_walking = true
	_anim_time = 0.0
	var duration := offset.length() / maxf(speed if speed > 0.0 else walk_speed, 1.0)
	_walk_tween = create_tween()
	_walk_tween.tween_property(self, "global_position", target, duration)
	await _walk_tween.finished
	is_walking = false
	_update_frame()


func walk_path(points: Array[Vector2], speed: float = -1.0) -> void:
	for point in points:
		await walk_to(point, speed)


func fade(to_alpha: float, duration: float = 0.4) -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", to_alpha, duration)
	await tween.finished


func _apply_look() -> void:
	if not is_node_ready():
		return
	if animated_sprite != null:
		animated_sprite.self_modulate = tint
	if sprite != null:
		sprite.texture = texture
		sprite.self_modulate = tint


func _update_frame() -> void:
	if not is_node_ready():
		return
	if animated_sprite != null:
		Facing.play(animated_sprite, &"walk" if is_walking else &"idle", facing)
		return
	if sprite == null:
		return
	var row: int = ROWS.get(facing, 0)
	var column := IDLE_FRAME
	if is_walking:
		column = WALK_FRAMES[int(_anim_time * anim_fps) % WALK_FRAMES.size()]
	sprite.frame = row * COLUMNS + column
