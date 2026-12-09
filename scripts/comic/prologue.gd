extends Node2D
## Last Signal — ORION Prologue: a 3-page cinematic comic (12 panels).
##
## Structure (from the prologue scenario):
##   Page 1 — The Unknown (panels 1-4): deep space, the anomaly,
##     mission control, the ORION ship.
##   Page 2 — Contact (panels 5-8): inside the ship, control room,
##     the anomaly reacting, the light explosion.
##   Page 3 — Silence of ORION (panels 9-12): the ship after the
##     incident, the medical bay, the first sign of life, the robot
##     eyes in the corridor. Ends on "THE MISSION IS NOT OVER."
##     and hands control to the player in the medical bay.
##
## How it works: one full-screen Sprite2D per panel (assets/comic/),
## a Camera2D + Tween Ken Burns zoom/pan per panel, RichTextLabel
## narration/dialogue with a typewriter reveal, AudioManager sounds
## (procedural), a white flash for the light explosion and a glitch
## sting for the final panel. Click / Space / Enter advances;
## Esc skips straight to the game. The last panel runs a short
## animated sequence (zoom toward the corridor's far end, robot
## sound) and then loads the game with the new-game flag set.

const PANEL_COUNT := 12
const TYPEWRITER_SECONDS := 1.6
const KEN_BURNS_SECONDS := 5.0
const PAGE_TITLE_SECONDS := 2.2
const END_TITLE_SECONDS := 3.0

## Per-panel data: image, BBCode text, sound, camera zoom (from->to)
## and camera pan offset (from->to, px). Zoom 1.0 frames the whole
## panel; the sprite is scaled so zoom >= 0.9 never shows edges.
const PANELS: Array = [
	{
		"image": "res://assets/comic/panel_01.webp",
		"text": "در اعماق بی‌کران فضا، چیزی وجود داشت که بشر هرگز پیش از آن ندیده بود...",
		"sound": "",
		"zoom": Vector2(1.0, 1.12), "pan": Vector2(0, 0),
	},
	{
		"image": "res://assets/comic/panel_02.webp",
		"text": "پدیده‌ای ناشناخته که هیچ قانون علمی شناخته‌شده‌ای قادر به توضیح آن نبود.",
		"sound": "blip",
		"zoom": Vector2(1.05, 1.25), "pan": Vector2(-20, 10),
	},
	{
		"image": "res://assets/comic/panel_03.webp",
		"text": "[b]دانشمند:[/b] «این داده‌ها واقعی هستند؟ چنین چیزی نباید ممکن باشه!»\n[b]دانشمند دیگر:[/b] «تا وقتی جواب رو پیدا نکنیم، نمی‌تونیم ازش چشم‌پوشی کنیم.»",
		"sound": "blip",
		"zoom": Vector2(1.05, 1.05), "pan": Vector2(-40, 0),
	},
	{
		"image": "res://assets/comic/panel_04.webp",
		"text": "در پی این کشف، مأموریتی تحقیقاتی با هدف بررسی منشأ این پدیده آغاز شد.",
		"title": "ORION — DEEP SPACE RESEARCH MISSION",
		"sound": "chime",
		"zoom": Vector2(1.15, 1.0), "pan": Vector2(0, 0),
	},
	{
		"image": "res://assets/comic/panel_05.webp",
		"text": "[b]یکی از خدمه:[/b] «به محدوده هدف نزدیک شدیم. همه سیستم‌ها در وضعیت عادی هستند.»",
		"sound": "",
		"zoom": Vector2(1.05, 1.05), "pan": Vector2(40, 0),
	},
	{
		"image": "res://assets/comic/panel_06.webp",
		"text": "[b]خدمه:[/b] «صبر کنید... قرائت انرژی داره تغییر می‌کنه!»\n[b]خدمه دیگر:[/b] «این امکان نداره. چنین واکنشی توی شبیه‌سازی‌ها وجود نداشت!»",
		"sound": "error",
		"zoom": Vector2(1.0, 1.2), "pan": Vector2(0, -15),
	},
	{
		"image": "res://assets/comic/panel_07.webp",
		"text": "اما چیزی در انتظار آن‌ها بود که هیچ‌کس پیش‌بینی نکرده بود...",
		"sound": "sting",
		"zoom": Vector2(1.0, 1.3), "pan": Vector2(0, 0),
	},
	{
		"image": "res://assets/comic/panel_08.webp",
		"text": "و سپس... سکوت.",
		"sfx": "KRRRSHHHH!",
		"sound": "noise",
		"flash": true,
		"zoom": Vector2(1.3, 1.0), "pan": Vector2(0, 0),
	},
	{
		"image": "res://assets/comic/panel_09.webp",
		"text": "زمانی بعد، سفینه ORION دیگر شباهتی به یک مرکز تحقیقاتی نداشت.",
		"sound": "",
		"zoom": Vector2(1.05, 1.05), "pan": Vector2(-30, 10),
	},
	{
		"image": "res://assets/comic/panel_10.webp",
		"text": "[b]صدای سیستم:[/b] «...سیستم... حیاتی... خطا...»",
		"sound": "beep_m",
		"zoom": Vector2(1.0, 1.3), "pan": Vector2(20, 0),
	},
	{
		"image": "res://assets/comic/panel_11.webp",
		"text": "[b]شخصیت اصلی:[/b] «اینجا... کجاست؟»\n«من... چرا چیزی یادم نمیاد؟»",
		"sound": "blip",
		"zoom": Vector2(1.1, 1.4), "pan": Vector2(0, 0),
	},
	{
		"image": "res://assets/comic/panel_12.webp",
		"text": "[b]صدای هوش مصنوعی:[/b] «هشدار... نفوذ... شناسایی نشد...»\n[b]شخصیت اصلی:[/b] «کسی اونجاست؟»",
		"sound": "glitch",
		"zoom": Vector2(1.0, 1.5), "pan": Vector2(0, -30),
	},
]

