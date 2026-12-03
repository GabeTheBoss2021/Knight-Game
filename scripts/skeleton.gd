
extends CharacterBody2D

@export_group("Health")
@export var max_health: int = 100
@export var score_reward: int = 100

@export_group("Movement")
@export var patrol_speed: float = 75.0
@export var chase_speed: float = 120.0
@export var detection_range: float = 180.0
@export var lose_range: float = 300.0
@export var gravity: float = 980.0
@export var max_fall_speed: float = 500.0
@export var use_ledge_detection: bool = true

@export_group("Jumping")
@export var can_jump: bool = true
@export var jump_velocity: float = -220.0
@export var jump_cooldown: float = 0.8

@export_group("Combat")
@export var attack_range: float = 22.0
@export var attack_cooldown: float = 1.0
@export var attack_offset: float = 18.0
@export var attack1_damage: int = 10
@export var attack2_damage: int = 15
@export var knockback_strength: float = 80.0
@export var hurt_duration: float = 0.25
@export var knockback_friction: float = 400.0

# =====================================
# AUDIO VOLUME
# =====================================

@export_group("Audio Volume")
@export var footstep_volume: float = -15.0
@export var swing_volume: float = -8.0
@export var impact_volume: float = -5.0
@export var hurt_volume: float = -6.0
@export var death_volume: float = -5.0

# =====================================
# AUDIO PITCH
# =====================================

@export_group("Audio Pitch")
@export var swing_pitch_min: float = 1.05
@export var swing_pitch_max: float = 1.15

@export var impact_pitch_min: float = 1.05
@export var impact_pitch_max: float = 1.15

@export var footstep_pitch_min: float = 1.05
@export var footstep_pitch_max: float = 1.15

@export var voice_pitch_min: float = 0.95
@export var voice_pitch_max: float = 1.05

@export_group("Audio Settings")
@export var footstep_interval: float = 0.35
@export var audio_max_distance: float = 400.0

# =====================================
# SOUND EFFECTS
# =====================================

@export_group("Sound Effects")

@export var attack1_sound: AudioStream = preload(
	"res://audio/skeleton/skeletonswing.mp3"
)

@export var attack2_sound: AudioStream = preload(
	"res://audio/skeleton/skeletonswing.mp3"
)

@export var impact_sound: AudioStream = preload(
	"res://audio/player/swordimpact.mp3"
)

@export var footstep_sound: AudioStream = preload(
	"res://audio/skeleton/skeletonfootsteps.mp3"
)

@export var hurt_sound: AudioStream = preload(
	"res://audio/skeleton/skeletonhurt.mp3"
)

@export var death_sound: AudioStream = preload(
	"res://audio/skeleton/skeletondeath.mp3"
)

# =====================================
# VARIABLES
# =====================================

var health: int
var direction: int = 1

var player: Node2D

var is_dead: bool = false
var is_attacking: bool = false
var is_hurt: bool = false
var is_chasing: bool = false

var attack_timer: float = 0.0
var hurt_timer: float = 0.0
var footstep_timer: float = 0.0
var jump_timer: float = 0.0

var attack_has_hit: bool = false

var current_attack: String = "attack1"
var current_damage: int = 10

# =====================================
# NODES
# =====================================

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

@onready var ray_right: RayCast2D = $RayCastRight
@onready var ray_left: RayCast2D = $RayCastLeft

@onready var ground_right: RayCast2D = $GroundCheckRight
@onready var ground_left: RayCast2D = $GroundCheckLeft

@onready var hurtbox: Area2D = $Hurtbox
@onready var attack_hitbox: Area2D = $AttackHitbox

@onready var health_bar: TextureProgressBar = $HealthBar

@onready var movement_audio: AudioStreamPlayer2D = $Sounds/Movement
@onready var combat_audio: AudioStreamPlayer2D = $Sounds/Combat
@onready var impact_audio: AudioStreamPlayer2D = $Sounds/Impact
@onready var voice_audio: AudioStreamPlayer2D = $Sounds/Voice

# =====================================
# READY
# =====================================

func _ready() -> void:
	health = max_health

	setup_collisions()
	setup_health_bar()
	setup_animations()
	setup_audio()

	update_facing(1)

	animated_sprite.play("default")

# =====================================
# AUDIO SETUP
# =====================================

