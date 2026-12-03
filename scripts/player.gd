extends CharacterBody2D

const SPEED = 130.0
const JUMP_VELOCITY = -300.0

@export_group("Health")
@export var max_health: int = 100
@export var invincibility_duration: float = 0.8
@export var knockback_strength: float = 150.0
@export var hurt_duration: float = 0.2
@export var low_health_threshold: float = 0.25

@export_group("Mana")
@export var max_mana: float = 100.0
@export var mana_regeneration: float = 5.0
@export var special_mana_cost: float = 35.0

@export_group("Combat")
@export var attack_offset: float = 18.0
@export var damage_delay: float = 0.2
@export var special_damage_delay: float = 0.5
@export var special_recovery_iframes: float = 0.3

const ATTACK_DAMAGE = {
	"attack1": 20,
	"attack2": 30,
	"attack3": 50,
	"attack_two": 75,
	"specialattack": 75
}

@export_group("Rolling")
@export var roll_speed: float = 250.0
@export var roll_duration: float = 0.35
@export var roll_iframe_duration: float = 0.25
@export var roll_cooldown: float = 0.6

@export_group("Blocking")
@export_range(0.0, 1.0)
var block_damage_reduction: float = 0.8

@export_group("Screen Shake")
@export var enemy_hit_shake: float = 1.5
@export var player_damage_shake: float = 4.0
@export var block_shake: float = 1.0
@export var special_attack_shake: float = 5.0

# =====================================
# AUDIO SETTINGS
# =====================================

@export_group("Audio Settings")
@export var footsteps_enabled: bool = true
@export var footstep_interval: float = 0.28
@export var random_pitch_min: float = 0.95
@export var random_pitch_max: float = 1.05

@export_group("Audio Volume")
@export var footstep_volume: float = -12.0
@export var jump_volume: float = -8.0
@export var landing_volume: float = -10.0
@export var roll_volume: float = -8.0

@export var attack1_volume: float = -5.0
@export var attack2_volume: float = -5.0
@export var attack3_volume: float = -5.0

@export var special_volume: float = -3.0
@export var impact_volume: float = -3.0
@export var block_volume: float = 2.0

@export var hurt_volume: float = -6.0
@export var death_volume: float = -6.0
@export var heartbeat_volume: float = -3.0

# =====================================
# SOUND FILES
# =====================================

@export_group("Sound Effects")

@export var footstep_sound: AudioStream = preload(
	"res://audio/player/footsteps.mp3"
)

@export var jump_sound: AudioStream = preload(
	"res://audio/player/jump.mp3"
)

@export var landing_sound: AudioStream = preload(
	"res://audio/player/landonground.mp3"
)

@export var roll_sound: AudioStream = preload(
	"res://audio/player/roll.mp3"
)

@export var attack1_sound: AudioStream = preload(
	"res://audio/player/swordswing.mp3"
)

@export var attack2_sound: AudioStream = preload(
	"res://audio/player/swordswing2.mp3"
)

@export var attack3_sound: AudioStream = preload(
	"res://audio/player/swordswing3.mp3"
)

@export var special_sound: AudioStream = preload(
	"res://audio/player/specialattack.mp3"
)

@export var impact_sound: AudioStream = preload(
	"res://audio/player/swordimpact.mp3"
)

@export var block_sound: AudioStream = preload(
	"res://audio/player/block.mp3"
)

@export var hurt_sound: AudioStream = preload(
	"res://audio/player/hurt.mp3"
)

@export var death_sound: AudioStream = preload(
	"res://audio/player/death.mp3"
)

@export var heartbeat_sound: AudioStream = preload(
	"res://audio/player/lowhealth.mp3"
)

# =====================================
# PLAYER VARIABLES
# =====================================

var health: int
var mana: float

var facing_direction: int = 1

var isAttacking: bool = false
var is_hurt: bool = false
var is_dead: bool = false
var is_invincible: bool = false
var is_rolling: bool = false
var is_blocking: bool = false

var special_freezing: bool = false
var special_invincible: bool = false

var special_iframe_timer: float = 0.0
var cinematic_elapsed: float = 0.0

var previous_process_mode: int
var previous_pause_state: bool = false

var invincibility_timer: float = 0.0
var hurt_timer: float = 0.0

