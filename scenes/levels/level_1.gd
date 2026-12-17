extends Node2D

const MUSIC := preload("res://assets/audio/level1.wav")

const STORY_LINES: Array[String] = [
	"Brescia, 1512.\nUm menino corre entre chamas e espadas.",
	"Seu pai morreu quando ele tinha seis anos.",
	"Seu nome é Niccolò Fontana.\nO mundo o chamará de Tartaglia.",
]
const DISTRACTION_LINE := "“Mais alto vai mais longe…\naté certo ponto.”"

const MOTHER_LINE := "Mãe: “Rápido, para dentro da igreja!\nÉ o lugar mais seguro!”"
const MOTHER_PITCH := 1.2
const MOTHER_STOP_DISTANCE := 28.0
const ENTER_FADE_TIME := 0.35

const WALL_LAYER := 1
const BOUNDS_THICKNESS := 64.0
const FIRE_BARRIER_CELLS: Array[Vector2i] = [Vector2i(6, 29), Vector2i(17, 29), Vector2i(24, 28)]

@export var skip_intro: bool = false

@onready var player: Player = $Player
@onready var mother: ScriptedActor = $Mother
@onready var church_entrance: Marker2D = $ChurchEntrance
@onready var tile_map: TileMap = $map_1/TileMap

var _ended := false
var _distraction_explained := false
var _map_rect := Rect2()


func _ready() -> void:
	GameManager.set_gameplay_active(false)
	GameManager.can_pause = false
	mother.hide()
	_map_rect = _compute_map_rect()
	_setup_camera_limits()
	_create_map_bounds()
	_create_fire_barriers()

	player.died.connect(_end_run.bind("Niccolò sucumbiu às chamas!"))
	for node in get_tree().get_nodes_in_group(&"guards"):
		var guard := node as Guard
		guard.player_caught.connect(_end_run.bind("Você foi visto pelos guardas!"))
		guard.distracted.connect(_on_guard_distracted)
	for node in get_tree().get_nodes_in_group(&"dialogue_triggers"):
		var trigger := node as DialogueTrigger
		if trigger.ends_level:
			trigger.completed.connect(_finish_level)

	var show_story := false
	var mode := GameManager.consume_start_mode()
	if mode == GameManager.StartMode.NEW:
		SaveManager.save_game(scene_file_path, player.global_position, player.current_health, false)
		show_story = true
	elif mode == GameManager.StartMode.CONTINUE:
		var data := SaveManager.load_game()
		if not data.is_empty():
			player.restore(data["health"], data["position"])
			show_story = not data["story_seen"]

	if show_story and not skip_intro:
		await _play_story()
		SaveManager.save_game(scene_file_path, player.global_position, player.current_health, true)

	MusicManager.play(MUSIC, 0.5, 1.0)
	GameManager.set_gameplay_active(true)
	GameManager.can_pause = true


func _play_story() -> void:
	if GameManager.transition_running:
		await GameManager.transition_finished
	MusicManager.play(MUSIC, 0.5, 4.0)
	await get_tree().create_timer(2.0).timeout
	await DialogueManager.say_lines(STORY_LINES)


func _on_guard_distracted() -> void:
	if _distraction_explained or _ended:
		return
	_distraction_explained = true
	await get_tree().create_timer(0.6, false).timeout
	if _ended:
		return
	GameManager.set_gameplay_active(false)
	await DialogueManager.say_text(DISTRACTION_LINE)
	if not _ended:
		GameManager.set_gameplay_active(true)


func _finish_level() -> void:
	if _ended:
		return
	_ended = true
	GameManager.can_pause = false
	GameManager.set_gameplay_active(false)
	await _play_mother_arrival()
	if GameManager.DEMO_ENDS_AT_CHURCH:
		GameManager.end_demo()
		return
	await _enter_church()
	GameManager.advance_to(GameManager.DUOMO_SCENE)


func _play_mother_arrival() -> void:
	var entrance := church_entrance.global_position
	mother.global_position = entrance
	mother.modulate.a = 0.0
	mother.face(&"down")
	mother.show()
	player.face_towards(entrance)
	await mother.fade(1.0, ENTER_FADE_TIME)
	var to_entrance := entrance - player.global_position
	if to_entrance.length() > MOTHER_STOP_DISTANCE:
		await mother.walk_to(player.global_position + to_entrance.normalized() * MOTHER_STOP_DISTANCE)
	mother.face_towards(player.global_position)
	player.face_towards(mother.global_position)
	await DialogueManager.say_text(MOTHER_LINE, MOTHER_PITCH)


func _enter_church() -> void:
	var entrance := church_entrance.global_position
	MusicManager.stop_all(2.5)
	mother.walk_to(entrance)
	await get_tree().create_timer(0.2).timeout
	await player.walk_to(entrance, mother.walk_speed)
	var tween := create_tween().set_parallel()
	tween.tween_property(mother, "modulate:a", 0.0, ENTER_FADE_TIME)
	tween.tween_property(player, "modulate:a", 0.0, ENTER_FADE_TIME)
	await tween.finished


func _end_run(message: String) -> void:
	if _ended:
		return
	_ended = true
	GameManager.can_pause = false
	GameManager.set_gameplay_active(false)
	GameOver.trigger_game_over(message)


func _compute_map_rect() -> Rect2:
	var used := tile_map.get_used_rect()
	var tile_size := Vector2(tile_map.tile_set.tile_size)
	var local_rect := Rect2(Vector2(used.position) * tile_size, Vector2(used.size) * tile_size)
	return tile_map.global_transform * local_rect


func _setup_camera_limits() -> void:
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return
	camera.limit_left = int(_map_rect.position.x)
	camera.limit_top = int(_map_rect.position.y)
	camera.limit_right = int(_map_rect.end.x)
	camera.limit_bottom = int(_map_rect.end.y)
	camera.reset_smoothing()


func _create_map_bounds() -> void:
	var body := StaticBody2D.new()
	body.name = &"MapBounds"
	body.collision_layer = WALL_LAYER
	body.collision_mask = 0
	var t := BOUNDS_THICKNESS
	var r := _map_rect
	var sides := [
		Rect2(r.position.x - t, r.position.y - t, r.size.x + t * 2.0, t),
		Rect2(r.position.x - t, r.end.y, r.size.x + t * 2.0, t),
		Rect2(r.position.x - t, r.position.y, t, r.size.y),
		Rect2(r.end.x, r.position.y, t, r.size.y),
	]
	for side: Rect2 in sides:
		var shape := RectangleShape2D.new()
		shape.size = side.size
		var collision := CollisionShape2D.new()
		collision.shape = shape
		collision.position = side.get_center()
		body.add_child(collision)
	add_child(body)


func _create_fire_barriers() -> void:
	var body := StaticBody2D.new()
	body.name = &"FireBarriers"
	body.collision_layer = WALL_LAYER
	body.collision_mask = 0
	var tile_size := Vector2(tile_map.tile_set.tile_size) * tile_map.global_scale
	for cell in FIRE_BARRIER_CELLS:
		var shape := RectangleShape2D.new()
		shape.size = tile_size
		var collision := CollisionShape2D.new()
		collision.shape = shape
		collision.position = to_local(tile_map.to_global(tile_map.map_to_local(cell)))
		body.add_child(collision)
	add_child(body)
