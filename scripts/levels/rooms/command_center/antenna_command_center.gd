extends "res://scripts/levels/rooms/command_center/panel_command_center.gd"
## Last Signal — command_center antenna panel (puzzle 2, cc2).
##
## E next to it opens the popup with the wave puzzle (wave_command_center.gd:
## two sliders, frequency and amplitude, and a signal strength bar).
## The transmitter has to be repaired first: until the node "Transmitter"
## is solved the panel only says so (panel_command_center.gd keeps that
## order in open_puzzle()).

const WAVE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/wave_command_center.gd")
const POPUP_TITLE := "تنظیم آنتن"
const DONE_TEXT := "آنتن تنظیمه"
const SOLVED_LABEL := "آنتن تنظیمه"
const LOCKED_TEXT := "بدون فرستنده فایده نداره. اول فرستنده رو درست کن."
const SOLVED_MESSAGE := "آنتن تنظیم شد! حالا پیام رو بفرست."
const REQUIRES := "Transmitter"


func _init() -> void:
	interact_label = POPUP_TITLE
	popup_title = POPUP_TITLE
	done_text = DONE_TEXT
	solved_label = SOLVED_LABEL
	locked_text = LOCKED_TEXT
	solved_message = SOLVED_MESSAGE
	requires = REQUIRES


func _make_puzzle() -> Control:
	var wave: Control = WAVE_SCRIPT.new()
	wave.name = "Wave"
	return wave