var roll_timer: float = 0.0
var roll_iframe_timer: float = 0.0
var roll_cooldown_timer: float = 0.0
var roll_direction: int = 1

var attack_elapsed: float = 0.0
var attack_animation_done: bool = false
var attack_damage_sent: bool = false

var combo_step: int = 0
var combo_queued: bool = false

var hit_targets: Array[Node] = []

var roll_animation: String = "Roll"
var special_animation: String = "attack_two"

var footstep_timer: float = 0.0
var was_on_floor: bool = false
var landing_initialized: bool = false

# =====================================
# NODES
# =====================================

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

@onready var attack_hitbox: Area2D = $AttackHitbox

@onready var health_bar: TextureProgressBar = $HUD/HealthBar
@onready var mana_bar: TextureProgressBar = $HUD/ManaBar

@onready var special_overlay: ColorRect = $HUD/SpecialOverlay

@onready var low_health_overlay: ColorRect = (
	get_node_or_null("HUD/LowHealthOverlay") as ColorRect
)

@onready var movement_audio: AudioStreamPlayer2D = $Sounds/Movement
@onready var combat_audio: AudioStreamPlayer2D = $Sounds/Combat
@onready var impact_audio: AudioStreamPlayer2D = $Sounds/Impact
@onready var voice_audio: AudioStreamPlayer2D = $Sounds/Voice
@onready var heartbeat_audio: AudioStreamPlayer = $Sounds/Heartbeat

var low_health_material: ShaderMaterial
var special_material: ShaderMaterial

# =====================================
# INITIAL SETUP
# =====================================

func _ready() -> void:

	add_to_group("player")

	health = max_health
	mana = max_mana

	setup_texture_bars()
	setup_overlays()
	setup_collisions()
	setup_animations()
	setup_audio()

	update_facing(1)
	update_health_hud()
	update_mana_hud()

# =====================================
# AUDIO SETUP
# =====================================

func setup_audio() -> void:

	movement_audio.volume_db = footstep_volume
	combat_audio.volume_db = attack1_volume
	impact_audio.volume_db = impact_volume
	voice_audio.volume_db = hurt_volume
	heartbeat_audio.volume_db = heartbeat_volume

	movement_audio.max_polyphony = 2
	combat_audio.max_polyphony = 3
	impact_audio.max_polyphony = 4
	voice_audio.max_polyphony = 2
	heartbeat_audio.max_polyphony = 1

	for audio in [
		movement_audio,
		combat_audio,
		impact_audio,
		voice_audio,
		heartbeat_audio
	]:

		audio.process_mode = Node.PROCESS_MODE_INHERIT

		if AudioServer.get_bus_index("SFX") != -1:

			audio.bus = "SFX"

		audio.stop()

	heartbeat_audio.stream = heartbeat_sound

	if heartbeat_sound is AudioStreamMP3:

		var looping_heartbeat = (
			heartbeat_sound.duplicate() as AudioStreamMP3
		)

		looping_heartbeat.loop = true

		heartbeat_audio.stream = looping_heartbeat

# =====================================
# PLAY SOUND
# =====================================

func play_sound(
	audio: AudioStreamPlayer2D,
	sound: AudioStream,
	volume: float,
	randomize_pitch: bool = true
) -> void:

	if sound == null:
		return

	if audio.stream != sound:

		audio.stream = sound

	audio.volume_db = volume

	if randomize_pitch:

		audio.pitch_scale = randf_range(
			random_pitch_min,
			random_pitch_max
		)

	else:

		audio.pitch_scale = 1.0

	audio.play()

# =====================================
# FOOTSTEPS AND LANDING
# =====================================

func update_movement_audio(delta: float) -> void:

	if landing_initialized:

		if is_on_floor() and not was_on_floor:

			play_sound(
				movement_audio,
				landing_sound,
				landing_volume
			)

	else:

		landing_initialized = true

	was_on_floor = is_on_floor()

	if not footsteps_enabled:
		return

	if (
		is_on_floor()
		and absf(get_real_velocity().x) > 5.0
		and not isAttacking
		and not is_rolling
		and not is_blocking
		and not is_hurt
		and not is_dead
	):

		footstep_timer -= delta

		if footstep_timer <= 0.0:

			play_sound(
				movement_audio,
				footstep_sound,
				footstep_volume
			)

			footstep_timer = footstep_interval

	else:

		footstep_timer = 0.0

