extends RefCounted

const STEPS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


static func solve(puzzle: NativeTrayTrail) -> Array:
	var state := PackedInt32Array()
	state.resize(16)
	state.fill(-1)
	var target: Array[int] = []
	target.resize(9)
	var directions: Array[Vector2i] = []
	directions.resize(9)
	for tile in puzzle.tiles():
		if tile.id < 9:
			var cell: Vector2i = tile.cell
			state[cell.x + 4 * cell.y] = tile.id
			directions[tile.id] = tile.outgoing
			if tile.id == 0:
				target[0] = cell.x + 4 * cell.y
	for id in range(1, 9):
		var previous: Vector2i = directions[id - 1]
		target[id] = target[id - 1] + previous.x + 4 * previous.y
	var gap := puzzle.empty_cell()
	var empty := gap.x + gap.y * 4
	state[empty] = 9
	var pending := [[state, empty, []]]
	var seen := {Array(state): true}
	var index := 0
	while index < pending.size():
		var entry: Array = pending[index]
		index += 1
		var board: PackedInt32Array = entry[0]
		var hole: int = entry[1]
		var path: Array = entry[2]
		var complete := true
		for id in 9:
			if board[target[id]] != id:
				complete = false
				break
		if complete:
			return path
		var cell := Vector2i(hole % 4, hole / 4)
		for step in STEPS:
			var next: Vector2i = cell + step
			if not Rect2i(0, 0, 4, 4).has_point(next):
				continue
			var pos := next.x + 4 * next.y
			if board[pos] in [0, 8]:
				continue
			var moved := board.duplicate()
			moved[hole] = moved[pos]
			moved[pos] = 9
			var key := Array(moved)
			if not seen.has(key):
				seen[key] = true
				pending.append([moved, pos, path + [next]])
	return []
