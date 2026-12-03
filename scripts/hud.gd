extends CanvasLayer

# =====================================
# HUD CUSTOMIZATION
# =====================================

@export_group("Bar Dimensions")

@export var bar_width: float = 160.0
@export var health_bar_height: float = 16.0
@export var mana_bar_height: float = 12.0

@export var left_margin: float = 12.0
@export var bottom_margin: float = 15.0
@export var bar_spacing: float = 5.0

@export_group("Texture Settings")

@export var use_nine_patch: bool = true

@export var stretch_left: int = 4
@export var stretch_right: int = 4
@export var stretch_top: int = 3
@export var stretch_bottom: int = 3

@export_group("Fonts")

@export var hud_font: Font
@export var title_font: Font

@export var counter_font_size: int = 12
@export var boss_title_size: int = 24
@export var death_title_size: int = 36
@export var final_score_size: int = 14
@export var retry_button_size: int = 14

@export_group("Colors")

@export var coin_color: Color = Color("#FFD166")
@export var score_color: Color = Color.WHITE
@export var boss_title_color: Color = Color("#E8C78A")
@export var death_title_color: Color = Color("#C03939")

# =====================================
# HUD NODES
# =====================================

@onready var health_bar: TextureProgressBar = $HealthBar
@onready var mana_bar: TextureProgressBar = $ManaBar

@onready var coin_label: Label = $CoinLabel
@onready var score_label: Label = $ScoreLabel

@onready var boss_title: Label = $BossTitle

@onready var low_health_overlay: ColorRect = $LowHealthOverlay
@onready var special_overlay: ColorRect = $SpecialOverlay

@onready var game_over_panel: ColorRect = $GameOver
@onready var death_title: Label = $GameOver/DeathTitle
@onready var final_score: Label = $GameOver/FinalScore
@onready var retry_button: Button = $GameOver/RetryButton

@onready var boss_hud: Control = get_node_or_null("BossHUD") as Control

var boss_title_tween: Tween

# =====================================
# INITIAL SETUP
# =====================================

func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	setup_overlays()
	setup_health_bar()
	setup_mana_bar()
	setup_counters()
	setup_boss_title()
	setup_game_over()
	setup_fonts()

	if not GameManager.stats_changed.is_connected(update_stats):

		GameManager.stats_changed.connect(update_stats)

	if not GameManager.boss_entered.is_connected(show_boss_title):

		GameManager.boss_entered.connect(show_boss_title)

	if not GameManager.game_over.is_connected(show_game_over):

		GameManager.game_over.connect(show_game_over)

	if not retry_button.pressed.is_connected(restart_game):

		retry_button.pressed.connect(restart_game)

	update_stats()


# =====================================
# TEXTURE PROGRESS BAR SETTINGS
# =====================================

func setup_texture_bar(bar: TextureProgressBar) -> void:

	bar.scale = Vector2.ONE

	bar.custom_minimum_size = Vector2.ZERO

	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT

	bar.nine_patch_stretch = use_nine_patch

	bar.stretch_margin_left = stretch_left
	bar.stretch_margin_right = stretch_right
	bar.stretch_margin_top = stretch_top
	bar.stretch_margin_bottom = stretch_bottom

	bar.z_index = 5


# =====================================
# PLAYER HEALTH BAR
# =====================================

func setup_health_bar() -> void:

	setup_texture_bar(health_bar)

	var bottom: float = (
		-bottom_margin
		-mana_bar_height
		-bar_spacing
	)

	var top: float = bottom - health_bar_height

	position_bottom_left(
		health_bar,
		left_margin,
		top,
		left_margin + bar_width,
		bottom
	)

	health_bar.show()


# =====================================
# PLAYER MANA BAR
# =====================================

func setup_mana_bar() -> void:

	setup_texture_bar(mana_bar)

	position_bottom_left(
		mana_bar,
		left_margin,
		-bottom_margin - mana_bar_height,
		left_margin + bar_width,
		-bottom_margin
	)

	mana_bar.show()


# =====================================
# BOTTOM LEFT POSITIONING
# =====================================

func position_bottom_left(
	element: Control,
	left: float,
	top: float,
	right: float,
	bottom: float
) -> void:

	element.set_anchors_and_offsets_preset(
		Control.PRESET_BOTTOM_LEFT
	)

	element.offset_left = left
	element.offset_top = top
	element.offset_right = right
	element.offset_bottom = bottom

	element.mouse_filter = Control.MOUSE_FILTER_IGNORE


