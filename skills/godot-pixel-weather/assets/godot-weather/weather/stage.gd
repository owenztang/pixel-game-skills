extends Node2D

const SIZE := Vector2(672, 378)
const WATER = preload("water_weather.gdshader")
const SkyWeather = preload("sky_weather.gd")
const PRESETS = [
	{"id":"rain", "name":"雨夜", "rain":0.55, "mirror":0.88, "fog":0.09, "wind":0.27, "waves":0.43},
	{"id":"storm", "name":"雷雨", "rain":0.96, "mirror":0.91, "fog":0.21, "storm":1.0, "wind":0.51, "waves":0.86},
	{"id":"snow", "name":"飘雪", "snow":0.53, "mirror":0.60, "fog":0.23, "ice":0.68, "wind":-0.18, "waves":0.12},
	{"id":"clouds", "name":"流云映月", "sky":true, "mirror":0.88, "fog":0.13, "wind":0.18, "waves":0.28},
	{"id":"aurora", "name":"极光", "sky":true, "exposure":0.69, "mirror":0.94, "fog":0.05, "wind":0.10, "waves":0.32},
	{"id":"shooting-stars", "name":"流星雨", "sky":true, "mirror":0.91, "fog":0.04, "wind":0.08, "waves":0.19},
]

@export var background: Texture2D
@export_range(0.35, 0.80, 0.001) var waterline := 0.572
@export var sky_mask: Texture2D
@export var rain_sound: AudioStreamWAV
@export var enable_audio := true

class WeatherOverlay extends Node2D:
	var stage: Node2D

	func _draw() -> void:
		stage.draw_weather(self)

var preset := 0
var power := 1.0
var wind := 0.27
var wave_power := 0.43
var effects := true
var mirror := true
var water_rings := true
var paused := false
var audio_enabled := true
var clock := 0.0
var lightning := 0.0
var strike_count := 0
var _flash_at := -10.0
var _thunder_at := -1.0
var _next_strike := 1.18
var _material := ShaderMaterial.new()
var _overlay := WeatherOverlay.new()
var _emitters: Array[GPUParticles2D] = []
var _rain_audio := AudioStreamPlayer.new()
var _thunder_audio := AudioStreamPlayer.new()
var _sky = SkyWeather.new()
var _sites: Array[Vector3] = []
var _main_bolt := PackedVector2Array()
var _fork_bolt := PackedVector2Array()

