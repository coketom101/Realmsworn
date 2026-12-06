extends SceneTree
# Tries the in-game updater (src/update/) against the real GitHub release page, without a build:
#   godot --headless --path . -s tools/update_check.gd -- [as=0.37] [kind=windows_zip|android] [download] [unpack]
#   ... -- as=0.39 kind=android auto=120    the automatic check (start-up, main menu) of a game that last checked 120
#                                           minutes ago and knew of nothing newer: prints whether it asks and offers
# "as" pretends the game is that version, so the latest release is offered. "download" fetches and checks the file
# (in user://update_check/), "unpack" also unpacks a Windows zip there (a fake game folder). Uses HTTPS_PROXY and
# CA_BUNDLE (or ~/.ccr/ca-bundle.crt) when set, for cloud containers. Prints what a player would see.
const Updater = preload("res://src/update/updater.gd")
const UpdateService = preload("res://src/update/update_service.gd")

func _initialize():
	_run.call_deferred()

func _run():
	var args = {}
	for a in OS.get_cmdline_user_args():
		var kv = str(a).split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var root = "user://update_check"
	Updater.remove_tree(root)
	DirAccess.make_dir_recursive_absolute(root.path_join("game"))
	Updater.state_path = root.path_join("update_state.json")
	var u = UpdateService.new(args.get("as", "0.37"), args.get("kind", "windows_zip"))
	u.install_dir = ProjectSettings.globalize_path(root.path_join("game"))
	var proxy = OS.get_environment("HTTPS_PROXY")
	if proxy != "":
		var hostport = proxy.split("://")[-1].split("@")[-1].trim_suffix("/").split(":")
		u.proxy = [hostport[0], int(hostport[1]) if hostport.size() > 1 else 80]
		var bundle = OS.get_environment("CA_BUNDLE")
		if bundle == "":
			bundle = OS.get_environment("HOME").path_join(".ccr/ca-bundle.crt")
		var cert = X509Certificate.new()
		if FileAccess.file_exists(bundle) and cert.load(bundle) == OK:
			u.tls_options = TLSOptions.client(cert)
	root_node().add_child(u)
	u.changed.connect(func(): print("[%s] %s" % [u.phase, u.message]))
	if args.has("auto"):
		Updater.save_state({"last_check": Time.get_unix_time_from_system() - float(args["auto"]) * 60.0})
		var started = u.auto_check(true)
		print("automatic check %s minutes after the last one: %s" % [args["auto"], "asks GitHub (quiet: %s)" % u.quiet() if started else "not due, nothing asked"])
	else:
		u.check(true)
	while u.busy():
		await process_frame
	var rel = u.offer(true)
	if args.has("auto"):
		print("main menu offer: ", "none" if u.offer().is_empty() else "UPDATE AVAILABLE, Realmsworn " + str(u.offer()["version"]))
		quit(0)
		return
	print("offer: ", "none" if rel.is_empty() else "%s, file %s, notes:\n%s" % [rel["version"], Updater.asset_name(rel, u.kind), Updater.notes_preview(rel["notes"])])
	if args.has("download") and not rel.is_empty():
		var t0 = Time.get_ticks_msec()
		var last = -1
		u.download()
		while u.busy():
			if u.phase == "unpacking" and not args.has("unpack"):
				break
			var p = int(u.progress() * 10)
			if p != last:
				last = p
				print("  ", u.status_text())
			await process_frame
		print("download done in %.1f s: phase %s, file %s" % [(Time.get_ticks_msec() - t0) / 1000.0, u.phase, u.file_path])
		while u.busy():
			await process_frame
		print("final: [%s] %s" % [u.phase, u.message])
		if u.phase == "ready" and u.kind == "windows_zip":
			var files = Updater.list_files(Updater.stage_root(u.install_dir).path_join("new"))
			print("unpacked %d files, game exe %s" % [files.size(), Updater.game_exe(files)])
	quit(0)

func root_node() -> Node:
	return root
