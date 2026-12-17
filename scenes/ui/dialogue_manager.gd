extends CanvasLayer

signal dialogue_started
signal dialogue_finished

const VOICE_DIR := "res://assets/audio/voices/voice1/"
const VOICE_PREFIX := "voice_"
const VOWELS := "aeiou"
const ACCENTS := {
	"á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a",
	"é": "e", "è": "e", "ê": "e", "ë": "e",
	"í": "i", "ì": "i", "î": "i", "ï": "i",
	"ó": "o", "ò": "o", "ô": "o", "õ": "o", "ö": "o",
	"ú": "u", "ù": "u", "û": "u", "ü": "u",
	"ç": "s", "ñ": "n", "y": "i",
}
const CONSONANT_LINES := {
	"b": "b", "c": "k", "d": "d", "f": "f", "g": "g", "h": "h", "j": "j", "k": "k",
	"l": "r", "m": "m", "n": "n", "p": "p", "q": "k", "r": "r", "s": "s", "t": "t",
	"v": "b", "w": "w", "x": "sh", "z": "z",
}
const SPECIAL_SYLLABLES := {
	"si": "shi", "ti": "chi", "tu": "tsu", "di": "ji", "hu": "fu", "zi": "ji",
	"fa": "ha", "fi": "hi", "fe": "he", "fo": "ho",
}
const ARROW := preload("res://assets/sprites/selector.png")

const MAX_CHARS_PER_PAGE: int = 75
const PUNCTUATION := ".!?,"

@export var seconds_per_char: float = 0.045
@export var newline_pause: float = 0.4
@export var punctuation_pause: float = 0.15
@export var voice_volume_db: float = -8.0
@export var voice_pitch: float = 1.0
@export var voice_pitch_variation: float = 0.03
@export var syllable_max_length: float = 0.11
@export var arrow_delay: float = 1.5
@export var arrow_bounce: float = 4.0

@onready var ui_dialog: TextureRect = $uiDialog
@onready var txt_dialog: RichTextLabel = $uiDialog/MarginContainer/txtDialog

var dialogue_lines: Array[String] = []
var current_line: int = 0
var is_typing: bool = false
var is_dialogue_active: bool = false

var _plain := ""
var _revealed := 0
var _timer := 0.0
var _accepting := false
var _voices: Array[AudioStreamPlayer] = []
var _voice_tweens: Array[Tween] = [null, null]
var _voice_index := 0
var _voice_streams: Dictionary = {}
var _syllables: Dictionary = {}
var _line_pitch := 1.0
var _arrow: TextureRect
var _fade_tween: Tween
var _arrow_tween: Tween


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui_dialog.hide()
	set_process(false)
	_load_voices()
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = voice_volume_db
		player.bus = &"Voice"
		add_child(player)
		_voices.append(player)
	_build_arrow()


func show_custom_dialogue(lines: Array[String], pitch: float = -1.0) -> void:
	if is_dialogue_active:
		return
	var pages: Array[String] = []
	for line in lines:
		pages.append_array(paginate_text(line))
	_start_dialogue(pages, pitch)


func show_auto_dialogue(full_text: String, pitch: float = -1.0) -> void:
	if is_dialogue_active:
		return
	_start_dialogue(paginate_text(full_text), pitch)


func say_lines(lines: Array[String], pitch: float = -1.0) -> void:
	while is_dialogue_active:
		await dialogue_finished
	show_custom_dialogue(lines, pitch)
	await dialogue_finished


func say_text(text: String, pitch: float = -1.0) -> void:
	var lines: Array[String] = [text]
	await say_lines(lines, pitch)


func cancel() -> void:
	if not is_dialogue_active:
		return
	_accepting = false
	is_typing = false
	set_process(false)
	_hide_arrow()
	_kill(_fade_tween)
	for slot in _voices.size():
		_fade_voice(slot, 0.05)
	ui_dialog.hide()
	is_dialogue_active = false
	dialogue_finished.emit()