# =====================================
# LOW HEALTH HEARTBEAT
# =====================================

func update_heartbeat() -> void:

	var health_percentage: float = (
		float(health) / float(maxi(max_health, 1))
	)

	heartbeat_audio.volume_db = heartbeat_volume

	if is_dead or health <= 0:

		heartbeat_audio.stop()
		return

	if health_percentage <= low_health_threshold:

		if not heartbeat_audio.playing:

			if heartbeat_audio.stream != null:

				heartbeat_audio.play()

	else:

		if heartbeat_audio.playing:

			heartbeat_audio.stop()

# =====================================
# HEALTH AND MANA BARS
# =====================================

func setup_texture_bars() -> void:

	health_bar.min_value = 0
	health_bar.max_value = max_health
	health_bar.value = health
	health_bar.step = 1.0

	health_bar.fill_mode = (
		TextureProgressBar.FILL_LEFT_TO_RIGHT
	)

	health_bar.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)

	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	mana_bar.min_value = 0
	mana_bar.max_value = max_mana
	mana_bar.value = mana
	mana_bar.step = 0.0

	mana_bar.fill_mode = (
		TextureProgressBar.FILL_LEFT_TO_RIGHT
	)

	mana_bar.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST
	)

	mana_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

# =====================================
# SCREEN OVERLAYS
# =====================================

func setup_overlays() -> void:

	if low_health_overlay != null:

		low_health_overlay.mouse_filter = (
			Control.MOUSE_FILTER_IGNORE
		)

		if low_health_overlay.material is ShaderMaterial:

			low_health_material = (
				low_health_overlay.material.duplicate()
				as ShaderMaterial
			)

			low_health_overlay.material = low_health_material

	special_overlay.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	if special_overlay.material is ShaderMaterial:

		special_material = (
			special_overlay.material.duplicate()
			as ShaderMaterial
		)

		special_overlay.material = special_material

	special_overlay.hide()

# =====================================
# COLLISIONS
# =====================================

func setup_collisions() -> void:

	collision_layer = 0
	set_collision_layer_value(3, true)

	collision_mask = 0
	set_collision_mask_value(1, true)

	attack_hitbox.collision_layer = 0
	attack_hitbox.set_collision_layer_value(4, true)

	attack_hitbox.collision_mask = 0
	attack_hitbox.set_collision_mask_value(2, true)

	attack_hitbox.monitoring = true
	attack_hitbox.monitorable = false

# =====================================
# ANIMATIONS
# =====================================

func setup_animations() -> void:

	if animated_sprite.sprite_frames.has_animation("Roll"):

		roll_animation = "Roll"

	elif animated_sprite.sprite_frames.has_animation("roll"):

		roll_animation = "roll"

	if animated_sprite.sprite_frames.has_animation("attack_two"):

		special_animation = "attack_two"

	elif animated_sprite.sprite_frames.has_animation("specialattack"):

		special_animation = "specialattack"

	for animation in ATTACK_DAMAGE:

		if animated_sprite.sprite_frames.has_animation(animation):

			animated_sprite.sprite_frames.set_animation_loop(
				animation,
				false
			)

	for animation in [
		roll_animation,
		"block",
		"hurt",
		"dead",
		"death"
	]:

		if animated_sprite.sprite_frames.has_animation(animation):

			animated_sprite.sprite_frames.set_animation_loop(
				animation,
				false
			)

	if not animated_sprite.animation_finished.is_connected(
		_on_AnimatedSprite_animation_finished
	):

		animated_sprite.animation_finished.connect(
			_on_AnimatedSprite_animation_finished
		)

# =====================================
# MAIN PHYSICS PROCESS
# =====================================

