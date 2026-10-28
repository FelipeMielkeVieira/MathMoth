extends Enemy

@onready var jumpTimer: Timer = $JumpTimer

var _isJumping: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	speed = 100.0
	super._ready()
	
	get_tree().create_timer(1).timeout.connect(_stopJump)

func _physics_process(delta: float) -> void:
	if _isDying:
		return
	
	match state:
		## When on default state, moves through the Curve
		State.NORMAL:
			if _isJumping:
				_move(delta)
		
		## When on Attack State, moves directly to the Moth
		State.ATTACK:
			_attack_move()

func _startJump() -> void:
	_isJumping = true
	var moth := get_tree().get_first_node_in_group("Moth") as Node2D
	if moth != null:
		attackDirection = (moth.global_position - global_position).normalized()
		sprite.rotation = attackDirection.angle() + PI / 2 + _getAttackSpriteRotationOffset()
	get_tree().create_timer(1).timeout.connect(_stopJump)

func _stopJump() -> void:
	_isJumping = false
	jumpTimer.start()

func _on_jump_timer_timeout() -> void:
	_startJump()
