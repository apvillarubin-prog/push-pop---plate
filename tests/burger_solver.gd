extends RefCounted


static func layout(job: NativeCookingJob) -> Array:
	var result := []
	for stack in job.stacks:
		result.append(stack.layers())
	return result


static func solve(job: NativeCookingJob, target := -1) -> Array:
	var start := layout(job)
	var frontier := [start]
	var paths := {start: []}
	var index := 0
	while index < frontier.size():
		var state: Array = frontier[index]
		index += 1
		for source in state.size():
			if state[source] == Array(job.goal) and (target == -1 or source == target):
				return paths[state]
			if state[source].is_empty():
				continue
			for dest in state.size():
				if source == dest or (not state[dest].is_empty() and state[dest].back() <= state[source].back()):
					continue
				var next := state.duplicate(true)
				next[dest].append(next[source].pop_back())
				if target != -1 and dest != target and next[dest] == Array(job.goal):
					continue
				if not paths.has(next):
					paths[next] = paths[state] + [Vector2i(source, dest)]
					frontier.append(next)
	return []