func _physics_process(delta: float) -> void:

	if is_dead:
		return

	if special_freezing:

		process_special_cinematic(delta)
		return

	if not is_on_floor():

		velocity += get_gravity() * delta

	if not isAttacking:

		mana = minf(
			mana + mana_regeneration * delta,
			max_mana
		)

		update_mana_hud()

	roll_cooldown_timer = maxf(
		roll_cooldown_timer - delta,
		0.0
	)

	update_invincibility(delta)
	update_special_iframes(delta)

	# ROLLING STATE

	if is_rolling:

		process_roll(delta)
		update_movement_audio(delta)
		return

	# HURT STATE

	if is_hurt:

		hurt_timer -= delta

		velocity.x = move_toward(
			velocity.x,
			0.0,
			400.0 * delta
		)

		move_and_slide()

		update_movement_audio(delta)

		if hurt_timer <= 0.0:

			is_hurt = false

		return

	var direction = Input.get_axis(
		"move_left",
		"move_right"
	)

	if not isAttacking:

		if direction > 0:

			update_facing(1)

		elif direction < 0:

			update_facing(-1)

	# ROLL INPUT

	if Input.is_action_just_pressed("Roll"):

		if can_roll():

			start_roll(direction)
			process_roll(delta)
			update_movement_audio(delta)
			return

	# BLOCK INPUT

	if Input.is_action_pressed("block"):

		if not isAttacking and is_on_floor():

			process_block()
			update_movement_audio(delta)
			return

	is_blocking = false

	# NORMAL ATTACK

	if Input.is_action_just_pressed("Attack"):

		if not isAttacking:

			start_attack(1)

		elif combo_step > 0 and combo_step < 3:

			combo_queued = true

	# SPECIAL ATTACK

	if Input.is_action_just_pressed("attack_two"):

		if not isAttacking:

			start_special_attack()

			if special_freezing:
				return

	if isAttacking:

		velocity.x = 0.0

		move_and_slide()

		process_attack(delta)
		update_movement_audio(delta)

		return

	# JUMP

	if Input.is_action_just_pressed("jump") and is_on_floor():

		velocity.y = JUMP_VELOCITY

		play_sound(
			movement_audio,
			jump_sound,
			jump_volume
		)

	# MOVEMENT

	if direction != 0:

		velocity.x = direction * SPEED

	else:

		velocity.x = move_toward(
			velocity.x,
			0.0,
			SPEED
		)

	move_and_slide()

	update_movement_audio(delta)

	# MOVEMENT ANIMATIONS

	if is_on_floor():

		if direction == 0:

			animated_sprite.play("Idle")

		else:

			animated_sprite.play("Run")

	else:

		if velocity.y < 0:

			animated_sprite.play("jumping")

		else:

			animated_sprite.play("fall")

# =====================================
# PLAYER FACING
# =====================================

func update_facing(new_direction: int) -> void:

	facing_direction = new_direction

	animated_sprite.flip_h = facing_direction == -1

	attack_hitbox.position.x = (
		attack_offset * facing_direction
	)

# =====================================
# THREE-HIT COMBO
# =====================================

func start_attack(step: int) -> void:

	isAttacking = true
	is_blocking = false

	combo_step = step
	combo_queued = false

	reset_attack_timing()

	animated_sprite.stop()

	match combo_step:

		1:

			animated_sprite.play("attack1")

			play_sound(
				combat_audio,
				attack1_sound,
				attack1_volume
			)

		2:

			animated_sprite.play("attack2")

			play_sound(
				combat_audio,
				attack2_sound,
				attack2_volume
			)

		3:

			animated_sprite.play("attack3")

			play_sound(
				combat_audio,
				attack3_sound,
				attack3_volume
			)

func reset_attack_timing() -> void:

	attack_elapsed = 0.0
	attack_animation_done = false
	attack_damage_sent = false

	hit_targets.clear()

func process_attack(delta: float) -> void:

	attack_elapsed += delta

	if attack_elapsed >= damage_delay:

		if not attack_damage_sent:

			attack_damage_sent = true

			check_attack_hit()

	if attack_animation_done and attack_damage_sent:

		finish_current_attack()

func finish_current_attack() -> void:

	if combo_queued and combo_step > 0 and combo_step < 3:

		start_attack(combo_step + 1)
		return

	cancel_attack()

func cancel_attack() -> void:

	isAttacking = false
	combo_step = 0
	combo_queued = false

	reset_attack_timing()

# =====================================
# SPECIAL ATTACK
# =====================================