func _ready() -> void:
	if background == null:
		push_error("Set a background texture before adding WeatherStage to the scene.")
		set_process(false)
		return
	var scene := Sprite2D.new()
	scene.texture = background
	scene.centered = false
	scene.scale = SIZE / background.get_size()
	scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_material.shader = WATER
	_material.set_shader_parameter("grid_size", SIZE)
	_material.set_shader_parameter("bank", waterline)
	scene.material = _material
	add_child(scene)
	_emitters.append(_make_emitter(375, 0.97, 17, 1))
	_emitters.append(_make_emitter(185, 0.82, 83, 3))
	_overlay.stage = self
	_overlay.z_index = 2
	add_child(_overlay)
	add_child(_sky)
	_material.set_shader_parameter("sky_effect", _sky.get_texture())
	if sky_mask:
		_material.set_shader_parameter("sky_mask", sky_mask)
		_material.set_shader_parameter("use_sky_mask", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 381
	for i in 44:
		_sites.append(Vector3(rng.randf_range(28, SIZE.x-28),
			rng.randf_range(SIZE.y*waterline+12, SIZE.y-17), rng.randf() * 2.45))
	audio_enabled = enable_audio and DisplayServer.get_name() != "headless"
	_make_audio()
	set_preset(0)

func _make_emitter(count: int, lifetime: float, seed: int, depth: int) -> GPUParticles2D:
	var emitter := GPUParticles2D.new()
	var material := ParticleProcessMaterial.new()
	material.particle_flag_disable_z = true
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(395, 198, 0)
	material.gravity = Vector3.ZERO
	emitter.position = Vector2(SIZE.x*0.5, 72)
	emitter.amount = count
	emitter.lifetime = lifetime
	emitter.preprocess = 1.1
	emitter.fixed_fps = 30
	emitter.local_coords = false
	emitter.use_fixed_seed = true
	emitter.seed = seed
	emitter.z_index = depth
	emitter.visibility_rect = Rect2(-435, -250, 880, 790)
	emitter.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	emitter.emitting = false
	emitter.process_material = material
	add_child(emitter)
	return emitter

func _particle_texture(index: int, snow: bool) -> ImageTexture:
	if snow:
		var size := 4 if index == 0 else 6
		var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
		for y in size:
			for x in size:
				var distance := Vector2(x+0.5,y+0.5).distance_to(Vector2.ONE*size*0.5)
				if distance <= size*0.48:
					image.set_pixel(x,y,Color(0.90,0.96,1.0,0.4 if distance>size*0.34 else 0.92))
		return ImageTexture.create_from_image(image)
	var length := 14 if index == 0 else 23
	var slant := clampf(wind*0.65,-0.45,0.45)
	var inset := ceili(length * absf(slant)) + 2
	var image := Image.create_empty(inset*2+1,length,false,Image.FORMAT_RGBA8)
	for y in length:
		var x := clampi(roundi(inset+(y-length*0.5)*slant),1,inset*2-1)
		var fade := smoothstep(0.0,1.0,float(y)/length)
		image.set_pixel(x,y,Color(0.69,0.88,1.0,0.11+0.79*fade))
		if index == 1 and fade>0.45:
			image.set_pixel(x+1,y,Color(0.61,0.80,0.98,0.34*fade))
	return ImageTexture.create_from_image(image)

func _make_audio() -> void:
	add_child(_rain_audio)
	add_child(_thunder_audio)
	if rain_sound:
		var loop := rain_sound.duplicate() as AudioStreamWAV
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length()*loop.mix_rate)
		_rain_audio.stream = loop
	_thunder_audio.stream = _make_thunder()
	_thunder_audio.volume_db = -10

