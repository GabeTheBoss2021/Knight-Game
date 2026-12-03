extends Node

# SIGNALS
signal stats_changed
signal boss_entered(title: String)
signal game_over

# GAME STATS
var coins: int = 0
var score: int = 0
var enemies_killed: int = 0
var game_ended: bool = false


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS


# COLLECT COINS
func add_coin(amount: int = 1) -> void:

	if game_ended:
		return

	coins += amount
	score += amount * 10

	stats_changed.emit()

	var player = get_tree().get_first_node_in_group("player")

	if is_instance_valid(player):

		if player.has_method("restore_mana"):

			player.restore_mana(amount * 5)

	print("Coins: ", coins)
	print("Score: ", score)


# ENEMY KILL SCORE
func enemy_killed(points: int) -> void:

	if game_ended:
		return

	enemies_killed += 1
	score += points

	stats_changed.emit()

	print("Enemies killed: ", enemies_killed)
	print("Score: ", score)


# BOSS ENTRANCE
func introduce_boss(title: String) -> void:

	if game_ended:
		return

	boss_entered.emit(title)


# GAME OVER
func show_game_over() -> void:

	if game_ended:
		return

	game_ended = true

	game_over.emit()

	get_tree().paused = true


# RESTART GAME
func restart_game() -> void:

	coins = 0
	score = 0
	enemies_killed = 0

	game_ended = false

	get_tree().paused = false

	MusicManager.reset_music()

	get_tree().reload_current_scene()
