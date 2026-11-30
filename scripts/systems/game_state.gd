extends Node
## Last Signal — GameState (Autoload), ORION lab puzzles (2026-12-01).
##
## Exactly the doc's design ("GameState (Autoload)"): the light order
## the anomaly emitted, which of the three lab puzzles are solved, and
## whether the player holds the keycard. Emits puzzle_solved(id) so the
## music layers and the HUD can react. The pure puzzle rules live in
## LabPuzzles (scripts/systems/lab_puzzles.gd); this node only holds
## the shared run state, the same way MedbayMission owns its stage.
## No autoload existed before this (project.godot had none); the
## medbay missions keep their own controller state and are untouched.

signal puzzle_solved(id: int)

var light_order: Array[String] = ["V", "G", "R"]
var solved := {1: false, 2: false, 3: false}
var has_keycard := false


func solve(id: int) -> void:
	solved[id] = true
	puzzle_solved.emit(id)


## Reset (tests / new game): all three puzzles unsolved, no keycard.
func reset_all() -> void:
	solved = {1: false, 2: false, 3: false}
	has_keycard = false
