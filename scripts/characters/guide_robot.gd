extends StaticBody2D
## Last Signal — Guide robot NPC (2026-12-11, user request).
##
## A friendly guide robot standing near the player spawn in the central
## corridor. It uses the standard interactable interface (group
## "interactable", interact_label, interact(), set_highlighted(bool)):
## walk up to it, press E, and a space-themed dialogue box opens at the
## bottom of the screen. E / Space / Enter / click advances the lines
## (first press completes the typewriter, next press moves on); the
## player is frozen while talking. First talk gives the full briefing;
## later talks give a short reminder.

signal dialogue_finished

const ROBOT_TEXTURE: Texture2D = preload(
	"res://assets/sprites/atlas-candidates/props/6044_robot_companion.png")
const FONT_REGULAR: Font = preload("res://assets/fonts/Vazirmatn-Regular.ttf")
const FONT_BOLD: Font = preload("res://assets/fonts/Vazirmatn-Bold.ttf")

const ROBOT_NAME := "ربات راهنما"
const TYPE_SPEED := 55.0 # characters per second

const FIRST_LINES: Array[String] = [
	"سلام! من ربات راهنمای سفینه‌ام. خوشحالم که بیدار شدی؛ سیستم‌های ORION هنوز کامل برنگشتن، ولی من اینجام که راه رو نشونت بدم.",
	"با کلیدهای WASD یا جهت‌نماها حرکت کن. هر وقت به چیزی نزدیک شدی و پیام تعامل دیدی، با E باهاش کار کن؛ مثل همین گفت‌وگو با من.",
	"اولین کارت توی بخش پزشکیه: نسخه‌ی نیمه‌پاک رو پیدا کن و داروت رو با دوز درست بساز. سرنخ دوزها روی تابلوی دوز، لاگ دکتر و برچسب قفسه‌هاست.",
	"بعدش نوبت شیرهای فشاره؛ فشارسنج هر شیر رو بخون و از کم‌فشار به پرفشار بازشون کن تا درِ راهروی مرکزی آزاد بشه.",
	"توی آزمایشگاه هم معماها زنجیره‌ای‌ان: اول نور رو بازسازی کن، بعد ریتم سه فایل رو پیدا کن و در آخر همون ریتم رو روی درِ گاوصندوق بزن.",
	"کلید Q پالس راداره، M نقشه رو نشون می‌ده و B تابلوی سرنوشته. هر وقت گم شدی یا یادت رفت قدم بعدی چیه، برگرد پیش من و دوباره باهام حرف بزن. موفق باشی!",
]

const REPEAT_LINES: Array[String] = [
	"باز هم سلام! خلاصه‌ی مسیر اینه: اول دارو رو توی بخش پزشکی بساز، بعد شیرهای فشار رو از کم به زیاد باز کن، بعد معماهای آزمایشگاه رو به ترتیب حل کن.",
	"یادت باشه: E برای تعامل، Q برای پالس رادار، M برای نقشه و B برای تابلوی سرنوشت. من همین‌جا می‌مونم؛ هر وقت خواستی دوباره بپرس.",
]

const GREETING_FIRST := "سلام! من ربات راهنمای سفینه‌ام. خوشحالم که بیدار شدی؛ سیستم‌های ORION هنوز کامل برنگشتن، ولی من اینجام که به سؤال‌هات جواب بدم."
const GREETING_REPEAT := "باز هم سلام! بپرس، جواب می‌دم."

## Player questions the robot answers. Choosing one plays its answer
## lines, then returns to the question list (except the goodbye).
const CHOICES := [
	{
		"label": "قدم بعدی من چیه؟",
		"lines": [
			"مسیرت اینه: اول توی بخش پزشکی داروت رو با دوز درست بساز، بعد شیرهای فشار رو از کم‌فشار به پرفشار باز کن تا درِ راهرو آزاد بشه، و آخر سر معماهای آزمایشگاه رو به ترتیب حل کن.",
			"اگه وسط راه گم شدی، کلید M نقشه رو نشون می‌ده و B تابلوی سرنوشته؛ اونجا قدم فعلی‌ت نوشته شده.",
		],
	},
	{
		"label": "کنترل‌های بازی چیه؟",
		"lines": [
			"با WASD یا جهت‌نماها حرکت کن و با E با آدم‌ها و دستگاه‌ها تعامل کن. Q پالس راداره، M نقشه رو باز می‌کنه و B تابلوی سرنوشته.",
		],
	},
	{
		"label": "دارو و شیرهای فشار چطور حل می‌شن؟",
		"lines": [
			"برای دارو: نسخه‌ی نیمه‌پاک سه ترکیب رو به ترتیب گفته ولی دوزها پاک شدن. دوز مسکن روی تابلوی دوزه، ضدالتهاب روی برچسب قفسه و تثبیت‌کننده‌ی عصبی توی لاگ دکتر.",
			"برای شیرها: فشارسنج هر سه شیر رو بخون و از کمترین فشار به بیشترین بازشون کن. ترتیب اشتباه یعنی جهش فشار و شروع دوباره‌ی همون شیر.",
		],
	},
	{
		"label": "معماهای آزمایشگاه چطور حل می‌شن؟",
		"lines": [
			"سه معما زنجیره‌ای‌ان: اول با آینه‌ها نور لیزر رو از فیلترها به ترتیب بنفش، سبز، قرمز به حسگر برسون.",
			"بعد سه چیپ رنگی رو با همون ترتیب رنگ توی ردیاب بذار تا ریتم قلب رو بشنوی؛ چیپ خاکستری تقلبیه، گولش رو نخور. آخرش همون ریتم رو روی درِ گاوصندوق بزن.",
		],
	},
	{
		"label": "راهنمای کامل رو بگو",
		"lines": [],
	},
	{
		"label": "خداحافظ",
		"lines": [
			"خداحافظ! من همین‌جا توی راهروی مرکزی می‌مونم. هر وقت سؤالی داشتی برگرد پیشم.",
		],
	},
]

