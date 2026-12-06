extends "res://tools/playtest.gd"
# Music check (2026-12-06, Thomas: "test all areas where music does not work"): plays the release playtest route
# (tools/playtest.gd: tutorial, menus, codex, duo adventure, Worlds Beyond adventure) in the real game and listens to
# the music player every frame. It reports every stretch of more than MAX_QUIET seconds without music, where it
# happened, and then loops every track once around its loop point (mode "loops") to check that none goes quiet there.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/music_check.gd -- [only=a,b] [loops] [seed=N]
# "loops" alone (only=none loops) skips the route. Prints "MUSIC SILENT ..." lines and ends with
# "music check: N problems"; the exit code is the playtest errors plus the music problems.
# The Dummy audio driver plays streams in real time, so positions, loops and the finished signal behave as on a device.
const MAX_QUIET = 2.0          # seconds of silence before a stretch counts (crossfades and stingers are shorter)
const LOUD_DB = -45.0          # a player quieter than this counts as silent

var quiet = 0.0
var quiet_where = ""
var problems = []
var heard = {}                 # track id -> true
var stretches = 0
var watching = false
var music_done = false

func _process(delta):
	if ui == null or ui.music == null or not watching:
		return false
	var m = ui.music
	if m.volume <= 0 or not m.enabled:
		return false
	if m.current_track != "":
		heard[m.current_track] = true
	var loud = false
	for p in m._players:
		if p.playing and p.volume_db > LOUD_DB:
			loud = true
	if loud:
		_end_quiet()
	else:
		if quiet == 0.0:
			quiet_where = "%s (screen %s, key %s, track %s)" % [where, ui.screen, m.current_key, m.current_track]
		quiet += delta
	return false

func _end_quiet():
	if quiet > MAX_QUIET:
		stretches += 1
		problems.append("MUSIC SILENT %.1f s at %s" % [quiet, quiet_where])
		print(problems[-1])
	quiet = 0.0

func _route():
	await _frames(5)
	var st = ui.profile["settings"]
	st["enemy_pace"] = "fast"
	st["effects"] = "full"
	ui.profile["settings"]["music_volume"] = 60
	ui.profile["settings"]["muted"] = false
	ui.apply_settings()
	watching = true
	if not only.has("none"):
		await _route_steps()
	_end_quiet()
	if OS.get_cmdline_user_args().has("loops"):
		await _loops()
	watching = false
	_say("music check: heard %d tracks, %d loops, %d problems" % [heard.size(), ui.music.loops_made, problems.size()])
	for p in problems:
		_say("  " + p)
	quit(errors.size() + problems.size())

# Every looping track: start it, jump to just before its loop point and listen through the loop.
func _loops():
	var lib = ui.music_lib
	ui.show_menu()
	for id in ui.db.music:
		if not lib.loops(id):
			continue
		where = "loop of " + id
		var m = ui.music
		m.request("loopcheck:" + id, id)
		await _frames(3)
		var before = m.loops_made
		var p = m._players[m._active]
		if not p.playing:
			problems.append("MUSIC SILENT: %s did not start" % id)
			continue
		p.seek(max(0.0, m._loop_at - 1.0))
		var t = 0.0
		while m.loops_made == before and t < 6.0:
			await process_frame
			t += root.get_process_delta_time()
		if m.loops_made == before:
			problems.append("MUSIC NO LOOP: %s did not loop within 6 s of its loop point" % id)
			continue
		for i in range(90):   # listen 1.5 s past the loop
			await process_frame
		_end_quiet()
		var now = m._players[m._active]
		if not now.playing or now.get_playback_position() > m._loop_to + 4.0:
			problems.append("MUSIC LOOP WRONG: %s is at %.1f s after looping (should be near %.1f)" % [id, now.get_playback_position(), m._loop_to])
	print("looped every track")
