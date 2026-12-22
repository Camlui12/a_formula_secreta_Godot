extends Node2D

const AMBIENCE := preload("res://assets/audio/burning.wav")
const MOTHER_PITCH := 1.2
const LINE_SAFE := "Mãe: “Fiquem juntos.\nAqui dentro estaremos a salvo.”"
const LINE_DANGER := "Mãe: “Meu Deus…\nCrianças, para trás!”"
const KNOCK_COUNT := 3
const SKIP_HOLD_TIME := 1.5
const SKIP_HINT := "Segure Esc para pular"
const SKIP_MARGIN := 4
const RED := Color(0.75, 0.0, 0.0)

@export var knock_sound: AudioStream
@export var door_break_sound: AudioStream

@onready var world: Node2D = $World
@onready var placeholder_art: Node2D = $World/PlaceholderArt
@onready var background: TextureRect = $World/Background
@onready var door: Node2D = $World/Door
@onready var refugees: Node2D = $World/Actors/Refugees
@onready var mother: ScriptedActor = $World/Actors/Mother
@onready var niccolo: ScriptedActor = $World/Actors/Niccolo
@onready var sister: ScriptedActor = $World/Actors/Sister
@onready var soldier: ScriptedActor = $World/Actors/Soldier
@onready var soldier_target: Marker2D = $World/Markers/SoldierTarget
@onready var soldier_strike: Marker2D = $World/Markers/SoldierStrike
@onready var guard_spot: Marker2D = $World/Markers/NiccoloGuardSpot
@onready var sfx: AudioStreamPlayer = $Sfx

var _finished := false
var _skip_hold := 0.0
var _skip_root: Control
var _skip_bar: ColorRect


func _ready() -> void:
	GameManager.consume_start_mode()
	GameManager.can_pause = false
	GameManager.set_gameplay_active(false)
	placeholder_art.visible = background.texture == null
	soldier.hide()
	_build_skip_hint()
	_play()


func _process(delta: float) -> void:
	if _finished:
		return
	if Input.is_action_pressed(&"pause"):
		_skip_hold += delta
	else:
		_skip_hold = maxf(0.0, _skip_hold - delta * 2.0)
	_skip_root.modulate.a = clampf(_skip_hold * 4.0, 0.0, 1.0)
	_skip_bar.scale.x = clampf(_skip_hold / SKIP_HOLD_TIME, 0.0, 1.0)
	if _skip_hold >= SKIP_HOLD_TIME:
		_finish()


func _play() -> void:
	MusicManager.play(AMBIENCE, 0.12, 2.0)
	await _wait(1.5)
	await _say(LINE_SAFE)
	await _wait(0.8)
	for i in KNOCK_COUNT:
		await _knock(i)
		if i == 0:
			_turn_everyone_to(door.global_position)
		await _wait(0.7 - i * 0.15)
	await _say(LINE_DANGER)
	sister.face_towards(door.global_position)
	await _break_door()
	if _finished:
		return
	soldier.show()
	await soldier.walk_to(soldier_target.global_position, 45.0)
	if _finished:
		return
	await niccolo.walk_to(guard_spot.global_position, 80.0)
	niccolo.face_towards(soldier.global_position)
	await _wait(0.6)
	if _finished:
		return
	await soldier.walk_to(soldier_strike.global_position, 30.0)
	await _wait(0.2)
	await _red_flash_and_cut()
	_finish()


func _knock(index: int) -> void:
	if _finished:
		return
	if knock_sound != null:
		sfx.stream = knock_sound
		sfx.play()
	CutsceneFx.shake(world, 1.0 + index * 0.5, 0.2)
	await CutsceneFx.shake(door, 2.0 + index, 0.25)


func _break_door() -> void:
	if _finished:
		return
	if door_break_sound != null:
		sfx.stream = door_break_sound
		sfx.play()
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(door, "rotation", -1.45, 0.3)
	await tween.finished
	await CutsceneFx.shake(world, 4.0, 0.35)
	await _wait(0.4)


func _red_flash_and_cut() -> void:
	if _finished:
		return
	MusicManager.stop_all(0.05)
	var overlay := CutsceneFx.make_overlay(self, RED)
	await CutsceneFx.fade_overlay(overlay, 0.85, 0.08)
	await _wait(0.12)
	overlay.color = Color.BLACK
	overlay.modulate.a = 1.0
	await _wait(1.5)


func _turn_everyone_to(point: Vector2) -> void:
	for actor in refugees.get_children():
		(actor as ScriptedActor).face_towards(point)
	mother.face_towards(point)
	niccolo.face_towards(point)
	sister.face_towards(point)


func _finish() -> void:
	if _finished:
		return
	_finished = true
	_skip_root.hide()
	DialogueManager.cancel()
	MusicManager.stop_all(0.3)
	GameManager.advance_to(GameManager.HOME_SCENE, "", 0.6)


func _say(text: String) -> void:
	if _finished:
		return
	await DialogueManager.say_text(text, MOTHER_PITCH)


func _wait(seconds: float) -> void:
	if _finished:
		return
	await CutsceneFx.wait(self, seconds)


func _build_skip_hint() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 95
	add_child(canvas)
	var margin := UIKit.make_margin(SKIP_MARGIN, SKIP_MARGIN)
	margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	canvas.add_child(margin)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 1)
	margin.add_child(box)
	var label := UIKit.make_label(SKIP_HINT)
	UIKit.make_compact(label)
	box.add_child(label)
	_skip_bar = ColorRect.new()
	_skip_bar.color = Color.WHITE
	_skip_bar.custom_minimum_size = Vector2(0, 1)
	_skip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_skip_bar)
	_skip_root = margin
	_skip_root.modulate.a = 0.0
	_skip_bar.scale.x = 0.0
