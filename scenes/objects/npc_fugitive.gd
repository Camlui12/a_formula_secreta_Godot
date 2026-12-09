class_name NpcFugitive
extends CharacterBody2D

const WALK_FRAMES := [0, 1, 2, 1]
const ROWS := {&"down": 0, &"left": 1, &"right": 2, &"up": 3}

@export var max_speed: float = 100.0
@export var min_speed: float = 30.0
@export var world_bounds: Rect2 = Rect2(0, 0, 1952, 1120)
@export var anim_fps: float = 6.0
@export var spawn_search_radius: int = 12

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_shape: CollisionShape2D = $CollisionShape2D

var _anim_time := 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group(&"gameplay")
	velocity = Vector2(randf_range(-max_speed, max_speed), randf_range(-max_speed, max_speed))
	if velocity.length() < min_speed:
		velocity = Vector2.from_angle(randf() * TAU) * min_speed
	_anim_time = randf()
	_leave_blocked_cells()


func _physics_process(delta: float) -> void:
	var collision := move_and_collide(velocity * delta)
	if collision != null:
		var normal := collision.get_normal()
		velocity = velocity.bounce(normal)
		var body := collision.get_collider() as Player
		if body != null:
			body.nudge(-normal)

	var pos := global_position
	if (pos.x < world_bounds.position.x and velocity.x < 0.0) or (pos.x > world_bounds.end.x and velocity.x > 0.0):
		velocity.x = -velocity.x
	if (pos.y < world_bounds.position.y and velocity.y < 0.0) or (pos.y > world_bounds.end.y and velocity.y > 0.0):
		velocity.y = -velocity.y

	_anim_time += delta
	var row: int = ROWS[Facing.from_vector(velocity)]
	sprite.frame = row * 3 + WALK_FRAMES[int(_anim_time * anim_fps) % WALK_FRAMES.size()]


func _leave_blocked_cells() -> void:
	var maps := get_tree().root.find_children("*", "TileMap", true, false)
	if maps.is_empty():
		return
	var map := maps[0] as TileMap
	if not _overlaps_blocked(map, global_position):
		return
	var origin := map.local_to_map(map.to_local(global_position + body_shape.position))
	var best := global_position
	var best_distance := INF
	for dy in range(-spawn_search_radius, spawn_search_radius + 1):
		for dx in range(-spawn_search_radius, spawn_search_radius + 1):
			var cell := origin + Vector2i(dx, dy)
			var candidate := map.to_global(map.map_to_local(cell)) - body_shape.position
			var distance := candidate.distance_squared_to(global_position)
			if distance < best_distance and not _overlaps_blocked(map, candidate):
				best_distance = distance
				best = candidate
	global_position = best


func _overlaps_blocked(map: TileMap, pos: Vector2) -> bool:
	var size := (body_shape.shape as RectangleShape2D).size
	var top_left := map.local_to_map(map.to_local(pos + body_shape.position - size * 0.5))
	var bottom_right := map.local_to_map(map.to_local(pos + body_shape.position + size * 0.5 - Vector2.ONE * 0.01))
	for y in range(top_left.y, bottom_right.y + 1):
		for x in range(top_left.x, bottom_right.x + 1):
			var cell := Vector2i(x, y)
			if map.get_cell_source_id(0, cell) == -1:
				return true
			for layer in range(1, map.get_layers_count()):
				if map.get_cell_source_id(layer, cell) != -1:
					return true
	return false


func set_active(active: bool) -> void:
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
