extends Node2D

# =====================================
# BOSS HEALTH
# =====================================

@export_group("Boss Health")
@export var boss_name: String = "THE ORC WARLORD"
@export var max_health: int = 500
@export var score_reward: int = 1000

# =====================================
# MOVEMENT
# =====================================

@export_group("Movement")
@export var patrol_speed: float = 45.0
@export var chase_speed: float = 100.0
@export var detection_range: float = 160.0
@export var lose_range: float = 280.0
@export var use_ledge_detection: bool = true

# =====================================
# COMBAT
# =====================================

@export_group("Combat")
@export var attack_range: float = 40.0
@export var attack_cooldown: float = 1.5
@export var attack_offset: float = 30.0

@export var attack1_damage: int = 25
@export var attack2_damage: int = 35
@export var special_damage: int = 50

@export var knockback_strength: float = 5.0
@export var hurt_duration: float = 0.25

# =====================================
# BOSS PHASES
# =====================================

@export_group("Boss Phases")
@export var phase2_threshold: float = 0.50
@export var phase3_threshold: float = 0.20

@export var phase2_speed_multiplier: float = 1.25
@export var phase3_speed_multiplier: float = 1.50

@export var phase2_attack_speed: float = 1.20
@export var phase3_attack_speed: float = 1.40

@export var phase2_cooldown_multiplier: float = 0.65
@export var phase3_cooldown_multiplier: float = 0.40

@export var phase1_special_frequency: int = 4
@export var phase2_special_frequency: int = 3
@export var phase3_special_frequency: int = 2

# =====================================
# SCREEN SHAKE
# =====================================

@export_group("Screen Shake")
@export var special_shake_strength: float = 9.0
@export var special_shake_duration: float = 0.4

# =====================================
# HEALTH BAR
# =====================================

@export_group("Health Bar")
@export var show_overhead_health_bar: bool = false

# =====================================
# AUDIO VOLUME
# =====================================

@export_group("Audio Volume")
@export var footstep_volume: float = -6.0
@export var swing_volume: float = -3.0
@export var impact_volume: float = 0.0
@export var special_volume: float = 1.0
@export var hurt_volume: float = -3.0
@export var death_volume: float = 0.0
@export var roar_volume: float = 1.0

# =====================================
# AUDIO PITCH
# =====================================

@export_group("Audio Pitch")

@export var swing_pitch_min: float = 0.85
@export var swing_pitch_max: float = 0.95

@export var impact_pitch_min: float = 0.70
@export var impact_pitch_max: float = 0.80

@export var special_pitch_min: float = 0.90
@export var special_pitch_max: float = 1.00

@export var footstep_pitch_min: float = 0.85
@export var footstep_pitch_max: float = 0.95

@export var voice_pitch_min: float = 0.80
@export var voice_pitch_max: float = 0.90

@export_group("Audio Settings")
@export var footstep_interval: float = 0.45
@export var audio_max_distance: float = 600.0

# =====================================
# SOUND EFFECTS
# =====================================

@export_group("Sound Effects")

@export var attack1_sound: AudioStream = preload(
	"res://audio/boss/bossswing.mp3"
)

@export var attack2_sound: AudioStream = preload(
	"res://audio/boss/bossswing.mp3"
)

@export var impact_sound: AudioStream = preload(
	"res://audio/player/swordimpact.mp3"
)

@export var special_sound: AudioStream = preload(
	"res://audio/boss/explosion.mp3"
)

@export var footstep_sound: AudioStream = preload(
	"res://audio/boss/bossfootstep.mp3"
)

@export var hurt_sound: AudioStream = preload(
	"res://audio/player/hurt.mp3"
)

@export var death_sound: AudioStream = preload(
	"res://audio/boss/bossdeath.mp3"
)

@export var roar_sound: AudioStream = preload(
	"res://audio/boss/roar-8-bit.mp3"
)

# =====================================
# VARIABLES
# =====================================

var health: int
var direction: int = 1
var phase: int = 1

var player: Node2D

var is_dead: bool = false
var is_attacking: bool = false
var is_hurt: bool = false
var is_chasing: bool = false

var boss_hud_active: bool = false
var boss_introduced: bool = false