func start_special_attack() -> void:

	if mana < special_mana_cost:

		print("NOT ENOUGH MANA!")
		return

	if not animated_sprite.sprite_frames.has_animation(
		special_animation
	):

		print("Special animation missing!")
		return

	if animated_sprite.sprite_frames.get_frame_count(
		special_animation
	) <= 0:
		return

	if animated_sprite.sprite_frames.get_animation_speed(
		special_animation
	) <= 0.0:
		return

	mana -= special_mana_cost

	update_mana_hud()

	isAttacking = true
	is_blocking = false

	combo_step = 0
	combo_queued = false

	reset_attack_timing()

	velocity.x = 0.0

	special_invincible = true
	special_iframe_timer = 0.0

	special_freezing = true
	cinematic_elapsed = 0.0

	previous_process_mode = process_mode
	previous_pause_state = get_tree().paused

	process_mode = Node.PROCESS_MODE_ALWAYS

	update_special_spotlight()

	special_overlay.show()

	get_tree().paused = true

	animated_sprite.stop()
	animated_sprite.play(special_animation)

	# SPECIAL ATTACK SOUND

	if special_sound != null:

		play_sound(
			combat_audio,
			special_sound,
			special_volume,
			false
		)

	else:

		play_sound(
			combat_audio,
			attack3_sound,
			special_volume,
			false
		)

	print("TIME STOP ACTIVATED!")

func process_special_cinematic(delta: float) -> void:

	cinematic_elapsed += delta

	update_special_spotlight()

	if cinematic_elapsed >= special_damage_delay:

		if not attack_damage_sent:

			attack_damage_sent = true

			check_attack_hit()

func update_special_spotlight() -> void:

	if special_material == null:
		return

	var viewport_size = get_viewport_rect().size

	if viewport_size.x <= 0 or viewport_size.y <= 0:
		return

	var screen_position = (
		animated_sprite.get_global_transform_with_canvas().origin
	)

	var player_uv = screen_position / viewport_size

	special_material.set_shader_parameter(
		"player_uv",
		player_uv
	)

func release_special_attack() -> void:

	if not special_freezing:
		return

	if not attack_damage_sent:

		attack_damage_sent = true

		check_attack_hit()

	special_freezing = false
	special_overlay.hide()

	get_tree().paused = previous_pause_state

	process_mode = previous_process_mode

	special_invincible = true

	special_iframe_timer = special_recovery_iframes

	screen_shake(
		special_attack_shake,
		0.25
	)

	cancel_attack()

	print("TIME RESUMED!")

func update_special_iframes(delta: float) -> void:

	if not special_invincible:
		return

	if special_freezing:
		return

	special_iframe_timer -= delta

	if special_iframe_timer <= 0.0:

		special_invincible = false
		special_iframe_timer = 0.0

# =====================================
# DEAL DAMAGE TO ENEMIES
# =====================================

func check_attack_hit() -> void:

	var animation_name = str(animated_sprite.animation)

	if not ATTACK_DAMAGE.has(animation_name):
		return

	var hit_enemy: bool = false

	for area in attack_hitbox.get_overlapping_areas():

		var enemy = area.get_parent()

		if not is_instance_valid(enemy):
			continue

		if enemy in hit_targets:
			continue

		if enemy.has_method("take_damage"):

			hit_targets.append(enemy)

			enemy.take_damage(
				ATTACK_DAMAGE[animation_name],
				global_position
			)

			hit_enemy = true

			if special_freezing:
				continue

			match animation_name:

				"attack1":

					screen_shake(
						enemy_hit_shake,
						0.10
					)

				"attack2":

					screen_shake(
						enemy_hit_shake * 1.2,
						0.12
					)

				"attack3":

					screen_shake(
						enemy_hit_shake * 1.5,
						0.15
					)

				"attack_two", "specialattack":

					screen_shake(
						enemy_hit_shake * 2.0,
						0.20
					)

	if hit_enemy:

		play_sound(
			impact_audio,
			impact_sound,
			impact_volume
		)

# =====================================
# ROLLING
# =====================================

func can_roll() -> bool:

	return (
		not is_dead
		and not is_hurt
		and not is_rolling
		and not special_freezing
		and roll_cooldown_timer <= 0.0
		and is_on_floor()
	)