const PAGE_TITLES := {
	0: "ORION Prologue — The Unknown\nکشف ناشناخته",
	4: "Contact\nتماس",
	8: "Silence of ORION\nسکوت ORION",
}

const END_TITLE := "THE MISSION IS NOT OVER."

@onready var camera: Camera2D = $Camera2D
@onready var sprite: Sprite2D = $PanelSprite
@onready var fade_rect: ColorRect = $UI/FadeRect
@onready var flash_rect: ColorRect = $UI/FlashRect
@onready var text_bg: ColorRect = $UI/TextBg
@onready var narration: RichTextLabel = $UI/TextBg/Narration
@onready var page_title: Label = $UI/PageTitle
@onready var end_title: Label = $UI/EndTitle
@onready var audio: Node = $UI/AudioManager

var _index := 0
var _busy := false
var _typing := false
var _finished := false
var _ending_started := false
var _type_tween: Tween
var _burns_tween: Tween
var _page_title_tween: Tween
var _title_tween: Tween


func _ready() -> void:
	# The sprite is 2048x1152; scale 0.7 makes it 1433x806 so a
	# zoom-out to 0.9 still covers the 1280x720 viewport.
	sprite.scale = Vector2(0.7, 0.7)
	sprite.position = Vector2.ZERO
	camera.position = Vector2.ZERO
	camera.zoom = Vector2.ONE
	fade_rect.modulate.a = 1.0
	flash_rect.modulate.a = 0.0
	page_title.modulate.a = 0.0
	end_title.modulate.a = 0.0
	text_bg.modulate.a = 0.0
	narration.visible_ratio = 0.0
	audio.start_ambient()
	_show_panel(0)


func _input(event: InputEvent) -> void:
	if _finished:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_advance()
	elif event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_ESCAPE:
			_finish()
		elif k.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_advance()


func _advance() -> void:
	if _busy or _finished:
		return
	if _typing:
		# First press completes the text; the next press advances.
		_complete_text()
		return
	_index += 1
	if _index >= PANEL_COUNT:
		_finish()
		return
	_show_panel(_index)


