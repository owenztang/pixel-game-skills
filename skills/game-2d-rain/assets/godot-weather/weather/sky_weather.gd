extends SubViewport

const SCENES := {
	"clouds": preload("res://addons/pixelfx_particles/fx/weather/clouds.tscn"),
	"aurora": preload("res://addons/pixelfx_particles/fx/weather/aurora.tscn"),
	"shooting-stars": preload("res://addons/pixelfx_particles/fx/weather/shooting-stars.tscn")
}

var _effect: PfxEffect

func _ready() -> void:
	size = Vector2i(320, 180)
	world_2d = World2D.new()
	transparent_bg = true
	render_target_update_mode = UPDATE_DISABLED

func show_weather(id: String) -> void:
	if is_instance_valid(_effect):
		remove_child(_effect)
		_effect.queue_free()
		_effect = null
	render_target_update_mode = UPDATE_DISABLED
	if not SCENES.has(id):
		return
	var scene: PackedScene = SCENES[id]
	_effect = scene.instantiate() as PfxEffect
	_effect.autoplay = false
	_effect.sound = false
	_effect.show_actor = false
	_effect.position = Vector2(_effect.origin)
	_effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_effect)
	_effect.play()

func set_playback(enabled: bool, intensity: float, paused: bool) -> void:
	if not is_instance_valid(_effect):
		return
	var active := enabled and intensity > 0.0
	_effect.visible = active
	_effect.speed = 1.0 if active and not paused else 0.0
	render_target_update_mode = UPDATE_ALWAYS if active else UPDATE_DISABLED
