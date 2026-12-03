
extends Area2D

# =====================================
# COIN SETTINGS
# =====================================

@export_group("Coin Settings")

@export var coin_amount: int = 1

# =====================================
# AUDIO SETTINGS
# =====================================

@export_group("Coin Audio")

@export var coin_sound: AudioStream = preload(
	"res://audio/environment/coin.wav"
)

@export var coin_volume: float = -3.0

@export var pitch_min: float = 0.95
@export var pitch_max: float = 1.15

@export var audio_max_distance: float = 400.0

# =====================================
# VARIABLES
# =====================================

var collected: bool = false

# =====================================
# NODES
# =====================================

@onready var coin_audio: AudioStreamPlayer2D = $CoinSound

# =====================================
# READY
# =====================================

func _ready() -> void:

	setup_collisions()
	setup_audio()

	if not body_entered.is_connected(
		_on_body_entered
	):

		body_entered.connect(
			_on_body_entered
		)

# =====================================
# COLLISIONS
# =====================================

func setup_collisions() -> void:

	collision_layer = 0

	set_collision_layer_value(6, true)

	collision_mask = 0

	set_collision_mask_value(3, true)

	monitoring = true
	monitorable = false

# =====================================
# AUDIO
# =====================================

func setup_audio() -> void:

	coin_audio.stream = coin_sound

	coin_audio.volume_db = coin_volume

	coin_audio.max_distance = audio_max_distance

	coin_audio.autoplay = false
	coin_audio.max_polyphony = 1

	if AudioServer.get_bus_index("SFX") != -1:

		coin_audio.bus = "SFX"

# =====================================
# COLLECT COIN
# =====================================

func _on_body_entered(body: Node2D) -> void:

	if collected:
		return

	if GameManager.game_ended:
		return

	if not body.is_in_group("player"):
		return

	collected = true

	# Disable further collection.

	set_deferred("monitoring", false)

	$CollisionShape2D.set_deferred(
		"disabled",
		true
	)

	# Hide the coin immediately.

	hide()

	# Add coin, score and mana.

	GameManager.add_coin(coin_amount)

	# Play collection sound.

	if coin_audio.stream != null:

		coin_audio.pitch_scale = randf_range(
			pitch_min,
			pitch_max
		)

		coin_audio.play()

		await coin_audio.finished

	# Delete after sound finishes.

	queue_free()