func setup_audio() -> void:
	$Sounds.process_mode = Node.PROCESS_MODE_INHERIT

	for audio in [
		movement_audio,
		combat_audio,
		impact_audio,
		voice_audio
	]:
		audio.process_mode = Node.PROCESS_MODE_INHERIT
		audio.max_distance = audio_max_distance
		audio.attenuation = 1.0
		audio.autoplay = false

		if AudioServer.get_bus_index("SFX") != -1:
			audio.bus = "SFX"

		audio.stop()

	movement_audio.max_polyphony = 1
	combat_audio.max_polyphony = 2
	impact_audio.max_polyphony = 2
	voice_audio.max_polyphony = 1


func play_sound(
	audio: AudioStreamPlayer2D,
	sound: AudioStream,
	volume: float,
	pitch_min: float,
	pitch_max: float
) -> void:

	if sound == null:
		return

	if audio.stream != sound:
		audio.stream = sound

	audio.volume_db = volume

	audio.pitch_scale = randf_range(
		pitch_min,
		pitch_max
	)

	audio.play()

# =====================================
# FOOTSTEPS
# =====================================

func play_footsteps(delta: float) -> void:
	if not is_on_floor():
		stop_footsteps()
		return

	if absf(get_real_velocity().x) < 5.0:
		stop_footsteps()
		return

	footstep_timer -= delta

	if footstep_timer <= 0.0:
		if not movement_audio.playing:
			play_sound(
				movement_audio,
				footstep_sound,
				footstep_volume,
				footstep_pitch_min,
				footstep_pitch_max
			)

			footstep_timer = footstep_interval


func stop_footsteps() -> void:
	movement_audio.stop()
	footstep_timer = 0.0

# =====================================
# COLLISIONS
# =====================================

func setup_collisions() -> void:

	# Physical body collision.
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(1, true)

	motion_mode = CharacterBody2D.MOTION_MODE_GROUNDED
	up_direction = Vector2.UP
	floor_snap_length = 4.0

	# Enemy hurtbox.
	hurtbox.collision_layer = 0
	hurtbox.set_collision_layer_value(2, true)

	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.monitorable = true

	# Enemy attack hitbox.
	attack_hitbox.collision_layer = 0
	attack_hitbox.set_collision_layer_value(5, true)

	attack_hitbox.collision_mask = 0
	attack_hitbox.set_collision_mask_value(3, true)

	attack_hitbox.monitoring = true
	attack_hitbox.monitorable = false

	# Wall and ground detection.
	for ray in [
		ray_right,
		ray_left,
		ground_right,
		ground_left
	]:
		ray.enabled = true

		ray.collision_mask = 0
		ray.set_collision_mask_value(1, true)

		ray.collide_with_bodies = true
		ray.collide_with_areas = false

		ray.add_exception(self)

# =====================================
# HEALTH BAR
# =====================================

func setup_health_bar() -> void:
	health_bar.min_value = 0
	health_bar.max_value = max_health
	health_bar.value = health
	health_bar.step = 1.0

	health_bar.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)

	health_bar.fill_mode = (
		TextureProgressBar.FILL_LEFT_TO_RIGHT
	)

	health_bar.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	health_bar.z_index = 5
	health_bar.hide()

# =====================================
# ANIMATIONS
# =====================================

func setup_animations() -> void:

	for animation in [
		"attack1",
		"attack2",
		"hurt",
		"dead"
	]:
		if animated_sprite.sprite_frames.has_animation(animation):
			animated_sprite.sprite_frames.set_animation_loop(
				animation,
				false
			)

	if not animated_sprite.animation_finished.is_connected(
		_on_animation_finished
	):
		animated_sprite.animation_finished.connect(
			_on_animation_finished
		)

# =====================================
# MAIN PHYSICS PROCESS
# =====================================

func _physics_process(delta: float) -> void:

	apply_gravity(delta)

	# Dead skeletons still fall to the ground.
	if is_dead:
		velocity.x = 0.0
		move_and_slide()
		return

	attack_timer = maxf(
		attack_timer - delta,
		0.0
	)

	jump_timer = maxf(
		jump_timer - delta,
		0.0
	)

	find_player()

	# Knockback and hurt state.
	if is_hurt:
		hurt_timer -= delta

		velocity.x = move_toward(
			velocity.x,
			0.0,
			knockback_friction * delta
		)

		move_and_slide()

		if hurt_timer <= 0.0:
			is_hurt = false
			velocity.x = 0.0

		return

	# Continue applying gravity during attacks.
	if is_attacking:
		velocity.x = 0.0

		move_and_slide()
		process_attack()

		return

	update_detection()

	velocity.x = 0.0

	if is_chasing and is_instance_valid(player):
		chase_player()
	else:
		patrol()

	move_and_slide()

	update_movement_animation(delta)

