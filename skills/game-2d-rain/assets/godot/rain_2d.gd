extends Node2D

## Mount this node in the gameplay world with a stable transform.
@export var water_shapes: Array[NodePath] = []
@export var emission_area := Vector2(1120, 680)
@export var follow_camera := true
@export var background_z := 0
@export var foreground_z := 2
@export var seed := 381
@export_range(0.0, 1.0) var intensity := 0.60
@export var reduced := false

const FOOT_LIFETIME := 0.68

class SurfaceRain extends Node2D:
	var sites: Array[Vector4] = []
	var steps: Array[Vector3] = []
	var seconds := 0.0
	var intensity := 0.0
	var reduced := false

	func _draw() -> void:
		var active := roundi(sites.size() * intensity * (0.45 if reduced else 1.0))
		for i in active:
			var site := sites[i]
			var point := Vector2(site.x, site.y)
			var age := fposmod(seconds + site.z, site.w)
			if age < 0.08 and not reduced:
				var tip := point - Vector2(4, 13) * (1.0 - age / 0.08)
				draw_rect(Rect2(tip.round(), Vector2(1, 4)), Color("#adcad680"))
			else:
				_draw_ring(point, (age - 0.08) / 0.59, 8.0 + i % 5, 0.58 if reduced else 0.96)
		for step in steps:
			var point := Vector2(step.x, step.y)
			var progress := (seconds - step.z) / 0.68
			_draw_ring(point, progress, 23.0, 0.83)
			if not reduced:
				_draw_ring(point, (progress - 0.15) / 0.85, 16.0, 0.55)

	func _draw_ring(point: Vector2, fraction: float, reach: float, strength: float) -> void:
		if fraction < 0.0 or fraction >= 1.0:
			return
		var radius := 2.0 + (reach - 2.0) * (1.0 - pow(1.0 - fraction, 1.8))
		var alpha := pow(1.0 - fraction, 1.18) * strength
		for i in 24:
			if i % 5 == 3:
				continue
			var angle := i * TAU / 24.0
			var pixel := (point + Vector2(cos(angle), sin(angle) * 0.52) * radius).round()
			draw_rect(Rect2(pixel, Vector2(1.5, 1.5)), Color(0.80, 0.87, 0.90, alpha))

var _emitters: Array[GPUParticles2D] = []
var _masks: Array[Polygon2D] = []
var _surfaces: Array[SurfaceRain] = []
var _clock := 0.0

func _ready() -> void:
	_emitters.append(_make_rain(235.0, 8, 0.35, 190, 17, background_z))
	_emitters.append(_make_rain(301.0, 13, 0.51, 156, 61, foreground_z))
	rebuild_water()
	set_weather(intensity, reduced)
	_update_emission_area()

func _make_rain(speed: float, length: int, alpha: float, count: int, salt: int, depth: int) -> GPUParticles2D:
	var emitter := GPUParticles2D.new()
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(emission_area.x * 0.5, emission_area.y * 0.5, 0)
	material.particle_flag_disable_z = true
	material.direction = Vector3(0.18, 1.0, 0.0)
	material.spread = 0.0
	material.gravity = Vector3.ZERO
	material.initial_velocity_min = speed * 0.93
	material.initial_velocity_max = speed * 1.07
	material.color = Color(0.72, 0.80, 0.84, alpha)
	emitter.process_material = material
	var texture := Image.create_empty(4, length, false, Image.FORMAT_RGBA8)
	for y in length:
		texture.set_pixel(int(y * 0.18), y, Color(1, 1, 1, lerpf(0.3, 1.0, float(y) / length)))
	emitter.texture = ImageTexture.create_from_image(texture)
	emitter.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	emitter.local_coords = false
	emitter.use_fixed_seed = true
	emitter.seed = absi(seed + salt)
	emitter.amount = count
	emitter.lifetime = 0.94
	emitter.preprocess = 1.0
	emitter.fixed_fps = 30
	emitter.z_index = depth
	emitter.emitting = false
	add_child(emitter)
	return emitter

