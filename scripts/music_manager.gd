
extends Node

# =====================================
# MUSIC FILES
# =====================================

@export_group("Music Files")

@export var background_music: AudioStream = preload(
	"res://audio/music/background.mp3"
)

@export var boss_music: AudioStream = preload(
	"res://audio/music/bossmusic.mp3"
)

@export var gameover_music: AudioStream = preload(
	"res://audio/music/gameover.mp3"
)

@export var victory_music: AudioStream = preload(
	"res://audio/music/victory.mp3"
)

# =====================================
# VOLUME
# =====================================

@export_group("Music Volume")

@export var background_volume: float = -15.0
@export var boss_volume: float = -10.0
@export var victory_volume: float = -6.0
@export var gameover_volume: float = -8.0

@export_group("Transitions")

@export var fade_duration: float = 1.5

# =====================================
# NODES
# =====================================

@onready var background: AudioStreamPlayer = $Background
@onready var boss: AudioStreamPlayer = $BossMusic
@onready var jingle: AudioStreamPlayer = $Jingle

# =====================================
# VARIABLES
# =====================================

var current_music: String = ""
var music_tween: Tween
var game_ended: bool = false

# =====================================
# READY
# =====================================

func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	setup_audio()

	GameManager.boss_entered.connect(
		_on_boss_entered
	)

	GameManager.game_over.connect(
		play_gameover_music
	)

	jingle.finished.connect(
		_on_jingle_finished
	)

	play_background_music()

# =====================================
# AUDIO SETUP
# =====================================

func setup_audio() -> void:

	for audio in [background, boss, jingle]:

		audio.process_mode = Node.PROCESS_MODE_ALWAYS
		audio.autoplay = false
		audio.max_polyphony = 1
		audio.pitch_scale = 1.0

		if AudioServer.get_bus_index("Music") != -1:

			audio.bus = "Music"

		audio.stop()

	background.stream = background_music
	boss.stream = boss_music

	background.volume_db = -60.0
	boss.volume_db = -60.0

# =====================================
# CANCEL TRANSITIONS
# =====================================

func cancel_transition() -> void:

	if music_tween != null:

		if music_tween.is_valid():

			music_tween.kill()

# =====================================
# BACKGROUND MUSIC
# =====================================

func play_background_music() -> void:

	if game_ended:
		return

	if current_music == "background":
		return

	cancel_transition()

	current_music = "background"

	jingle.stop()

	if not background.playing:

		background.volume_db = -60.0
		background.play()

	music_tween = create_tween()

	music_tween.set_parallel(true)

	music_tween.tween_property(
		background,
		"volume_db",
		background_volume,
		fade_duration
	)

	music_tween.tween_property(
		boss,
		"volume_db",
		-60.0,
		fade_duration
	)

	music_tween.chain().tween_callback(
		boss.stop
	)

# =====================================
# BOSS MUSIC
# =====================================

func play_boss_music() -> void:

	if game_ended:
		return

	if current_music == "boss":
		return

	cancel_transition()

	current_music = "boss"

	jingle.stop()

	if not boss.playing:

		boss.volume_db = -60.0
		boss.play()

	music_tween = create_tween()

	music_tween.set_parallel(true)

	music_tween.tween_property(
		background,
		"volume_db",
		-60.0,
		fade_duration
	)

	music_tween.tween_property(
		boss,
		"volume_db",
		boss_volume,
		fade_duration
	)

	music_tween.chain().tween_callback(
		background.stop
	)

# =====================================
# BOSS INTRODUCTION SIGNAL
# =====================================

func _on_boss_entered(_title: String) -> void:

	play_boss_music()

# =====================================
# VICTORY MUSIC
# =====================================

func play_victory_music() -> void:

	if game_ended:
		return

	if current_music == "victory":
		return

	cancel_transition()

	current_music = "victory"

	background.stop()
	boss.stop()
	jingle.stop()

	jingle.stream = victory_music
	jingle.volume_db = victory_volume

	jingle.play()

# =====================================
# GAME OVER MUSIC
# =====================================

func play_gameover_music() -> void:

	if game_ended:
		return

	game_ended = true

	cancel_transition()

	current_music = "gameover"

	background.stop()
	boss.stop()
	jingle.stop()

	jingle.stream = gameover_music
	jingle.volume_db = gameover_volume

	jingle.play()

# =====================================
# JINGLE FINISHED
# =====================================

func _on_jingle_finished() -> void:

	if current_music == "victory":

		play_background_music()

# =====================================
# RESTART MUSIC
# =====================================

func reset_music() -> void:

	cancel_transition()

	background.stop()
	boss.stop()
	jingle.stop()

	game_ended = false
	current_music = "background"

	background.stream = background_music
	background.volume_db = background_volume

	boss.volume_db = -60.0

	background.play(0.0)