var attack_timer: float = 0.0
var hurt_timer: float = 0.0
var footstep_timer: float = 0.0

var attack_count: int = 0
var attack_has_hit: bool = false
var special_shake_sent: bool = false

var current_attack: String = "attack1"
var current_damage: int = 25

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

	add_to_group("boss")

	health = max_health

	setup_collisions()
	setup_health_bar()
	setup_animations()
	setup_audio()

	update_facing(1)

	animated_sprite.play("idle")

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

			var interval: float = footstep_interval

			if phase == 2:

				interval *= 0.85

			elif phase == 3:

				interval *= 0.70

			footstep_timer = interval

func stop_footsteps() -> void:

	movement_audio.stop()
	footstep_timer = 0.0

# =====================================
# BOSS ROAR
# =====================================

func play_roar() -> void:

	play_sound(
		voice_audio,
		roar_sound,
		roar_volume,
		voice_pitch_min,
		voice_pitch_max
	)

# =====================================
# COLLISIONS
# =====================================

func setup_collisions() -> void:

	hurtbox.collision_layer = 0
	hurtbox.set_collision_layer_value(2, true)

	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.monitorable = true

	attack_hitbox.collision_layer = 0
	attack_hitbox.set_collision_layer_value(5, true)

	attack_hitbox.collision_mask = 0
	attack_hitbox.set_collision_mask_value(3, true)

	attack_hitbox.monitoring = true
	attack_hitbox.monitorable = false

	for ray in [ray_right, ray_left]:

		ray.enabled = true

		ray.collision_mask = 0
		ray.set_collision_mask_value(1, true)
		ray.set_collision_mask_value(9, true)

		ray.collide_with_bodies = true
		ray.collide_with_areas = false

	for ray in [ground_right, ground_left]:

		ray.enabled = true

		ray.collision_mask = 0
		ray.set_collision_mask_value(1, true)

		ray.collide_with_bodies = true
		ray.collide_with_areas = false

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

func activate_boss_hud() -> void:
	MusicManager.play_boss_music()
	if show_overhead_health_bar:

		health_bar.show()

	if not boss_introduced:

		boss_introduced = true

		GameManager.introduce_boss(boss_name)

		play_roar()

	if not boss_hud_active:

		boss_hud_active = true

		get_tree().call_group(
			"boss_hud",
			"show_boss",
			boss_name,
			max_health,
			health
		)

func update_boss_hud() -> void:

	health_bar.value = health

	if boss_hud_active:

		get_tree().call_group(
			"boss_hud",
			"update_boss_health",
			health
		)

func remove_boss_hud() -> void:

	health_bar.hide()

	get_tree().call_group(
		"boss_hud",
		"hide_boss"
	)

	boss_hud_active = false

# =====================================
# ANIMATIONS
# =====================================