func rebuild_water() -> void:
	for mask in _masks:
		remove_child(mask)
		mask.queue_free()
	_masks.clear()
	_surfaces.clear()
	for path in water_shapes:
		var shape := get_node_or_null(path)
		if not (shape is Polygon2D or shape is CollisionPolygon2D):
			push_warning("Rain water shape must be Polygon2D or CollisionPolygon2D: %s" % path)
			continue
		var source := shape as Node2D
		var points := PackedVector2Array()
		var offset: Vector2 = shape.offset if shape is Polygon2D else Vector2.ZERO
		for point in shape.polygon:
			points.append(to_local(source.to_global(point + offset)))
		if points.size() < 3:
			continue
		var mask := Polygon2D.new()
		mask.polygon = points
		mask.z_index = background_z
		mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		add_child(mask)
		var surface := SurfaceRain.new()
		mask.add_child(surface)
		var area := Rect2(points[0], Vector2.ZERO)
		for point in points:
			area = area.expand(point)
		var target := clampi(roundi(area.get_area() / 1700.0), 2, 12)
		var rng := RandomNumberGenerator.new()
		rng.seed = absi(seed + _masks.size() * 13)
		for attempt in target * 16:
			var point := area.position + area.size * Vector2(rng.randf(), rng.randf())
			if Geometry2D.is_point_in_polygon(point, points):
				surface.sites.append(Vector4(point.x, point.y, rng.randf() * 3, rng.randf_range(1.38, 2.73)))
			if surface.sites.size() == target:
				break
		_masks.append(mask)
		_surfaces.append(surface)

func _update_emission_area() -> void:
	var center := global_position
	var area := emission_area
	var camera := get_viewport().get_camera_2d()
	if follow_camera and camera:
		center = camera.get_screen_center_position()
		var visible := get_viewport_rect().size / camera.zoom.abs()
		area = area.max(visible + Vector2(100, 180))
	var extents := Vector3(area.x * 0.5, area.y * 0.5, 0)
	var bounds := Rect2(-area * 0.5 - Vector2(70, 60), area + Vector2(180, 390))
	for emitter in _emitters:
		if follow_camera and camera:
			emitter.global_position = center - Vector2(20, 95)
		var material := emitter.process_material as ParticleProcessMaterial
		if material.emission_box_extents != extents:
			material.emission_box_extents = extents
		if emitter.visibility_rect != bounds:
			emitter.visibility_rect = bounds

func set_weather(amount: float, low_fx := false) -> void:
	intensity = clampf(amount, 0.0, 1.0)
	reduced = low_fx
	for i in _emitters.size():
		var amount_for_layer := 0.0 if reduced and i == 1 else intensity
		_emitters[i].amount_ratio = amount_for_layer
		_emitters[i].emitting = amount_for_layer > 0.0
		_emitters[i].visible = amount_for_layer > 0.0

## Call from the host's footstep event, using the actor's position in world coordinates.
func footstep(world_point: Vector2) -> bool:
	var local := to_local(world_point)
	var which := _patch_at(local)
	if which < 0:
		return false
	var surface := _surfaces[which]
	if surface.steps.size() >= 12:
		surface.steps.pop_front()
	surface.steps.append(Vector3(local.x, local.y, _clock))
	return true

func is_wet(world_point: Vector2) -> bool:
	return _patch_at(to_local(world_point)) >= 0

func _patch_at(local: Vector2) -> int:
	for i in _masks.size():
		if Geometry2D.is_point_in_polygon(local, _masks[i].polygon):
			return i
	return -1

func _process(delta: float) -> void:
	_clock += delta
	_update_emission_area()
	for surface in _surfaces:
		surface.seconds = _clock
		surface.intensity = intensity
		surface.reduced = reduced
		surface.steps = surface.steps.filter(func(step: Vector3) -> bool: return _clock - step.z < FOOT_LIFETIME)
		surface.queue_redraw()