# =====================================
# GRAVITY
# =====================================

func apply_gravity(delta: float) -> void:

	if not is_on_floor():
		velocity.y = minf(
			velocity.y + gravity * delta,
			max_fall_speed
		)

	elif velocity.y > 0.0:
		velocity.y = 0.0

# =====================================
# PLAYER DETECTION
# =====================================

func find_player() -> void:

	if is_instance_valid(player):
		if player.is_in_group("player"):
			return

	player = get_tree().get_first_node_in_group(
		"player"
	) as Node2D


func update_detection() -> void:

	if not is_instance_valid(player):
		is_chasing = false
		return

	var distance: float = global_position.distance_to(
		player.global_position
	)

	if is_chasing:
		if distance > lose_range:
			is_chasing = false
	else:
		if distance <= detection_range:
			is_chasing = true

# =====================================
# MOVEMENT CHECKS
# =====================================

func wall_ahead(move_direction: int) -> bool:

	var wall_ray: RayCast2D

	if move_direction > 0:
		wall_ray = ray_right
	else:
		wall_ray = ray_left

	wall_ray.force_raycast_update()

	return wall_ray.is_colliding()


func ground_ahead(move_direction: int) -> bool:

	var ground_ray: RayCast2D

	if move_direction > 0:
		ground_ray = ground_right
	else:
		ground_ray = ground_left

	ground_ray.force_raycast_update()

	return ground_ray.is_colliding()


func can_move(move_direction: int) -> bool:

	if wall_ahead(move_direction):
		return false

	if use_ledge_detection and is_on_floor():
		if not ground_ahead(move_direction):
			return false

	return true


func update_facing(new_direction: int) -> void:

	direction = new_direction

	animated_sprite.flip_h = direction == -1

	attack_hitbox.position.x = (
		attack_offset * direction
	)

# =====================================
# JUMPING
# =====================================

func try_jump() -> bool:

	if not can_jump:
		return false

	if not is_on_floor():
		return false

	if jump_timer > 0.0:
		return false

	velocity.y = jump_velocity
	jump_timer = jump_cooldown

	return true

# =====================================
# PATROL
# =====================================

func patrol() -> void:

	# Maintain movement while falling.
	if not is_on_floor():
		velocity.x = direction * patrol_speed
		return

	if not can_move(direction):
		update_facing(-direction)

	if not can_move(direction):
		velocity.x = 0.0
		return

	velocity.x = direction * patrol_speed

# =====================================
# CHASE
# =====================================

func chase_player() -> void:

	if not is_instance_valid(player):
		return

	var difference: Vector2 = (
		player.global_position - global_position
	)

	if difference.x > 1.0:
		update_facing(1)

	elif difference.x < -1.0:
		update_facing(-1)

	# Attack only when close enough and grounded.
	if difference.length() <= attack_range:
		velocity.x = 0.0

		if attack_timer <= 0.0 and is_on_floor():
			start_attack()

		return

	# Continue moving during a jump or fall.
	if not is_on_floor():
		velocity.x = direction * chase_speed
		return

	# Jump over obstacles while chasing.
	if wall_ahead(direction):

		if try_jump():
			velocity.x = direction * chase_speed
		else:
			velocity.x = 0.0

		return

	# Avoid falling off ledges when enabled.
	if use_ledge_detection:
		if not ground_ahead(direction):
			velocity.x = 0.0
			return

	velocity.x = direction * chase_speed

# =====================================
# MOVEMENT ANIMATIONS
# =====================================

func update_movement_animation(delta: float) -> void:

	if is_attacking or is_hurt or is_dead:
		return

	if not is_on_floor():
		stop_footsteps()

		if animated_sprite.sprite_frames.has_animation("jump"):
			animated_sprite.play("jump")
		else:
			animated_sprite.play("walk")

		return

	if absf(get_real_velocity().x) > 5.0:
		animated_sprite.play("walk")
		play_footsteps(delta)

	else:
		stop_footsteps()
		animated_sprite.play("default")

# =====================================
# ATTACK
# =====================================

