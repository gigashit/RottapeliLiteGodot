extends CharacterBody2D

@export var speed: float = 500.0          # horizontal movement speed (px/sec)
@export var jump_velocity: float = -1000.0 # negative = up in Godot y-down coordinates
@export var gravity: float = 2200.0       # gravity acceleration (px/sec^2)
@export var max_fall_speed: float = 2000.0

# Optional: small coyote time and jump buffer to make jumping friendlier
@export var coyote_time: float = 0.12      # seconds after leaving ground you can still jump
@export var jump_buffer_time: float = 0.08 # seconds to buffer a jump press

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	# Called when node enters scene tree. Useful for initialization.
	pass

func _physics_process(delta: float) -> void:

	# --- HORIZONTAL INPUT ---
	var input_h := Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	# input_h is -1..1 depending on keys pressed (left = -1, right = +1)

	# Set horizontal velocity directly
	velocity.x = input_h * speed

	# --- VERTICAL / GRAVITY ---
	# If we are on floor, reset coyote timer
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = max(_coyote_timer - delta, 0.0)

	# Apply gravity to vertical velocity
	velocity.y += gravity * delta
	# Clamp fall speed so velocity doesn't grow without bound
	if velocity.y > max_fall_speed:
		velocity.y = max_fall_speed

	# --- JUMP BUFFER (register jump presses slightly before landing) ---
	if Input.is_action_just_pressed("ui_jump"):
		_jump_buffer_timer = jump_buffer_time

	_jump_buffer_timer = max(_jump_buffer_timer - delta, 0.0)

	# Check whether we can jump: either on floor OR within coyote time
	var can_jump := is_on_floor() or _coyote_timer > 0.0

	if _jump_buffer_timer > 0.0 and can_jump:
		# perform jump
		velocity.y = jump_velocity
		# consume jump buffer
		_jump_buffer_timer = 0.0
		# reset coyote timer (we have jumped)
		_coyote_timer = 0.0

	# Finally, move the character using the CharacterBody2D API.
	move_and_slide()
	
	# --- ANIMATION + DIRECTION ---
	update_animation(input_h)

func update_animation(input_h: float) -> void:
	# Flip sprite if moving left/right
	if input_h < 0:
		anim.flip_h = true
	elif input_h > 0:
		anim.flip_h = false

	var moving_horizontally = abs(velocity.x) > 10

	if is_on_floor():
		if moving_horizontally:
			play_anim_if_not("run_ground")
		else:
			play_anim_if_not("idle_ground")
	else:
		# Air animations
		if moving_horizontally:
			play_anim_if_not("run_air")
		else:
			play_anim_if_not("idle_air")


func play_anim_if_not(anim_name: String) -> void:
	# Only switch animation if it's different (avoids restarting loops)
	if anim.animation != anim_name:
		anim.play(anim_name)