# =====================================
# CENTER POSITIONING
# =====================================

func position_center(
	element: Control,
	left: float,
	top: float,
	right: float,
	bottom: float
) -> void:

	element.set_anchors_and_offsets_preset(
		Control.PRESET_CENTER
	)

	element.offset_left = left
	element.offset_top = top
	element.offset_right = right
	element.offset_bottom = bottom


# =====================================
# LABEL STYLING
# =====================================

func style_label(
	label: Label,
	font_size: int,
	font_color: Color,
	outline_size: int = 3
) -> void:

	label.add_theme_font_size_override(
		"font_size",
		font_size
	)

	label.add_theme_color_override(
		"font_color",
		font_color
	)

	label.add_theme_color_override(
		"font_outline_color",
		Color.BLACK
	)

	label.add_theme_constant_override(
		"outline_size",
		outline_size
	)

	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


# =====================================
# CUSTOM FONTS
# =====================================

func setup_fonts() -> void:

	if hud_font != null:

		coin_label.add_theme_font_override(
			"font", hud_font
		)

		score_label.add_theme_font_override(
			"font", hud_font
		)

		final_score.add_theme_font_override(
			"font", hud_font
		)

		retry_button.add_theme_font_override(
			"font", hud_font
		)

	if title_font != null:

		boss_title.add_theme_font_override(
			"font", title_font
		)

		death_title.add_theme_font_override(
			"font", title_font
		)


# =====================================
# COIN AND SCORE COUNTERS
# =====================================

func setup_counters() -> void:

	var counter_x: float = (
		left_margin + bar_width + 12.0
	)

	var counter_top: float = (
		-bottom_margin
		-mana_bar_height
		-bar_spacing
		-health_bar_height
	)

	# COINS

	style_label(
		coin_label,
		counter_font_size,
		coin_color
	)

	position_bottom_left(
		coin_label,
		counter_x,
		counter_top,
		counter_x + 150,
		counter_top + 16
	)

	# SCORE

	style_label(
		score_label,
		counter_font_size,
		score_color
	)

	position_bottom_left(
		score_label,
		counter_x,
		counter_top + 17,
		counter_x + 150,
		counter_top + 33
	)

	coin_label.z_index = 5
	score_label.z_index = 5

	coin_label.show()
	score_label.show()


func update_stats() -> void:

	coin_label.text = (
		"Coins: " + str(GameManager.coins)
	)

	score_label.text = (
		"Score: " + str(GameManager.score)
	)


# =====================================
# SCREEN OVERLAYS
# =====================================

func setup_overlays() -> void:

	# LOW HEALTH OVERLAY

	low_health_overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	low_health_overlay.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	low_health_overlay.z_index = 1

	low_health_overlay.hide()

	# SPECIAL ATTACK OVERLAY

	special_overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	special_overlay.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	special_overlay.z_index = 2

	special_overlay.hide()


# =====================================
# BOSS ENTRANCE TITLE
# =====================================

func setup_boss_title() -> void:

	boss_title.anchor_left = 0.0
	boss_title.anchor_right = 1.0

	boss_title.anchor_top = 0.35
	boss_title.anchor_bottom = 0.35

	boss_title.offset_left = 0
	boss_title.offset_right = 0

	boss_title.offset_top = -30
	boss_title.offset_bottom = 30

	boss_title.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	boss_title.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)

	style_label(
		boss_title,
		boss_title_size,
		boss_title_color,
		5
	)

	boss_title.z_index = 10

	boss_title.hide()


func show_boss_title(title: String) -> void:

	if GameManager.game_ended:

		return

	if boss_title_tween != null:

		boss_title_tween.kill()

	boss_title.text = title

	boss_title.modulate.a = 0.0

	boss_title.show()

	boss_title_tween = create_tween()

	boss_title_tween.tween_property(
		boss_title,
		"modulate:a",
		1.0,
		0.5
	)

	boss_title_tween.tween_interval(2.0)

	boss_title_tween.tween_property(
		boss_title,
		"modulate:a",
		0.0,
		0.5
	)

	boss_title_tween.tween_callback(
		boss_title.hide
	)


# =====================================
# GAME OVER SCREEN
# =====================================

