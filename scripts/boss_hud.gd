extends Control

@export_group("Boss Bar Dimensions")
@export var bar_width: float = 280.0
@export var bar_height: float = 16.0
@export var top_margin: float = 12.0

@export_group("Damage Effect")
@export var damage_delay: float = 0.35
@export var damage_duration: float = 0.5

@export_group("Appearance")
@export var boss_font: Font
@export var title_font_size: int = 18
@export var health_font_size: int = 10
@export var title_color: Color = Color("#E8C78A")

@onready var boss_name: Label = $BossName
@onready var damage_bar: TextureProgressBar = $DamageBar
@onready var health_bar: TextureProgressBar = $BossHealthBar
@onready var health_text: Label = $BossHealthText

var max_health: int = 500
var damage_tween: Tween


func _ready() -> void:

	add_to_group("boss_hud")

	set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	mouse_filter = Control.MOUSE_FILTER_IGNORE

	z_index = 15

	setup_layout()
	setup_bars()
	setup_fonts()

	hide()


# =====================================
# HUD POSITIONING
# =====================================

func setup_layout() -> void:

	position_top_center(
		boss_name,
		top_margin,
		bar_width,
		24.0
	)

	position_top_center(
		damage_bar,
		top_margin + 28.0,
		bar_width,
		bar_height
	)

	position_top_center(
		health_bar,
		top_margin + 28.0,
		bar_width,
		bar_height
	)

	position_top_center(
		health_text,
		top_margin + 32.0 + bar_height,
		bar_width,
		16.0
	)

	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	health_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func position_top_center(
	node: Control,
	y_position: float,
	width: float,
	height: float
) -> void:

	node.set_anchors_and_offsets_preset(
		Control.PRESET_CENTER_TOP
	)

	node.offset_left = -width / 2.0
	node.offset_right = width / 2.0

	node.offset_top = y_position
	node.offset_bottom = y_position + height

	node.mouse_filter = Control.MOUSE_FILTER_IGNORE


# =====================================
# TEXTURED HEALTH BARS
# =====================================

func setup_bars() -> void:

	for bar in [damage_bar, health_bar]:

		bar.min_value = 0
		bar.max_value = max_health
		bar.value = max_health
		bar.step = 0.0

		bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT

		bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

		bar.nine_patch_stretch = true

		bar.stretch_margin_left = 4
		bar.stretch_margin_right = 4
		bar.stretch_margin_top = 3
		bar.stretch_margin_bottom = 3

		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	damage_bar.z_index = 0
	health_bar.z_index = 1

	health_bar.texture_under = null


# =====================================
# FONTS
# =====================================

func setup_fonts() -> void:

	boss_name.add_theme_font_size_override(
		"font_size",
		title_font_size
	)

	health_text.add_theme_font_size_override(
		"font_size",
		health_font_size
	)

	boss_name.add_theme_color_override(
		"font_color",
		title_color
	)

	for label in [boss_name, health_text]:

		label.add_theme_color_override(
			"font_outline_color",
			Color.BLACK
		)

		label.add_theme_constant_override(
			"outline_size",
			3
		)

		if boss_font != null:

			label.add_theme_font_override(
				"font",
				boss_font
			)


# =====================================
# SHOW BOSS HEALTH
# =====================================

func show_boss(
	title: String,
	boss_max_health: int,
	current_health: int
) -> void:

	if damage_tween != null:

		damage_tween.kill()

	max_health = maxi(boss_max_health, 1)

	boss_name.text = title

	health_bar.max_value = max_health
	damage_bar.max_value = max_health

	health_bar.value = current_health
	damage_bar.value = current_health

	update_health_text(current_health)

	show()


# =====================================
# UPDATE BOSS HEALTH
# =====================================

func update_boss_health(
	current_health: int
) -> void:

	current_health = clampi(
		current_health,
		0,
		max_health
	)

	health_bar.value = current_health

	update_health_text(current_health)

	if damage_tween != null:

		damage_tween.kill()

	if damage_bar.value <= current_health:

		damage_bar.value = current_health
		return

	damage_tween = create_tween()

	damage_tween.tween_interval(damage_delay)

	damage_tween.tween_property(
		damage_bar,
		"value",
		float(current_health),
		damage_duration
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)


func update_health_text(
	current_health: int
) -> void:

	health_text.text = "%d / %d" % [
		current_health,
		max_health
	]


# =====================================
# HIDE BOSS HEALTH
# =====================================

func hide_boss() -> void:

	if damage_tween != null:

		damage_tween.kill()

	hide()
