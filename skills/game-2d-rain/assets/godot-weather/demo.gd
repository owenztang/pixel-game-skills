extends Node2D

const WeatherStage = preload("weather/stage.gd")
const BANK = preload("sample-bank.png")
const SKY_MASK = preload("sample-sky-mask.png")
const LABELS := ["Rain", "Thunderstorm", "Snow", "Moon & clouds", "Aurora", "Meteors"]

var stage := WeatherStage.new()
var caption := Label.new()

func _ready() -> void:
	stage.background = BANK
	stage.sky_mask = SKY_MASK
	add_child(stage)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	caption.position = Vector2(12, 10)
	caption.add_theme_color_override("font_shadow_color", Color("#08101e"))
	caption.add_theme_constant_override("shadow_offset_x", 1)
	caption.add_theme_constant_override("shadow_offset_y", 2)
	overlay.add_child(caption)
	_update_caption()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			stage.set_preset(event.physical_keycode - KEY_1)
		KEY_E: stage.show_effects(not stage.effects)
		KEY_R: stage.set_water_rings(not stage.water_rings)
		KEY_M: stage.set_mirror(not stage.mirror)
		KEY_SPACE: stage.set_paused(not stage.paused)
		KEY_T: stage.strike()
	_update_caption()

func _update_caption() -> void:
	var title: String = LABELS[stage.preset] if stage.effects else "Background"
	caption.text = "%s    1–6 weather    E effects    R rings    M reflection    T lightning" % title
