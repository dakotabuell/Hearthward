extends Node
## Measures the game's heavy work on every map size, so a change that slows it down shows
## up straight away:
##   tools/godot.sh --headless res://tests/benchmark.tscn
## For each size it prints how long a world takes to make, get ready and draw (the world
## scene does these in the background), and how many animals and people live on it. Then it runs the
## clock at the fastest game speed, a frame at a time at 60 frames a second, as the game
## does, and prints what a day costs, the cost of the simulation in a frame on average and
## at worst, and how much of one CPU core it needs. Timings vary from run to run and
## machine to machine, so compare runs on the same machine. Redraw times leave out
## uploading the texture to the GPU, which headless runs skip.

const SEED := 1234
const YEARS := 2
const FRAMES_PER_SECOND := 60.0


func _ready() -> void:
	await get_tree().process_frame
	print("Benchmark: seed %d, %d years of simulation per map size" % [SEED, YEARS])
	for size: WorldSettings.Size in WorldSettings.Size.values():
		_measure(size)
	get_tree().quit()


func _measure(size: WorldSettings.Size) -> void:
	var settings := WorldSettings.new()
	settings.world_seed = SEED
	settings.size = size
	var started := Time.get_ticks_usec()
	var world := WorldGenerator.generate(settings)
	var generate_ms := _ms_since(started)
	started = Time.get_ticks_usec()
	WorldSimulation.prepare(world)
	var prepare_ms := _ms_since(started)
	var terrain := TerrainLayer.new()
	terrain.material = ShaderMaterial.new()
	started = Time.get_ticks_usec()
	terrain.draw_world(world)
	var draw_ms := _ms_since(started)

	var fastest: float = World.DAYS_PER_SECOND[World.DAYS_PER_SECOND.size() - 1]
	var frame_days := fastest / FRAMES_PER_SECOND
	var frames := ceili(YEARS * WorldData.DAYS_PER_YEAR / frame_days)
	var frame_times := PackedFloat32Array()
	var redraw_total := 0.0
	var redraw_worst := 0.0
	var redrawn := 0
	for frame in frames:
		started = Time.get_ticks_usec()
		WorldSimulation.advance(world, frame_days)
		frame_times.append(_ms_since(started))
		world.wildlife.changed.clear()  # Nothing draws the animals or people here.
		world.people.changed.clear()
		redrawn += world.changed_tiles.size()
		started = Time.get_ticks_usec()
		terrain.redraw_changed_tiles()
		var redraw_ms := _ms_since(started)
		redraw_total += redraw_ms
		redraw_worst = maxf(redraw_worst, redraw_ms)
	terrain.free()

	var sim_total := 0.0
	for ms in frame_times:
		sim_total += ms
	var sorted := frame_times.duplicate()
	sorted.sort()
	var days := frames * frame_days
	var core_share := (sim_total + redraw_total) / 1000.0 / (frames / FRAMES_PER_SECOND)
	var animals := 0
	for count in world.wildlife.counts:
		animals += count
	print("%-6s %d × %d: generate %.0f ms, get ready %.0f ms, draw %.0f ms; %d animals and %d people in %d bands after %d years" % [
		WorldSettings.Size.keys()[size].capitalize(), world.size.x, world.size.y, generate_ms, prepare_ms, draw_ms,
		animals, world.people.count, world.towns.count(), YEARS])
	print("       a day: %.2f ms; at %d days a second, %.0f frames a second: %.2f ms a frame on average, %.2f ms at worst (99%% under %.2f ms)" % [
		sim_total / days, fastest, FRAMES_PER_SECOND, sim_total / frames, sorted[sorted.size() - 1],
		sorted[int(sorted.size() * 0.99)]])
	print("       redrawing changed tiles: %.2f ms a frame on average (%.0f tiles), %.2f ms at worst; %.1f%% of one core in all" % [
		redraw_total / frames, float(redrawn) / frames, redraw_worst, core_share * 100.0])


func _ms_since(started: int) -> float:
	return (Time.get_ticks_usec() - started) / 1000.0