func paginate_text(text: String) -> Array[String]:
	var tokens: Array[String] = []
	var lines := text.split("\n")
	for i in lines.size():
		for word in lines[i].split(" ", false):
			tokens.append(word)
		if i < lines.size() - 1:
			tokens.append("\n")

	var pages: Array[String] = []
	var page := ""
	for token in tokens:
		if token == "\n":
			if page != "":
				page += "\n"
			continue
		while token.length() > MAX_CHARS_PER_PAGE:
			if page.strip_edges() != "":
				pages.append(page.strip_edges())
				page = ""
			pages.append(token.substr(0, MAX_CHARS_PER_PAGE))
			token = token.substr(MAX_CHARS_PER_PAGE)
		var sep := "" if page == "" or page.ends_with("\n") else " "
		if page != "" and page.length() + sep.length() + token.length() > MAX_CHARS_PER_PAGE:
			pages.append(page.strip_edges())
			page = token
		else:
			page += sep + token
	if page.strip_edges() != "":
		pages.append(page.strip_edges())
	return pages


func _start_dialogue(pages: Array[String], pitch: float = -1.0) -> void:
	if pages.is_empty():
		dialogue_finished.emit.call_deferred()
		return
	_line_pitch = pitch if pitch > 0.0 else voice_pitch
	dialogue_lines = pages
	current_line = 0
	is_dialogue_active = true
	_accepting = false
	txt_dialog.text = ""
	ui_dialog.modulate.a = 0.0
	ui_dialog.show()
	dialogue_started.emit()
	_kill(_fade_tween)
	_fade_tween = create_tween()
	_fade_tween.tween_property(ui_dialog, "modulate:a", 1.0, 0.3)
	_fade_tween.tween_callback(_show_page)


func _show_page() -> void:
	if current_line >= dialogue_lines.size():
		_close()
		return
	_hide_arrow()
	txt_dialog.text = dialogue_lines[current_line]
	_plain = txt_dialog.get_parsed_text()
	_syllables = text_to_syllables(_plain)
	txt_dialog.visible_characters = 0
	_revealed = 0
	_timer = 0.0
	is_typing = true
	_accepting = true
	set_process(true)


func _process(delta: float) -> void:
	_timer -= delta
	while is_typing and _timer <= 0.0:
		if _revealed >= _plain.length():
			_finish_typing()
			return
		var ch := _plain[_revealed]
		_revealed += 1
		txt_dialog.visible_characters = _revealed
		_play_voice(_revealed - 1)
		if ch == "\n":
			_timer += newline_pause
		elif PUNCTUATION.contains(ch):
			_timer += punctuation_pause
		else:
			_timer += seconds_per_char


func _finish_typing() -> void:
	is_typing = false
	set_process(false)
	txt_dialog.visible_characters = -1
	_show_arrow()


func _close() -> void:
	_accepting = false
	_hide_arrow()
	_kill(_fade_tween)
	_fade_tween = create_tween()
	_fade_tween.tween_property(ui_dialog, "modulate:a", 0.0, 0.3)
	_fade_tween.tween_callback(_on_closed)


func _on_closed() -> void:
	ui_dialog.hide()
	is_dialogue_active = false
	dialogue_finished.emit()


func _input(event: InputEvent) -> void:
	if not _accepting:
		return
	var confirm: bool = event.is_action_pressed(&"ui_accept") or (
		event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	)
	if not confirm:
		return
	get_viewport().set_input_as_handled()
	if is_typing:
		_finish_typing()
	else:
		current_line += 1
		_show_page()


func text_to_syllables(text: String) -> Dictionary:
	var letters: Array[String] = []
	var indices: Array[int] = []
	var result := {}
	for i in text.length() + 1:
		var ch := ""
		if i < text.length():
			ch = text[i].to_lower()
			ch = ACCENTS.get(ch, ch)
		var is_letter := ch.length() == 1 and (VOWELS.contains(ch) or CONSONANT_LINES.has(ch))
		if is_letter:
			if letters.is_empty() or letters[-1] != ch:
				letters.append(ch)
				indices.append(i)
		elif not letters.is_empty():
			_word_to_syllables(letters, indices, result)
			letters.clear()
			indices.clear()
	return result


