extends Area2D

@export var boss_name: String = "THE ORC WARLORD"

var triggered: bool = false


func _ready() -> void:
	collision_layer = 0

	collision_mask = 0
	set_collision_mask_value(3, true)

	monitoring = true
	monitorable = false

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if triggered or GameManager.game_ended:
		return

	if not body.is_in_group("player"):
		return

	triggered = true

	# Boss introduction and music.
	GameManager.introduce_boss(boss_name)

	# Activate lightning and thunder.
	get_tree().call_group("boss_lightning", "start_storm")

	# Activate rain particles and audio.
	get_tree().call_group("boss_rain", "start_rain")

	set_deferred("monitoring", false)

	print("Boss entrance crossed - Storm activated")