func start_roll(input_direction: float) -> void:

	cancel_attack()

	is_blocking = false
	is_rolling = true

	roll_timer = roll_duration

	roll_iframe_timer = minf(
		roll_iframe_duration,
		roll_duration
	)

	if input_direction != 0:

		roll_direction = int(sign(input_direction))

	else:

		roll_direction = facing_direction

	update_facing(roll_direction)

	velocity.x = roll_direction * roll_speed

	play_sound(
		movement_audio,
		roll_sound,
		roll_volume
	)

	animated_sprite.stop()

	if animated_sprite.sprite_frames.has_animation(
		roll_animation
	):

		var frame_count = (
			animated_sprite.sprite_frames.get_frame_count(
				roll_animation
			)
		)

		var animation_fps = (
			animated_sprite.sprite_frames.get_animation_speed(
				roll_animation
			)
		)

		var playback_speed: float = 1.0

		if animation_fps > 0.0 and roll_duration > 0.0:

			var animation_duration: float = 0.0

			for frame in range(frame_count):

				animation_duration += (
					animated_sprite.sprite_frames.get_frame_duration(
						roll_animation,
						frame
					) / animation_fps
				)

			playback_speed = (
				animation_duration / roll_duration
			)

		animated_sprite.play(
			roll_animation,
			playback_speed
		)

func process_roll(delta: float) -> void:

	velocity.x = roll_direction * roll_speed

	move_and_slide()

	roll_timer -= delta

	roll_iframe_timer = maxf(
		roll_iframe_timer - delta,
		0.0
	)

	if roll_timer <= 0.0:

		end_roll()

func end_roll() -> void:

	is_rolling = false

	roll_timer = 0.0
	roll_iframe_timer = 0.0

	roll_cooldown_timer = roll_cooldown

	velocity.x = 0.0

# =====================================
# BLOCKING
# =====================================

func process_block() -> void:

	if not is_blocking:

		is_blocking = true

		animated_sprite.stop()

		if animated_sprite.sprite_frames.has_animation("block"):

			animated_sprite.play("block")

	velocity.x = 0.0

	move_and_slide()

	if not is_on_floor():

		is_blocking = false

func is_attack_from_front(
	attacker_position: Vector2
) -> bool:

	var attacker_direction = (
		attacker_position.x - global_position.x
	)

	return attacker_direction * facing_direction >= 0.0

func receive_blocked_damage(amount: int) -> void:

	var reduced_damage: int = maxi(
		0,
		int(round(
			amount * (1.0 - block_damage_reduction)
		))
	)

	health = maxi(
		health - reduced_damage,
		0
	)

	update_health_hud()

	# LOUDER BLOCK SOUND

	play_sound(
		impact_audio,
		block_sound,
		block_volume
	)

	screen_shake(
		block_shake,
		0.10
	)

	print("BLOCKED! Damage: ", reduced_damage)

	if health <= 0:

		die()

# =====================================
# INVINCIBILITY
# =====================================

func update_invincibility(delta: float) -> void:

	if not is_invincible:
		return

	invincibility_timer -= delta

	if invincibility_timer <= 0.0:

		is_invincible = false

		animated_sprite.modulate = Color.WHITE

	else:

		if int(invincibility_timer * 15.0) % 2 == 0:

			animated_sprite.modulate = Color(
				1.0, 1.0, 1.0, 0.4
			)

		else:

			animated_sprite.modulate = Color.WHITE

# =====================================
# RECEIVE DAMAGE
# =====================================

func take_damage(
	amount: int,
	attacker_position: Vector2
) -> void:

	if is_dead or amount <= 0:
		return

	if special_invincible:

		print("SPECIAL ATTACK INVINCIBILITY!")
		return

	if is_rolling and roll_iframe_timer > 0.0:

		print("DODGED!")
		return

	if is_invincible:
		return

	if is_blocking and is_attack_from_front(attacker_position):

		receive_blocked_damage(amount)
		return

	if is_rolling:

		end_roll()

	is_blocking = false

	health = maxi(
		health - amount,
		0
	)

	update_health_hud()

	screen_shake(
		player_damage_shake,
		0.20
	)

	print("Player HP: ", health)

	if health <= 0:

		die()
		return

	play_sound(
		voice_audio,
		hurt_sound,
		hurt_volume
	)

	cancel_attack()

	is_invincible = true
	invincibility_timer = invincibility_duration

	is_hurt = true
	hurt_timer = hurt_duration

	var knockback_direction: float = signf(
		global_position.x - attacker_position.x
	)

	if knockback_direction == 0.0:

		knockback_direction = -facing_direction

	velocity.x = (
		knockback_direction * knockback_strength
	)

	velocity.y = -100.0

	animated_sprite.stop()

	if animated_sprite.sprite_frames.has_animation("hurt"):

		animated_sprite.play("hurt")

	else:

		animated_sprite.play("Idle")

