class_name MothProjectile
extends Node2D

signal target_reached

const PROJECTILE_START_TEXTURE: Texture2D = preload("res://Assets/Sprites/Personagens/Moth/Projectile/ProjectileStart.png")
const PROJECTILE_MIDDLE_TEXTURES: Array[Texture2D] = [
	preload("res://Assets/Sprites/Personagens/Moth/Projectile/ProjectileMiddle01.png"),
	preload("res://Assets/Sprites/Personagens/Moth/Projectile/ProjectileMiddle02.png"),
	preload("res://Assets/Sprites/Personagens/Moth/Projectile/ProjectileMiddle03.png"),
	preload("res://Assets/Sprites/Personagens/Moth/Projectile/ProjectileMiddle04.png")
]
const START_CLOUD_PARTICLE_COUNT: int = 5
const START_CLOUD_FORWARD_OFFSET: float = 54.0
const MIDDLE_PARTICLE_COUNT: int = 12
const MIDDLE_PARTICLE_INTERVAL: float = 0.035
const MIDDLE_PARTICLE_TRAVEL_DURATION: float = 0.45
const START_CLOUD_FADE_DURATION: float = 0.55
const PARTICLE_FADE_DELAY_RATIO: float = 0.75

var _impactPosition: Vector2
var _endPosition: Vector2
var _middleSpawnOffset: float
var _travelDirection: Vector2
var _travelPerpendicular: Vector2
var _impactEmitted: bool = false

func launch(startPosition: Vector2, targetPosition: Vector2) -> void:
	global_position = startPosition
	_impactPosition = to_local(targetPosition)
	_travelDirection = (targetPosition - startPosition).normalized()
	if _travelDirection == Vector2.ZERO:
		_travelDirection = Vector2.UP
	_travelPerpendicular = Vector2(-_travelDirection.y, _travelDirection.x)
	_endPosition = to_local(_get_screen_edge_position())
	_middleSpawnOffset = minf(
		START_CLOUD_FORWARD_OFFSET,
		maxf(_impactPosition.dot(_travelDirection) - 8.0, 0.0)
	)
	z_index = 2

	_create_start_cloud()
	_start_projectile_stream()

func _get_screen_edge_position() -> Vector2:
	var viewportSize: Vector2 = get_viewport_rect().size
	var canvasTransform: Transform2D = get_viewport().get_canvas_transform()
	var screenStart: Vector2 = canvasTransform * global_position
	var screenDirection: Vector2 = canvasTransform.basis_xform(_travelDirection).normalized()
	var edgeDistance: float = INF

	if screenDirection.x > 0.0:
		edgeDistance = minf(edgeDistance, (viewportSize.x - screenStart.x) / screenDirection.x)
	elif screenDirection.x < 0.0:
		edgeDistance = minf(edgeDistance, -screenStart.x / screenDirection.x)

	if screenDirection.y > 0.0:
		edgeDistance = minf(edgeDistance, (viewportSize.y - screenStart.y) / screenDirection.y)
	elif screenDirection.y < 0.0:
		edgeDistance = minf(edgeDistance, -screenStart.y / screenDirection.y)

	var screenEnd: Vector2 = screenStart + screenDirection * maxf(edgeDistance, 0.0)
	return canvasTransform.affine_inverse() * screenEnd

