extends Button

func _ready() -> void:
	pressed.connect(_toggle)
	_refresh()

func _toggle() -> void:
	SoundFx.set_muted(not SoundFx.muted)
	_refresh()
	SoundFx.play(SoundFx.Cue.UI, 0.5)

func _refresh() -> void:
	icon = preload("res://artwork/mute.svg") if SoundFx.muted else preload("res://artwork/sound.svg")
	tooltip_text = "Turn sound on" if SoundFx.muted else "Mute sound"
	accessibility_name = tooltip_text
	if not text.is_empty():
		text = "Sound off" if SoundFx.muted else "Sound on"