@export var interact_label: String = "صحبت با ربات راهنما"

var _talked_before := false
var _open := false
var _choosing := false
var _after_lines := "choices" # "choices" or "close"
var _lines: Array[String] = []
var _line_index := 0
var _chars_shown := 0.0
var _opened_msec := 0
var _bob_time := 0.0
var _highlighted := false

@onready var sprite: Sprite2D = $Sprite2D
@onready var bang_label: Label = $BangLabel

var _layer: CanvasLayer
var _panel: PanelContainer
var _name_label: Label
var _text_label: Label
var _hint_label: Label
var _choices_box: VBoxContainer


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("guide_robot")
	_build_dialogue_ui()


func _process(delta: float) -> void:
	_bob_time += delta
	sprite.position.y = -6.0 + sin(_bob_time * 2.2) * 2.5
	bang_label.position.y = -44.0 + sin(_bob_time * 3.0) * 2.0
	queue_redraw()
	if _open and _chars_shown < float(_current_line().length()):
		_chars_shown = minf(_chars_shown + TYPE_SPEED * delta,
			float(_current_line().length()))
		_text_label.visible_characters = int(_chars_shown)
		_update_hint()


## Soft cyan hover ring under the robot; brighter while highlighted.
func _draw() -> void:
	var pulse := 0.55 + 0.25 * sin(_bob_time * 3.0)
	var alpha := pulse if _highlighted else pulse * 0.55
	var points := PackedVector2Array()
	for i in 33:
		var a := TAU * float(i) / 32.0
		points.append(Vector2(cos(a) * 20.0, 14.0 + sin(a) * 7.0))
	draw_polyline(points, Color(0.25, 0.85, 1.0, alpha), 2.0, true)


func set_highlighted(highlighted: bool) -> void:
	_highlighted = highlighted
	sprite.modulate = Color(1.35, 1.3, 1.1) if highlighted else Color.WHITE


func interact() -> void:
	if _open:
		return
	_lines = [GREETING_REPEAT if _talked_before else GREETING_FIRST]
	_after_lines = "choices"
	_choosing = false
	_line_index = 0
	_open = true
	_opened_msec = Time.get_ticks_msec()
	_panel.visible = true
	_show_line()
	_freeze_player(true)
	_play_blip()


func is_dialogue_open() -> bool:
	return _open


func _current_line() -> String:
	if _line_index < 0 or _line_index >= _lines.size():
		return ""
	return _lines[_line_index]


func _show_line() -> void:
	_choosing = false
	_choices_box.visible = false
	_panel.offset_top = -112.0
	_chars_shown = 0.0
	_text_label.text = _current_line()
	_text_label.visible_characters = 0
	_update_hint()


func _update_hint() -> void:
	if _chars_shown < float(_current_line().length()):
		_hint_label.text = "E / کلیک: نمایش کامل متن"
	elif _line_index >= _lines.size() - 1:
		_hint_label.text = "E / کلیک: پایان گفت‌وگو  ▼"
	else:
		_hint_label.text = "E / کلیک: ادامه  ▼"


func _advance() -> void:
	if not _open:
		return
	# The same E press that opened the dialogue must not skip line one.
	if Time.get_ticks_msec() - _opened_msec < 250:
		return
	if _chars_shown < float(_current_line().length()):
		_chars_shown = float(_current_line().length())
		_text_label.visible_characters = -1
		_update_hint()
		return
	_line_index += 1
	_play_blip()
	if _line_index >= _lines.size():
		if _after_lines == "choices":
			_show_choices()
		else:
			_close()
	else:
		_show_line()


func is_choosing() -> bool:
	return _open and _choosing


## Question list: the player picks what to ask, the robot answers.
func _show_choices() -> void:
	_choosing = true
	_panel.offset_top = -284.0
	_text_label.text = "چی رو می‌خوای بدونی؟ ازم بپرس:"
	_text_label.visible_characters = -1
	_choices_box.visible = true
	_hint_label.text = "روی سؤال کلیک کن یا کلید ۱ تا ۶ رو بزن"