func _word_to_syllables(letters: Array[String], indices: Array[int], result: Dictionary) -> void:
	var count := letters.size()
	var i := 0
	while i < count:
		var start := indices[i]
		var ch := letters[i]
		var next := letters[i + 1] if i + 1 < count else ""
		var after := letters[i + 2] if i + 2 < count else ""
		if VOWELS.contains(ch):
			_add_syllable(result, start, "", ch)
			i += 1
			continue
		var line: String = CONSONANT_LINES[ch]
		var step := 1
		if ch == "c" and next == "h":
			line = "sh"
			step = 2
		elif (ch == "l" or ch == "n") and next == "h":
			_add_syllable(result, start, "r" if ch == "l" else "n", "i")
			i += 2
			if i < count and letters[i] == "i":
				i += 1
			continue
		elif (ch == "q" or ch == "g") and next == "u" and (after == "e" or after == "i"):
			step = 2
		elif ch == "c" and (next == "e" or next == "i"):
			line = "s"
		elif ch == "g" and (next == "e" or next == "i"):
			line = "j"
		var vowel_at := i + step
		if vowel_at < count and VOWELS.contains(letters[vowel_at]):
			_add_syllable(result, start, line, letters[vowel_at])
			i = vowel_at + 1
		else:
			_add_syllable(result, start, line, "u")
			i = vowel_at


func _add_syllable(result: Dictionary, index: int, line: String, vowel: String) -> void:
	var key := line + vowel
	key = SPECIAL_SYLLABLES.get(key, key)
	if _voice_streams.has(key):
		result[index] = key
	elif _voice_streams.has(vowel):
		result[index] = vowel


func _load_voices() -> void:
	for file in ResourceLoader.list_directory(VOICE_DIR):
		if not file.begins_with(VOICE_PREFIX) or file.ends_with("/"):
			continue
		var key := file.get_basename().trim_prefix(VOICE_PREFIX)
		var stream := load(VOICE_DIR + file) as AudioStream
		if stream != null and key != "":
			_voice_streams[key] = stream


func _play_voice(index: int) -> void:
	if not GameManager.voice_enabled or not _syllables.has(index):
		return
	var previous := _voice_index
	_voice_index = (_voice_index + 1) % _voices.size()
	_fade_voice(previous, 0.015)
	var player := _voices[_voice_index]
	_kill(_voice_tweens[_voice_index])
	player.stream = _voice_streams[_syllables[index]]
	player.volume_db = voice_volume_db
	player.pitch_scale = maxf(0.01, _line_pitch + randf_range(-voice_pitch_variation, voice_pitch_variation))
	player.play()
	var tween := create_tween()
	tween.tween_interval(syllable_max_length)
	tween.tween_property(player, "volume_db", -40.0, 0.02)
	tween.tween_callback(player.stop)
	_voice_tweens[_voice_index] = tween


func _fade_voice(slot: int, duration: float) -> void:
	var player := _voices[slot]
	_kill(_voice_tweens[slot])
	if not player.playing:
		return
	var tween := create_tween()
	tween.tween_property(player, "volume_db", -40.0, duration)
	tween.tween_callback(player.stop)
	_voice_tweens[slot] = tween


func _build_arrow() -> void:
	_arrow = TextureRect.new()
	_arrow.texture = ARROW
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.visible = false
	ui_dialog.add_child(_arrow)


func _show_arrow() -> void:
	_kill(_arrow_tween)
	var base: Vector2 = ui_dialog.size - ARROW.get_size() - Vector2(6, 6) - Vector2(arrow_bounce, 0)
	_arrow.position = base
	_arrow.modulate.a = 0.0
	_arrow.visible = true
	_arrow_tween = create_tween()
	_arrow_tween.tween_interval(arrow_delay)
	_arrow_tween.tween_property(_arrow, "modulate:a", 1.0, 0.3)
	_arrow_tween.tween_callback(_bounce.bind(base.x))


func _bounce(base_x: float) -> void:
	_arrow_tween = create_tween().set_loops()
	_arrow_tween.tween_property(_arrow, "position:x", base_x + arrow_bounce, 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_arrow_tween.tween_property(_arrow, "position:x", base_x, 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_arrow_tween.tween_interval(0.25)


func _hide_arrow() -> void:
	_kill(_arrow_tween)
	_arrow.visible = false


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