func setup_game_over() -> void:

	game_over_panel.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	game_over_panel.color = Color(
		0.02,
		0.0,
		0.0,
		0.90
	)

	game_over_panel.mouse_filter = (
		Control.MOUSE_FILTER_STOP
	)

	game_over_panel.process_mode = (
		Node.PROCESS_MODE_ALWAYS
	)

	game_over_panel.z_index = 100

	# YOU DIED TITLE

	death_title.text = "YOU DIED"

	style_label(
		death_title,
		death_title_size,
		death_title_color,
		5
	)

	death_title.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	death_title.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)

	position_center(
		death_title,
		-150,
		-100,
		150,
		-50
	)

	death_title.show()

	# FINAL SCORE

	final_score.text = (
		"Final Score: 0\n"
		+ "Coins: 0\n"
		+ "Enemies Killed: 0"
	)

	style_label(
		final_score,
		final_score_size,
		Color.WHITE
	)

	final_score.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	final_score.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)

	position_center(
		final_score,
		-150,
		-40,
		150,
		30
	)

	final_score.show()

	# TRY AGAIN BUTTON

	retry_button.text = "TRY AGAIN"

	retry_button.process_mode = (
		Node.PROCESS_MODE_ALWAYS
	)

	retry_button.mouse_filter = (
		Control.MOUSE_FILTER_STOP
	)

	retry_button.custom_minimum_size = Vector2.ZERO

	retry_button.add_theme_font_size_override(
		"font_size",
		retry_button_size
	)

	position_center(
		retry_button,
		-65,
		45,
		65,
		77
	)

	setup_retry_button_style()

	retry_button.show()

	game_over_panel.hide()


# =====================================
# RETRO BUTTON STYLE
# =====================================

func setup_retry_button_style() -> void:

	var normal := StyleBoxFlat.new()

	normal.bg_color = Color("#21191C")
	normal.border_color = Color("#B59A62")

	normal.set_border_width_all(2)
	normal.set_corner_radius_all(0)

	normal.shadow_color = Color.BLACK
	normal.shadow_size = 2

	normal.shadow_offset = Vector2(1, 2)

	var hover := normal.duplicate() as StyleBoxFlat

	hover.bg_color = Color("#663333")
	hover.border_color = Color("#E8C78A")

	var pressed := normal.duplicate() as StyleBoxFlat

	pressed.bg_color = Color("#922F2F")

	var focus := normal.duplicate() as StyleBoxFlat

	focus.bg_color = Color.TRANSPARENT
	focus.border_color = Color("#E8C78A")

	retry_button.add_theme_stylebox_override(
		"normal",
		normal
	)

	retry_button.add_theme_stylebox_override(
		"hover",
		hover
	)

	retry_button.add_theme_stylebox_override(
		"pressed",
		pressed
	)

	retry_button.add_theme_stylebox_override(
		"focus",
		focus
	)


# =====================================
# SHOW GAME OVER
# =====================================

func show_game_over() -> void:

	# HIDE SCREEN EFFECTS

	special_overlay.hide()
	low_health_overlay.hide()

	# HIDE BOSS TITLE

	if boss_title_tween != null:

		boss_title_tween.kill()

	boss_title.hide()

	# HIDE BOSS HEALTH BAR IF PRESENT

	if boss_hud != null:

		boss_hud.hide()

	# HIDE NORMAL HUD

	health_bar.hide()
	mana_bar.hide()

	coin_label.hide()
	score_label.hide()

	# FINAL STATISTICS

	final_score.text = (
		"Final Score: "
		+ str(GameManager.score)
		+ "\nCoins: "
		+ str(GameManager.coins)
		+ "\nEnemies Killed: "
		+ str(GameManager.enemies_killed)
	)

	# GAME OVER FADE IN

	game_over_panel.modulate.a = 0.0

	game_over_panel.show()

	retry_button.disabled = true

	var death_tween := create_tween()

	death_tween.set_pause_mode(
		Tween.TWEEN_PAUSE_PROCESS
	)

	death_tween.tween_property(
		game_over_panel,
		"modulate:a",
		1.0,
		0.75
	)

	await death_tween.finished

	retry_button.disabled = false

	retry_button.grab_focus()


# =====================================
# RESTART GAME
# =====================================

func restart_game() -> void:

	retry_button.disabled = true

	GameManager.restart_game()
func _on_retry_button_pressed() -> void:

	GameManager.restart_game()