func start_attack() -> void:

	if is_dead or is_attacking:
		return

	stop_footsteps()

	velocity.x = 0.0
	attack_has_hit = false

	if randi_range(1, 2) == 1:
		current_attack = "attack1"
		current_damage = attack1_damage
	else:
		current_attack = "attack2"
		current_damage = attack2_damage

	if not animated_sprite.sprite_frames.has_animation(
		current_attack
	):
		attack_timer = attack_cooldown
		return

	if animated_sprite.sprite_frames.get_frame_count(
		current_attack
	) <= 0:
		attack_timer = attack_cooldown
		return

	if animated_sprite.sprite_frames.get_animation_speed(
		current_attack
	) <= 0.0:
		attack_timer = attack_cooldown
		return

	is_attacking = true

	animated_sprite.stop()
	animated_sprite.play(current_attack)

	if current_attack == "attack1":
		play_sound(
			combat_audio,
			attack1_sound,
			swing_volume,
			swing_pitch_min,
			swing_pitch_max
		)
	else:
		play_sound(
			combat_audio,
			attack2_sound,
			swing_volume,
			swing_pitch_min,
			swing_pitch_max
		)


func process_attack() -> void:

	var frame_count: int = (
		animated_sprite.sprite_frames.get_frame_count(
			current_attack
		)
	)

	var hit_frame: int = int(frame_count / 2.0)

	if animated_sprite.frame >= hit_frame:
		check_attack_hit()


func check_attack_hit() -> void:

	if attack_has_hit:
		return

	for body in attack_hitbox.get_overlapping_bodies():

		if not body.is_in_group("player"):
			continue

		if body.has_method("take_damage"):

			attack_has_hit = true

			var previous_health = body.get("health")

			body.take_damage(
				current_damage,
				global_position
			)

			var current_health = body.get("health")

			if (
				previous_health != null
				and current_health != null
				and current_health < previous_health
				and not body.get("is_blocking")
			):
				play_sound(
					impact_audio,
					impact_sound,
					impact_volume,
					impact_pitch_min,
					impact_pitch_max
				)

			break

# =====================================
# RECEIVE DAMAGE
# =====================================

func take_damage(
	amount: int,
	attacker_position: Vector2
) -> void:

	if is_dead or amount <= 0:
		return

	health = maxi(
		health - amount,
		0
	)

	health_bar.value = health
	health_bar.show()

	if health <= 0:
		die()
		return

	stop_footsteps()
	combat_audio.stop()

	play_sound(
		voice_audio,
		hurt_sound,
		hurt_volume,
		voice_pitch_min,
		voice_pitch_max
	)

	is_chasing = true
	is_attacking = false
	is_hurt = true

	hurt_timer = hurt_duration
	attack_timer = attack_cooldown

	var knockback_direction: int = int(
		signf(
			global_position.x - attacker_position.x
		)
	)

	if knockback_direction == 0:
		knockback_direction = -direction

	# Physical knockback instead of teleportation.
	velocity.x = (
		knockback_direction * knockback_strength
	)

	animated_sprite.stop()

	if animated_sprite.sprite_frames.has_animation("hurt"):
		animated_sprite.play("hurt")
	else:
		animated_sprite.play("default")

# =====================================
# DEATH
# =====================================

func die() -> void:

	if is_dead:
		return

	is_dead = true
	is_attacking = false
	is_hurt = false
	is_chasing = false

	velocity.x = 0.0

	health_bar.hide()

	stop_footsteps()

	combat_audio.stop()
	impact_audio.stop()
	voice_audio.stop()

	hurtbox.set_deferred(
		"monitorable",
		false
	)

	attack_hitbox.set_deferred(
		"monitoring",
		false
	)

	GameManager.enemy_killed(score_reward)

	play_sound(
		voice_audio,
		death_sound,
		death_volume,
		voice_pitch_min,
		voice_pitch_max
	)

	animated_sprite.stop()

	if animated_sprite.sprite_frames.has_animation("dead"):

		if animated_sprite.sprite_frames.get_frame_count("dead") > 0:

			if animated_sprite.sprite_frames.get_animation_speed("dead") > 0.0:

				animated_sprite.play("dead")

				await animated_sprite.animation_finished

	await get_tree().create_timer(1.0, false).timeout

	if voice_audio.playing:
		await voice_audio.finished

	queue_free()

# =====================================
# ANIMATION FINISHED
# =====================================

func _on_animation_finished() -> void:

	if is_dead:
		return

	if is_attacking:

		check_attack_hit()

		is_attacking = false
		attack_timer = attack_cooldown

		animated_sprite.play("default")
