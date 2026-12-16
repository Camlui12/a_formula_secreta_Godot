extends Node

signal npc_bark_requested(npc: Node, line: String)

func _ready() -> void:
	if OS.is_debug_build():
		npc_bark_requested.connect(_on_npc_bark_requested)

func _on_npc_bark_requested(npc: Node, line: String) -> void:
	var npc_name: String = String(npc.name) if npc != null else "null"
	print("[Bark] %s: \"%s\"" % [npc_name, line])