func _create_start_cloud() -> void:
	for _index in START_CLOUD_PARTICLE_COUNT:
		var particle := Sprite2D.new()
		particle.texture = PROJECTILE_START_TEXTURE
		particle.position = (
			_travelDirection * (START_CLOUD_FORWARD_OFFSET + randf_range(-3.0, 3.0))
			+ _travelPerpendicular * randf_range(-9.0, 9.0)
		)
		particle.rotation = randf_range(0.0, TAU)
		particle.scale = Vector2.ONE * randf_range(1.8, 2.4)
		particle.modulate.a = randf_range(0.9, 1.0)
		add_child(particle)

		var cloudTween := create_tween()
		cloudTween.set_parallel(true)
		cloudTween.tween_property(
			particle,
			"position",
			particle.position
				+ _travelDirection * randf_range(8.0, 16.0)
				+ _travelPerpendicular * randf_range(-14.0, 14.0),
			START_CLOUD_FADE_DURATION
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		cloudTween.tween_property(
			particle,
			"scale",
			particle.scale * 1.4,
			START_CLOUD_FADE_DURATION
		)
		cloudTween.tween_property(
			particle,
			"modulate:a",
			0.0,
			START_CLOUD_FADE_DURATION
		)
		cloudTween.chain().tween_callback(particle.queue_free)

func _start_projectile_stream() -> void:
	var streamTween := create_tween()
	streamTween.tween_interval(0.1)
	for index in MIDDLE_PARTICLE_COUNT:
		streamTween.tween_callback(_spawn_middle_particle)
		if index < MIDDLE_PARTICLE_COUNT - 1:
			streamTween.tween_interval(MIDDLE_PARTICLE_INTERVAL)

	streamTween.tween_interval(MIDDLE_PARTICLE_TRAVEL_DURATION)
	streamTween.tween_callback(queue_free)

func _spawn_middle_particle() -> void:
	var particle := Sprite2D.new()
	particle.texture = PROJECTILE_MIDDLE_TEXTURES[randi_range(0, PROJECTILE_MIDDLE_TEXTURES.size() - 1)]
	particle.position = (
		_travelDirection * _middleSpawnOffset
		+ _travelPerpendicular * randf_range(-12.0, 12.0)
	)
	particle.rotation = _travelDirection.angle() + PI / 2.0 + randf_range(-0.25, 0.25)
	particle.scale = Vector2.ONE * randf_range(1.8, 2.4)
	particle.modulate.a = randf_range(0.9, 1.0)
	add_child(particle)

	var flightTween := create_tween()
	if not _impactEmitted:
		var impactProgress: float = clampf(
			(_impactPosition - particle.position).dot(_travelDirection)
			/ maxf((_endPosition - particle.position).dot(_travelDirection), 1.0),
			0.0,
			1.0
		)
		var impactTweenDuration: float = MIDDLE_PARTICLE_TRAVEL_DURATION * impactProgress
		var impactParticlePosition: Vector2 = _impactPosition
		impactParticlePosition += _travelPerpendicular * randf_range(-4.0, 4.0)
		flightTween.tween_property(
			particle,
			"position",
			impactParticlePosition,
			impactTweenDuration
		).set_trans(Tween.TRANS_LINEAR)
		flightTween.tween_callback(_emit_target_reached)
		var remainingDuration: float = MIDDLE_PARTICLE_TRAVEL_DURATION - impactTweenDuration
		if remainingDuration > 0.0:
			flightTween.tween_property(
				particle,
				"position",
				_endPosition,
				remainingDuration
			).set_trans(Tween.TRANS_LINEAR)
	else:
		flightTween.tween_property(
			particle,
			"position",
			_endPosition + _travelPerpendicular * randf_range(-12.0, 12.0),
			MIDDLE_PARTICLE_TRAVEL_DURATION
		).set_trans(Tween.TRANS_LINEAR)
	flightTween.tween_callback(particle.queue_free)

	var fadeTween := create_tween()
	fadeTween.tween_interval(MIDDLE_PARTICLE_TRAVEL_DURATION * PARTICLE_FADE_DELAY_RATIO)
	fadeTween.tween_property(
		particle,
		"modulate:a",
		0.0,
		MIDDLE_PARTICLE_TRAVEL_DURATION * (1.0 - PARTICLE_FADE_DELAY_RATIO)
	)

func _emit_target_reached() -> void:
	if _impactEmitted:
		return
	_impactEmitted = true
	target_reached.emit()