# =====================================
# UPDATE HEALTH HUD
# =====================================

func update_health_hud() -> void:

	health_bar.value = health

	var health_percentage = (
		float(health) / float(maxi(max_health, 1))
	)

	var intensity: float = 0.0

	if health_percentage <= low_health_threshold:

		intensity = lerpf(
			0.25,
			0.85,
			1.0 - health_percentage / maxf(
				low_health_threshold,
				0.01
			)
		)

	if low_health_material != null:

		low_health_material.set_shader_parameter(
			"intensity",
			intensity
		)

	if low_health_overlay != null:

		low_health_overlay.visible = (
			intensity > 0.0
			and low_health_material != null
		)

	update_heartbeat()

func heal(amount: int) -> void:

	if is_dead or amount <= 0:
		return

	health = mini(
		health + amount,
		max_health
	)

	update_health_hud()

# =====================================
# MANA
# =====================================

func update_mana_hud() -> void:

	mana_bar.value = mana

func restore_mana(amount: float) -> void:

	if is_dead or amount <= 0:
		return

	mana = minf(
		mana + amount,
		max_mana
	)

	update_mana_hud()

# =====================================
# SCREEN SHAKE
# =====================================

func screen_shake(
	strength: float,
	duration: float
) -> void:

	get_tree().call_group(
		"screen_shake",
		"shake",
		strength,
		duration
	)

# =====================================
# PLAYER DEATH
# =====================================

func die() -> void:

	if is_dead:
		return

	is_dead = true
	health = 0

	update_health_hud()

	if special_freezing:

		special_freezing = false

		get_tree().paused = previous_pause_state

		process_mode = previous_process_mode

	special_overlay.hide()

	is_hurt = false
	is_invincible = false
	is_rolling = false
	is_blocking = false

	special_invincible = false
	special_iframe_timer = 0.0

	cancel_attack()

	roll_timer = 0.0
	roll_iframe_timer = 0.0

	velocity = Vector2.ZERO

	animated_sprite.modulate = Color.WHITE

	movement_audio.stop()
	combat_audio.stop()
	impact_audio.stop()
	voice_audio.stop()
	heartbeat_audio.stop()

	# ALLOW DEATH SOUND TO FINISH
	# EVEN WHEN GAME OVER PAUSES THE GAME

	voice_audio.process_mode = Node.PROCESS_MODE_ALWAYS

	play_sound(
		voice_audio,
		death_sound,
		death_volume,
		false
	)

	attack_hitbox.set_deferred(
		"monitoring",
		false
	)

	if is_in_group("player"):

		remove_from_group("player")

	print("PLAYER DIED!")

	animated_sprite.stop()

	if animated_sprite.sprite_frames.has_animation("dead"):

		animated_sprite.sprite_frames.set_animation_loop(
			"dead",
			false
		)

		animated_sprite.play("dead")

		await animated_sprite.animation_finished

	elif animated_sprite.sprite_frames.has_animation("death"):

		animated_sprite.sprite_frames.set_animation_loop(
			"death",
			false
		)

		animated_sprite.play("death")

		await animated_sprite.animation_finished

	await get_tree().create_timer(0.75).timeout

	GameManager.show_game_over()

# =====================================
# ANIMATION FINISHED
# =====================================

func _on_AnimatedSprite_animation_finished() -> void:

	if is_dead:
		return

	if special_freezing:

		if animated_sprite.animation == special_animation:

			release_special_attack()

		return

	if is_rolling or is_blocking:
		return

	if not isAttacking:
		return

	attack_animation_done = true

	if attack_damage_sent:

		finish_current_attack()
