extends Node
## Last Signal — Main scene root (Phase 1). Loads Level 01.

@onready var audio: Node = $AudioManager


func _ready() -> void:
	print("LAST SIGNAL — Phase 10: Testing, Optimization, and Export")
	# No start_ambient() here: the ambient hum is panel-gated
	# (2026-12-01) — it only plays while a puzzle panel is open.
