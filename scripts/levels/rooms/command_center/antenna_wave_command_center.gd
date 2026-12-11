extends "res://scripts/levels/rooms/command_center/wave_command_center.gd"
## Last Signal — command_center antenna puzzle with its channel (cc8).
##
## The wave puzzle (wave_command_center.gd, untouched) as the antenna panel
## builds it: the same oscilloscope and knobs, and the antenna's channel
## always at the end of the one status line («... — کانال ۷»), so the player
## can read it while tuning. The channel is the answer of the third sentence
## of the emergency message. `status_text` keeps the wave's own text; only
## the label it is shown in gets the channel added.

const CHANNEL_TEXT := "کانال %s"

## The antenna's channel (0 = none: nothing is added to the status line).
var channel: int = 0


## Gives the puzzle a channel and shows it.
func set_channel(number: int) -> void:
	channel = number
	_refresh_status()


## «کانال ۷»: the channel as the status line shows it.
func channel_text() -> String:
	return CHANNEL_TEXT % STYLE.fa(channel)


func _refresh_status() -> void:
	super()
	if _status_label != null and channel > 0:
		_status_label.text = "%s — %s" % [status_text, channel_text()]
