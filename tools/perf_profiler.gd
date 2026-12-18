extends SceneTree
# Dev tool: Godot's script profiler without the editor. It listens where the editor's debugger would, turns on the
# profiler of the game that connects, and when the game quits prints the functions that took the most time (own time,
# and time including what they call). Profiling slows calls down, so a function called very often looks bigger than
# it is: confirm a finding with plain timings (tools/perf_report.gd) before changing code.
#   godot --headless -s tools/perf_profiler.gd -- [port=6007] &      (TOPN=<n> lines, default 50; SLOWFRAME=<ms> also
#   names the functions inside every frame at least that long)
#   godot --remote-debug tcp://127.0.0.1:6007 --headless --path . --audio-driver Dummy -s tools/perf_report.gd -- only=battle
# Code that runs before the game's first frame (a tool's _initialize) is not seen: start the work a few frames later.
var server = TCPServer.new()
var peer: StreamPeerTCP
var buf = PackedByteArray()
var sigs = {}
var self_t = {}
var total_t = {}
var calls = {}
var frames = 0
var frame_ms = []
var port = 6007
var done = false

func _initialize():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("port="):
			port = int(a.substr(5))
	server.listen(port, "127.0.0.1")
	print("listening ", port)

func send(msg, data):
	var b = var_to_bytes([msg, 1, data])
	var l = PackedByteArray([0, 0, 0, 0])
	l.encode_u32(0, b.size())
	peer.put_data(l + b)

func _process(_d):
	if peer == null:
		if server.is_connection_available():
			peer = server.take_connection()
			peer.set_no_delay(true)
			send("profiler:servers", [true, [400]])
		return false
	peer.poll()
	if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		if not done:
			done = true
			report()
		return true
	var n = peer.get_available_bytes()
	if n > 0:
		var r = peer.get_data(n)
		buf.append_array(r[1])
	while buf.size() >= 4:
		var l = buf.decode_u32(0)
		if buf.size() < 4 + l:
			break
		var msg = bytes_to_var(buf.slice(4, 4 + l))
		buf = buf.slice(4 + l)
		handle(msg)
	return false

func handle(msg):
	var name = msg[0]
	var data = msg[2]
	if name == "debug_enter":
		print("BREAK: ", data)
		send("continue", [])
	elif name == "servers:function_signature":
		sigs[data[1]] = data[0]
	elif name == "servers:profile_frame":
		parse_frame(data)
	elif name == "output":
		for l in data[0] if data.size() > 0 and data[0] is Array else []:
			print("  game: ", l)


func parse_frame(d):
	frames += 1
	frame_ms.append(float(d[1]) * 1000.0)
	var n_servers = int(d[6])
	var idx = 7
	for s in range(n_servers):
		idx += 2 + int(d[idx + 1])
	var nf = int(d[idx]) / 5
	idx += 1
	var here = []
	for i in range(nf):
		var sig = d[idx]; var c = int(d[idx + 1]); var st = float(d[idx + 2]); var tt = float(d[idx + 3])
		idx += 5
		var key = sigs.get(sig, str(sig))
		self_t[key] = self_t.get(key, 0.0) + st
		total_t[key] = total_t.get(key, 0.0) + tt
		calls[key] = calls.get(key, 0) + c
		here.append([tt, st, c, key])
	# SLOWFRAME=<ms>: name the script functions of every frame at least that long (a one-off stall, not a sum)
	var slow = OS.get_environment("SLOWFRAME")
	if slow != "" and float(d[1]) * 1000.0 >= float(slow):
		here.sort_custom(func(a, b): return a[0] > b[0])
		print("slow frame %d: %.1f ms" % [frames, float(d[1]) * 1000.0])
		for h in here.slice(0, 12):
			print("   %8.1f total %8.1f self %6d calls  %s" % [h[0] * 1000, h[1] * 1000, h[2], h[3]])

func report():
	print("frames %d" % frames)
	var keys = self_t.keys()
	keys.sort_custom(func(a, b): return self_t[a] > self_t[b])
	print("--- top self time (ms) ---")
	for k in keys.slice(0, int(OS.get_environment("TOPN")) if OS.get_environment("TOPN") != "" else 50):
		print("%9.1f self %9.1f total %8d calls  %s" % [self_t[k] * 1000, total_t[k] * 1000, calls[k], k])
	keys.sort_custom(func(a, b): return total_t[a] > total_t[b])
	print("--- top total time (ms) ---")
	for k in keys.slice(0, int(OS.get_environment("TOPN")) if OS.get_environment("TOPN") != "" else 50):
		print("%9.1f total %9.1f self %8d calls  %s" % [total_t[k] * 1000, self_t[k] * 1000, calls[k], k])
	quit()
