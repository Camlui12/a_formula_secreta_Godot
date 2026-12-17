class_name CutsceneFx
extends RefCounted

const OVERLAY_LAYER := 90


static func shake(target: Node2D, strength: float = 3.0, duration: float = 0.3, steps: int = 8) -> void:
	var origin := target.position
	var step_time := duration / maxi(steps, 1)
	var tween := target.create_tween()
	for i in steps:
		var falloff := 1.0 - float(i) / steps
		var offset := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * falloff
		tween.tween_property(target, "position", origin + offset.round(), step_time)
	tween.tween_property(target, "position", origin, step_time)
	await tween.finished


static func make_overlay(host: Node, color: Color, alpha: float = 0.0, layer: int = OVERLAY_LAYER) -> ColorRect:
	var canvas := CanvasLayer.new()
	canvas.layer = layer
	host.add_child(canvas)
	var rect := ColorRect.new()
	rect.color = color
	rect.modulate.a = alpha
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(rect)
	return rect


static func fade_overlay(rect: ColorRect, to_alpha: float, duration: float) -> void:
	var tween := rect.create_tween()
	tween.tween_property(rect, "modulate:a", to_alpha, maxf(duration, 0.01))
	await tween.finished


static func wait(host: Node, seconds: float) -> void:
	var tween := host.create_tween()
	tween.tween_interval(seconds)
	await tween.finished