func _show_panel(index: int) -> void:
	_busy = true
	_typing = false
	var panel: Dictionary = PANELS[index]
	# Fade to black, swap the image, fade back in.
	var fade_in := create_tween()
	fade_in.tween_property(fade_rect, "modulate:a", 1.0, 0.35)
	await fade_in.finished
	if _finished:
		return
	sprite.texture = load(panel["image"])
	camera.zoom = Vector2(panel["zoom"].x, panel["zoom"].x)
	camera.position = Vector2.ZERO
	text_bg.modulate.a = 0.0
	narration.visible_ratio = 0.0
	narration.text = panel["text"]
	# Kill any title tween still running from an earlier panel: two
	# tweens on page_title.modulate.a fight and the old one can pull
	# a new panel's title back to invisible (panel 4's ORION title).
	if _page_title_tween and _page_title_tween.is_valid():
		_page_title_tween.kill()
	if _title_tween and _title_tween.is_valid():
		_title_tween.kill()
	page_title.modulate.a = 0.0
	end_title.modulate.a = 0.0
	var fade_out := create_tween()
	fade_out.tween_property(fade_rect, "modulate:a", 0.0, 0.4)
	await fade_out.finished
	if _finished:
		return
	# Page title card at the start of each page (panels 1, 5, 9).
	if PAGE_TITLES.has(index):
		_show_page_title(PAGE_TITLES[index])
	# Ken Burns: slow zoom + pan over the panel.
	if _burns_tween and _burns_tween.is_valid():
		_burns_tween.kill()
	_burns_tween = create_tween()
	_burns_tween.set_parallel(true)
	_burns_tween.tween_property(camera, "zoom", Vector2(panel["zoom"].y, panel["zoom"].y), KEN_BURNS_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_burns_tween.tween_property(camera, "position", Vector2(panel["pan"].x, panel["pan"].y), KEN_BURNS_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Sound + light flash for the explosion panel.
	if panel.get("sound", "") != "":
		audio.play(panel["sound"])
	if panel.get("flash", false):
		flash_rect.modulate.a = 0.9
		var flash := create_tween()
		flash.tween_property(flash_rect, "modulate:a", 0.0, 1.2)
	# Optional SFX caption (panel 8) and panel title (panel 4).
	if panel.has("sfx"):
		narration.text = panel["text"] + "\n[i]" + panel["sfx"] + "[/i]"
	if panel.has("title"):
		page_title.text = panel["title"]
		_title_tween = create_tween()
		_title_tween.tween_property(page_title, "modulate:a", 1.0, 0.5)
		_title_tween.tween_interval(1.6)
		_title_tween.tween_property(page_title, "modulate:a", 0.0, 0.6)
	# Typewriter reveal of the narration/dialogue. The tween's
	# finished signal (not an await) drives completion, because
	# _complete_text() kills the tween and a killed tween never
	# emits finished — awaiting it would hang the panel forever.
	text_bg.modulate.a = 1.0
	_typing = true
	if _type_tween and _type_tween.is_valid():
		_type_tween.kill()
	_type_tween = create_tween()
	_type_tween.tween_property(narration, "visible_ratio", 1.0, TYPEWRITER_SECONDS)
	_type_tween.finished.connect(_on_typewriter_finished)


func _on_typewriter_finished() -> void:
	if not _typing:
		return
	_typing = false
	_busy = false
	# The last panel runs its own animated ending instead of waiting.
	if _index == PANEL_COUNT - 1 and not _ending_started:
		_ending_started = true
		_run_ending()


func _complete_text() -> void:
	if _type_tween and _type_tween.is_valid():
		_type_tween.kill()
	narration.visible_ratio = 1.0
	_on_typewriter_finished()


func _show_page_title(text: String) -> void:
	page_title.text = text
	if _page_title_tween and _page_title_tween.is_valid():
		_page_title_tween.kill()
	_page_title_tween = create_tween()
	_page_title_tween.tween_property(page_title, "modulate:a", 1.0, 0.5)
	_page_title_tween.tween_interval(PAGE_TITLE_SECONDS)
	_page_title_tween.tween_property(page_title, "modulate:a", 0.0, 0.6)


func _run_ending() -> void:
	# Short animated ending on the last panel: hold on the corridor,
	# push in toward the far end (the robot eyes), glitch sting, then
	# the end title and the hand-off to the medical bay.
	_busy = true
	await get_tree().create_timer(1.2).timeout
	if _finished:
		return
	if _burns_tween and _burns_tween.is_valid():
		_burns_tween.kill()
	var push := create_tween()
	push.set_parallel(true)
	push.tween_property(camera, "zoom", Vector2(1.7, 1.7), 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	push.tween_property(camera, "position", Vector2(0, -45), 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await push.finished
	if _finished:
		return
	audio.play("glitch")
	end_title.text = END_TITLE
	var show := create_tween()
	show.tween_property(end_title, "modulate:a", 1.0, 0.6)
	await get_tree().create_timer(END_TITLE_SECONDS).timeout
	_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	# Fade out, then start the new game: the player wakes in the
	# medical bay (MedbayMission.new_game_enabled, as Start does).
	var fade := create_tween()
	fade.tween_property(fade_rect, "modulate:a", 1.0, 0.6)
	await fade.finished
	MedbayMission.new_game_enabled = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")