func _make_thunder() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := int(wav.mix_rate*2.4)
	var data := PackedByteArray()
	data.resize(samples*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 781
	var low := 0.0
	var crack := 0.0
	for i in samples:
		var t := float(i)/wav.mix_rate
		var white := rng.randf_range(-1.0,1.0)
		low = lerpf(low,white,0.023)
		crack = lerpf(crack,white,0.14)
		var attack := minf(1.0,t/0.014)
		var tail := exp(-2.8*t)
		var signal_value := (low*2.5 + sin(TAU*38*t+t*t*5)*0.19)*tail + crack*0.68*exp(-12.0*t)
		data.encode_s16(i*2,roundi(clampf(signal_value*attack,-1.0,1.0)*32767.0))
	wav.data = data
	return wav

## Use after entering the tree. An unknown ID leaves the current preset in place.
func play_weather(id: String) -> bool:
	for index in PRESETS.size():
		if PRESETS[index].id == id:
			set_preset(index)
			return true
	return false

func set_preset(index: int) -> void:
	preset = clampi(index,0,PRESETS.size()-1)
	var profile: Dictionary = PRESETS[preset]
	power = 1.0
	wind = profile.wind
	wave_power = profile.waves
	clock = 0.0
	_thunder_audio.stop()
	_flash_at = -10.0
	_thunder_at = -1.0
	_next_strike = 1.18
	lightning = 0.0
	_sky.show_weather(profile.id if profile.get("sky", false) else "")
	_refresh_emitters()
	_refresh_audio()
	_refresh_native()
	_update_visuals()

func set_intensity(value: float) -> void:
	power = clampf(value, 0.0, 1.0)
	_refresh_emitters(false)
	_refresh_audio()
	_refresh_native()
	_update_visuals()

func set_wind(value: float) -> void:
	wind = value
	_refresh_emitters()
	_update_visuals()

func set_agitation(value: float) -> void:
	wave_power = clampf(value, 0.0, 1.0)
	_update_visuals()

func show_effects(enabled: bool) -> void:
	effects = enabled
	_refresh_emitters(false)
	_refresh_audio()
	_refresh_native()
	_update_visuals()

func set_mirror(enabled: bool) -> void:
	mirror = enabled
	_update_visuals()

func set_water_rings(enabled: bool) -> void:
	water_rings = enabled
	_overlay.queue_redraw()

func set_audio(enabled: bool) -> void:
	audio_enabled = enabled
	if not enabled:
		_thunder_audio.stop()
	_refresh_audio()

func set_paused(enabled: bool) -> void:
	paused = enabled
	for emitter in _emitters:
		emitter.speed_scale = 0.0 if paused else 1.0
	_rain_audio.stream_paused = paused
	_thunder_audio.stream_paused = paused
	_refresh_native()

func _refresh_native() -> void:
	_sky.set_playback(effects, power, paused)

func _refresh_audio() -> void:
	var rain: float = PRESETS[preset].get("rain",0.0)*power
	if audio_enabled and effects and _rain_audio.stream and rain>0.03:
		_rain_audio.volume_db = lerpf(-23,-10,rain)
		if not _rain_audio.playing:
			_rain_audio.play()
		_rain_audio.stream_paused = paused
	else:
		_rain_audio.stop()

func _refresh_emitters(rebuild_textures := true) -> void:
	var profile: Dictionary = PRESETS[preset]
	var snow: bool = profile.get("snow",0.0)>0.0
	var precipitation: float = maxf(profile.get("rain",0.0),profile.get("snow",0.0))*power
	for i in _emitters.size():
		var emitter := _emitters[i]
		var material := emitter.process_material as ParticleProcessMaterial
		var speed := (42.0+i*34.0) if snow else (251.0+i*112.0)
		material.direction = Vector3((1.3 if snow else 0.65)*wind,1.0,0.0).normalized()
		material.spread = 9.0 if snow else 1.2
		material.initial_velocity_min = speed*0.82
		material.initial_velocity_max = speed*1.16
		material.color = Color(0.85,0.93,1.0,0.58 if i==0 else 0.86)
		if rebuild_textures:
			emitter.texture = _particle_texture(i,snow)
		emitter.amount_ratio = precipitation*(0.80 if i==1 else 1.0)
		emitter.emitting = effects and precipitation>0.015
		emitter.visible = emitter.emitting
		if emitter.emitting and rebuild_textures:
			emitter.restart(true)

func _update_visuals() -> void:
	var profile: Dictionary = PRESETS[preset]
	_material.set_shader_parameter("clock",clock)
	_material.set_shader_parameter("effects",1.0 if effects else 0.0)
	_material.set_shader_parameter("mirror",profile.mirror if mirror else 0.0)
	_material.set_shader_parameter("agitation",wave_power)
	_material.set_shader_parameter("wind",wind)
	_material.set_shader_parameter("fog",profile.get("fog",0.0)*power)
	_material.set_shader_parameter("ice",profile.get("ice",0.0)*power)
	_material.set_shader_parameter("storm",profile.get("storm",0.0)*power)
	_material.set_shader_parameter("flash",lightning)
	var sky: bool = profile.get("sky", false)
	_material.set_shader_parameter("exposure", lerpf(1.0, profile.get("exposure",1.0), power))
	_material.set_shader_parameter("sky_mix", power if sky else 0.0)
	_material.set_shader_parameter("sky_height", 0.42 if profile.id == "clouds" else 0.52)
	_overlay.queue_redraw()

func strike() -> void:
	if not effects or PRESETS[preset].id != "storm":
		return
	strike_count += 1
	_flash_at = clock
	_thunder_at = clock+0.29
	_next_strike = clock+3.05
	var rng := RandomNumberGenerator.new()
	rng.seed = strike_count*311
	var point := Vector2(430.0 if strike_count%2==1 else 183.0,-5.0)
	_main_bolt = PackedVector2Array([point])
	for i in 8:
		point += Vector2(rng.randf_range(-18,11),rng.randf_range(10,20))
		_main_bolt.append(point)
	point = _main_bolt[3]
	_fork_bolt = PackedVector2Array([point])
	for i in 5:
		point += Vector2(rng.randf_range(6,18),rng.randf_range(5,12))
		_fork_bolt.append(point)

func _process(delta: float) -> void:
	if paused:
		return
	clock += delta
	if effects and PRESETS[preset].id == "storm" and clock>=_next_strike:
		strike()
	if _thunder_at>=0 and clock>=_thunder_at:
		_thunder_at = -1.0
		if audio_enabled:
			_thunder_audio.play()
	var flash_time := clock-_flash_at
	lightning = clampf(exp(-flash_time*13.0)+0.68*exp(-absf(flash_time-0.16)*35.0),0.0,1.0) if flash_time<0.63 else 0.0
	_update_visuals()

func draw_weather(target: Node2D) -> void:
	if not effects:
		return
	var rain: float = PRESETS[preset].get("rain",0.0)*power
	if water_rings and rain>0.01:
		_draw_splashes(target,rain)
	if lightning>0.045:
		_draw_bolt(target,_main_bolt,lightning,1.0)
		_draw_bolt(target,_fork_bolt,lightning,0.63)

func _draw_splashes(target: Node2D, rain: float) -> void:
	var count := roundi(_sites.size() * rain)
	for i in count:
		var site := _sites[i]
		var cycle := 1.58 + float(i % 9) * 0.098
		var age := fposmod(clock + site.z, cycle) - 0.11
		_draw_impact(target, Vector2(site.x, site.y), age, rain)

func _draw_impact(target: Node2D, point: Vector2, age: float, rain: float) -> void:
	if age < -0.16 or age >= 0.85:
		return
	var depth := smoothstep(SIZE.y * waterline, SIZE.y, point.y)
	var scale_at_point := lerpf(0.56, 1.28, depth)
	var incoming := Vector2(wind * 0.65, 1.0).normalized()
	if age < 0.0:
		var head := point + incoming * age * 305.0
		var tail := head - incoming * 14.0 * scale_at_point
		target.draw_line(tail.round(), head.round(), Color(0.60, 0.85, 0.97, 0.65), 1.0)
		return
	if age < 0.19:
		var t := age / 0.19
		var lift := sin(t * PI) * 9.0 * scale_at_point
		for side: float in [-1.0, 1.0]:
			var spread := side * (1.0 + t * 6.0) * scale_at_point
			var tip := (point + Vector2(spread, -lift)).round()
			target.draw_line(lerp(point, tip, 0.65).round(), tip,
				Color(0.76, 0.95, 1.0, 0.85 * (1.0 - t)), 1.0)
		if age < 0.09:
			target.draw_rect(Rect2(point.round() - Vector2(2, 0), Vector2(4, 1)),
				Color(0.84, 0.97, 1.0, 1.0 - age * 6.0))
	_draw_ring(target, point, age, depth, scale_at_point, 0.65 + rain * 0.23)
	_draw_ring(target, point, age - 0.13, depth, scale_at_point * 0.77, 0.40 + rain * 0.20)

func _draw_ring(target: Node2D, point: Vector2, age: float, depth: float, scale_at_point: float, peak: float) -> void:
	if age < 0.0 or age >= 0.72:
		return
	var t := age / 0.72
	var radius := (3.0 + 22.0 * (1.0 - pow(1.0 - t, 1.38))) * scale_at_point
	var half_height := radius * lerpf(0.25, 0.42, depth)
	var alpha := peak * pow(1.0 - t, 1.38)
	var outline := PackedVector2Array()
	for spoke in 33:
		var angle := spoke * TAU / 32.0
		outline.append((point + Vector2(cos(angle) * radius, sin(angle) * half_height)).round())
	target.draw_polyline(outline, Color(0.035, 0.14, 0.20, alpha * 0.88), 2.8)
	target.draw_polyline(outline, Color(0.37, 0.74, 0.85, alpha * 0.58), 1.0)
	var width := 1.6 if depth > 0.52 else 1.0
	target.draw_polyline(outline.slice(2, 14), Color(0.71, 0.92, 0.98, alpha), width)
	target.draw_polyline(outline.slice(20, 29), Color(0.55, 0.86, 0.94, alpha * 0.72), 1.0)

func _draw_bolt(target: Node2D, points: PackedVector2Array, pulse: float, weight: float) -> void:
	if points.size()<2:
		return
	target.draw_polyline(points,Color(0.19,0.50,1.0,0.18*pulse),18*weight)
	target.draw_polyline(points,Color(0.38,0.68,1.0,0.49*pulse),6*weight)
	target.draw_polyline(points,Color(0.86,0.95,1.0,pulse),2.1*weight)