func _choose(index: int) -> void:
	if not is_choosing() or index < 0 or index >= CHOICES.size():
		return
	_play_blip()
	var choice: Dictionary = CHOICES[index]
	if index == CHOICES.size() - 1:
		_after_lines = "close"
	else:
		_after_lines = "choices"
	if index == 4:
		_lines = FIRST_LINES.duplicate()
	else:
		_lines = []
		for line in choice["lines"]:
			_lines.append(str(line))
	_line_index = 0
	_opened_msec = Time.get_ticks_msec()
	_show_line()


func _close() -> void:
	_open = false
	_choosing = false
	_talked_before = true
	bang_label.visible = false
	_panel.visible = false
	_freeze_player(false)
	dialogue_finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT \
				and not _choosing:
			_advance()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if _choosing:
			var number := key.keycode - KEY_1
			if number >= 0 and number < CHOICES.size():
				_choose(number)
				get_viewport().set_input_as_handled()
		elif key.keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_advance()
			get_viewport().set_input_as_handled()


func _freeze_player(frozen: bool) -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	player.set("input_frozen", frozen)
	if frozen:
		player.set("velocity", Vector2.ZERO)
	var hud: Node = get_tree().get_first_node_in_group("hud")
	if frozen and hud != null and hud.has_method("hide_prompt"):
		hud.hide_prompt()


func _play_blip() -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("play") \
			and audio.has_method("has_sound") and audio.has_sound("blip"):
		audio.play("blip")


## Space-themed dialogue box pinned to the bottom of the screen:
## deep-navy translucent panel, cyan frame and glow, robot portrait,
## name plate, RTL Persian text with a typewriter reveal.
func _build_dialogue_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 30
	add_child(_layer)

	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -312.0
	_panel.offset_right = 312.0
	_panel.offset_top = -112.0
	_panel.offset_bottom = -10.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.04, 0.11, 0.93)
	style.border_color = Color(0.25, 0.85, 1.0, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0.1, 0.6, 0.9, 0.45)
	style.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", style)
	_layer.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 9)
	margin.add_theme_constant_override("margin_bottom", 8)
	_panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	# Portrait in its own glowing frame (sits on the right in RTL flow).
	var portrait_frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.03, 0.1, 0.2, 0.9)
	frame_style.border_color = Color(0.25, 0.85, 1.0, 0.8)
	frame_style.set_border_width_all(1)
	frame_style.set_corner_radius_all(8)
	portrait_frame.add_theme_stylebox_override("panel", frame_style)
	portrait_frame.custom_minimum_size = Vector2(72, 72)
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(portrait_frame)
	var portrait := TextureRect.new()
	portrait.texture = ROBOT_TEXTURE
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_frame.add_child(portrait)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	row.add_child(column)

	_name_label = Label.new()
	_name_label.text = "◈ " + ROBOT_NAME + " ◈"
	_name_label.add_theme_font_override("font", FONT_BOLD)
	_name_label.add_theme_font_size_override("font_size", 15)
	_name_label.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
	_name_label.text_direction = Control.TEXT_DIRECTION_RTL
	column.add_child(_name_label)

	_text_label = Label.new()
	_text_label.add_theme_font_override("font", FONT_REGULAR)
	_text_label.add_theme_font_size_override("font_size", 14)
	_text_label.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.text_direction = Control.TEXT_DIRECTION_RTL
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.add_theme_font_override("font", FONT_REGULAR)
	_hint_label.add_theme_font_size_override("font_size", 11)
	_hint_label.add_theme_color_override("font_color", Color(0.55, 0.75, 0.9))
	_hint_label.text_direction = Control.TEXT_DIRECTION_RTL
	column.add_child(_hint_label)

	# Question buttons, shown while the player picks what to ask.
	_choices_box = VBoxContainer.new()
	_choices_box.visible = false
	_choices_box.add_theme_constant_override("separation", 4)
	column.add_child(_choices_box)
	for i in CHOICES.size():
		var button := Button.new()
		button.text = "%d. %s" % [i + 1, str(CHOICES[i]["label"])]
		button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		button.text_direction = Control.TEXT_DIRECTION_RTL
		button.add_theme_font_override("font", FONT_REGULAR)
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.04, 0.12, 0.24, 0.9)
		normal.border_color = Color(0.25, 0.7, 0.95, 0.7)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(6)
		normal.content_margin_right = 10.0
		normal.content_margin_left = 10.0
		normal.content_margin_top = 3.0
		normal.content_margin_bottom = 3.0
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.08, 0.25, 0.45, 0.95)
		hover.border_color = Color(0.45, 0.9, 1.0, 1.0)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.pressed.connect(_choose.bind(i))
		_choices_box.add_child(button)

	var close_button := Button.new()
	close_button.text = "✕"
	close_button.flat = true
	close_button.add_theme_font_override("font", FONT_BOLD)
	close_button.add_theme_font_size_override("font_size", 14)
	close_button.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close_button.pressed.connect(_close)
	row.add_child(close_button)