func setup_animations() -> void:

	for animation in [
		"attack1",
		"attack2",
		"special",
		"hurt",
		"death"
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
# MAIN PROCESS
# =====================================

func _physics_process(delta: float) -> void:

	if is_dead:
		return

	attack_timer = maxf(
		attack_timer - delta,
		0.0
	)

	find_player()

	update_phase()
	update_detection()

	# SUPER ARMOR

	if is_attacking:

		process_attack()
		return

	# BOSS CAN ATTACK WHILE HURT

	if is_hurt:

		hurt_timer -= delta

		if is_instance_valid(player):

			var distance: float = global_position.distance_to(
				player.global_position
			)

			if distance <= attack_range:

				if attack_timer <= 0.0:

					is_hurt = false

					face_player()

					start_attack()

					return

		if hurt_timer <= 0.0:

			is_hurt = false

		else:

			return

	if is_chasing and is_instance_valid(player):

		chase_player(delta)

	else:

		patrol(delta)

# =====================================
# BOSS PHASES
# =====================================

func update_phase() -> void:

	var percentage: float = (
		float(health) / float(maxi(max_health, 1))
	)

	var new_phase: int = 1

	if percentage <= phase3_threshold:

		new_phase = 3

	elif percentage <= phase2_threshold:

		new_phase = 2

	if new_phase == phase:
		return

	phase = new_phase

	match phase:

		1:

			animated_sprite.modulate = Color.WHITE

		2:

			animated_sprite.modulate = Color(
				1.0, 0.85, 0.85
			)

			play_roar()

			screen_shake(3.0, 0.2)

			print("BOSS PHASE 2")

		3:

			animated_sprite.modulate = Color(
				1.0, 0.60, 0.60
			)

			is_hurt = false
			hurt_timer = 0.0

			play_roar()

			screen_shake(6.0, 0.35)

			print("BOSS PHASE 3")

func get_chase_speed() -> float:

	match phase:

		2:
			return chase_speed * phase2_speed_multiplier

		3:
			return chase_speed * phase3_speed_multiplier

	return chase_speed

func get_attack_speed() -> float:

	match phase:

		2:
			return phase2_attack_speed

		3:
			return phase3_attack_speed

	return 1.0

func get_attack_cooldown() -> float:

	match phase:

		2:
			return attack_cooldown * phase2_cooldown_multiplier

		3:
			return attack_cooldown * phase3_cooldown_multiplier

	return attack_cooldown

func get_special_frequency() -> int:

	match phase:

		2:
			return maxi(phase2_special_frequency, 1)

		3:
			return maxi(phase3_special_frequency, 1)

	return maxi(phase1_special_frequency, 1)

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

		if boss_hud_active:

			remove_boss_hud()

		return

	var distance: float = global_position.distance_to(
		player.global_position
	)

	if is_chasing:

		if distance > lose_range:

			is_chasing = false

			remove_boss_hud()

	else:

		if distance <= detection_range:

			is_chasing = true

			activate_boss_hud()

# =====================================
# MOVEMENT
# =====================================

func can_move(move_direction: int) -> bool:

	var wall_ray: RayCast2D
	var ground_ray: RayCast2D

	if move_direction > 0:

		wall_ray = ray_right
		ground_ray = ground_right

	else:

		wall_ray = ray_left
		ground_ray = ground_left

	wall_ray.force_raycast_update()

	if wall_ray.is_colliding():

		return false

	if use_ledge_detection:

		ground_ray.force_raycast_update()

		if not ground_ray.is_colliding():

			return false

	return true

func update_facing(new_direction: int) -> void:

	direction = new_direction

	animated_sprite.flip_h = direction == -1

	attack_hitbox.position.x = (
		attack_offset * direction
	)

func face_player() -> void:

	if not is_instance_valid(player):
		return

	var difference: float = (
		player.global_position.x - global_position.x
	)

	if difference > 0.0:

		update_facing(1)

	elif difference < 0.0:

		update_facing(-1)

# =====================================
# PATROL
# =====================================

func patrol(delta: float) -> void:

	if not can_move(direction):

		update_facing(-direction)

	if not can_move(direction):

		stop_footsteps()

		animated_sprite.play("idle")

		return

	global_position.x += (
		direction * patrol_speed * delta
	)

	animated_sprite.play("walk")

	play_footsteps(delta)

# =====================================
# CHASE
# =====================================

func chase_player(delta: float) -> void:

	if not is_instance_valid(player):
		return

	face_player()

	var distance: float = global_position.distance_to(
		player.global_position
	)

	if distance <= attack_range:

		stop_footsteps()

		if attack_timer <= 0.0:

			start_attack()

		else:

			animated_sprite.play("idle")

		return

	if can_move(direction):

		global_position.x += (
			direction * get_chase_speed() * delta
		)

		animated_sprite.play("walk")

		play_footsteps(delta)

	else:

		stop_footsteps()

		animated_sprite.play("idle")

# =====================================
# BOSS ATTACKS
# =====================================

func start_attack() -> void:

	if is_dead or is_attacking:
		return

	stop_footsteps()

	attack_count += 1

	attack_has_hit = false
	special_shake_sent = false

	if attack_count % get_special_frequency() == 0:

		current_attack = "special"
		current_damage = special_damage

	else:

		if randi_range(1, 2) == 1:

			current_attack = "attack1"
			current_damage = attack1_damage

		else:

			current_attack = "attack2"
			current_damage = attack2_damage

	if not animated_sprite.sprite_frames.has_animation(
		current_attack
	):

		attack_timer = get_attack_cooldown()
		return

	if animated_sprite.sprite_frames.get_frame_count(
		current_attack
	) <= 0:

		attack_timer = get_attack_cooldown()
		return

	if animated_sprite.sprite_frames.get_animation_speed(
		current_attack
	) <= 0.0:

		attack_timer = get_attack_cooldown()
		return

	is_attacking = true
	is_hurt = false

	animated_sprite.stop()

	animated_sprite.play(
		current_attack,
		get_attack_speed()
	)

	match current_attack:

		"attack1":

			play_sound(
				combat_audio,
				attack1_sound,
				swing_volume,
				swing_pitch_min,
				swing_pitch_max
			)

		"attack2":

			play_sound(
				combat_audio,
				attack2_sound,
				swing_volume,
				swing_pitch_min,
				swing_pitch_max
			)

		"special":

			pass

# =====================================
# SPECIAL ATTACK EXPLOSION
# =====================================

func trigger_special_explosion() -> void:

	if special_shake_sent:
		return

	special_shake_sent = true

	play_sound(
		combat_audio,
		special_sound,
		special_volume,
		special_pitch_min,
		special_pitch_max
	)

	screen_shake(
		special_shake_strength,
		special_shake_duration
	)

# =====================================
# ATTACK TIMING
# =====================================

func process_attack() -> void:

	var frame_count: int = (
		animated_sprite.sprite_frames.get_frame_count(
			current_attack
		)
	)

	var hit_frame: int = int(frame_count / 2.0)

	if animated_sprite.frame >= hit_frame:

		if current_attack == "special":

			trigger_special_explosion()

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

				if current_attack != "special":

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

	activate_boss_hud()
	update_boss_hud()

	if health <= 0:

		die()
		return

	var previous_phase: int = phase

	update_phase()

	is_chasing = true

	# DO NOT INTERRUPT THE BOSS ROAR

	if previous_phase == phase:

		if not voice_audio.playing or voice_audio.stream != roar_sound:

			play_sound(
				voice_audio,
				hurt_sound,
				hurt_volume,
				voice_pitch_min,
				voice_pitch_max
			)

	# SUPER ARMOR

	if is_attacking:
		return

	# PHASE 3 STUN IMMUNITY

	if phase == 3:
		return

	stop_footsteps()

	is_hurt = true

	var current_knockback: float = knockback_strength

	if phase == 2:

		hurt_timer = 0.10
		current_knockback = 2.0

	else:

		hurt_timer = hurt_duration

	var knockback_direction: int = int(
		signf(
			global_position.x - attacker_position.x
		)
	)

	if knockback_direction == 0:

		knockback_direction = -direction

	if can_move(knockback_direction):

		global_position.x += (
			knockback_direction * current_knockback
		)

	animated_sprite.stop()

	if animated_sprite.sprite_frames.has_animation("hurt"):

		animated_sprite.play("hurt")

	else:

		animated_sprite.play("idle")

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
# BOSS DEATH
# =====================================

func die() -> void:

	if is_dead:
		return

	is_dead = true
	is_attacking = false
	is_hurt = false
	is_chasing = false

	stop_footsteps()

	combat_audio.stop()
	impact_audio.stop()
	voice_audio.stop()

	remove_boss_hud()

	hurtbox.set_deferred(
		"monitorable",
		false
	)

	attack_hitbox.set_deferred(
		"monitoring",
		false
	)

	GameManager.enemy_killed(score_reward)
	MusicManager.play_victory_music()

	animated_sprite.modulate = Color.WHITE

	screen_shake(7.0, 0.5)

	play_sound(
		voice_audio,
		death_sound,
		death_volume,
		voice_pitch_min,
		voice_pitch_max
	)

	animated_sprite.stop()

	if animated_sprite.sprite_frames.has_animation("death"):

		if animated_sprite.sprite_frames.get_frame_count("death") > 0:

			if animated_sprite.sprite_frames.get_animation_speed("death") > 0.0:

				animated_sprite.play("death")

				await animated_sprite.animation_finished

	await get_tree().create_timer(3.0, false).timeout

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

		if current_attack == "special":

			trigger_special_explosion()

		check_attack_hit()

		is_attacking = false

		attack_timer = get_attack_cooldown()

		animated_sprite.play("idle")
