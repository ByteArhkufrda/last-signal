extends RefCounted
## Last Signal — Destiny Board adoption TEMPLATE.
##
## NOT wired into any room: this file only shows the contract a
## future room implements so the generic board
## (scripts/ui/destiny_board.gd — copy it into the room's folder)
## can show that room's objectives. Three steps to adopt:
##
## 1. Copy the board script into the room's folder
##    (e.g. scripts/levels/rooms/<room>/destiny_board_<room>.gd).
##    The board holds no room strings and no room logic — the copy
##    is verbatim; only this header comment changes.
## 2. Implement get_objectives() on the room's mission/data, with
##    exactly this shape — an Array of Dictionaries, one row per
##    puzzle/mission, in display order:
##      {"id": String, "title": String, "hint": String, "done": bool}
##    "id" is a stable key for tests; "title" is the row's main
##    line; "hint" is the smaller second line ("" hides it); "done"
##    ticks the row. Read "done" from state the room already
##    tracks — do not invent new tracking where state exists.
## 3. Hook it up in the room's mission controller (mirror the
##    medbay/lab missions): _build_board() in _ready (CanvasLayer
##    "DestinyBoardLayer", layer 2, board.closed → unfreeze the
##    player), show once on room entry, B (action "destiny_board")
##    toggles it in _physics_process, Esc/a close button closes it,
##    the player is frozen (input_frozen) while it is open, opening
##    a puzzle station closes it first, and the mission calls
##    board.refresh(get_objectives()) on every state change (or
##    connects GameState.puzzle_solved → refresh, like the lab).
##
## Example below: two dummy objectives, as a room would return them.

## The room's board title — kept in the mission, never in the board.
const BOARD_TITLE := "تابلوی سرنوشت — اتاق نمونه"


static func example_objectives() -> Array:
	return [
		{"id": "find_key", "title": "پیدا کردن کلید", "hint": "روی میز کنار در است", "done": false},
		{"id": "open_door", "title": "باز کردن در", "hint": "کلید را که داشتی، در باز می‌شود", "done": true},
	]
