extends SceneTree
# Writes the made-in-code sounds to .wav files so they can be heard outside the game (a listening page, a check by
# ear). Usage: godot --headless --path . -s tools/sfx/render_preview.gd -- <out dir> [all]
# Writes <out>/list.json ([{file, group, name, note}]) and one .wav per sound: every region/set accent, one champion
# sting and level-up sting per region/set, the code-made extras, and every keyword ("all") or the first 40.
const Sound = preload("res://src/ui/sound.gd")
const SoundMap = preload("res://src/ui/sound_map.gd")
const Synth = preload("res://src/ui/sound_synth.gd")

var out_dir = ""
var listed = []

func _init():
	var args = OS.get_cmdline_user_args()
	if args.is_empty():
		print("usage: -- <out dir> [all]")
		quit(1)
		return
	out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var data = SoundMap.data()
	for key in data.get("themes", {}):
		var t = data["themes"][key]
		_save("theme", t["name"] + " card accent", SoundMap.accent(t["name"]), "theme_" + key.replace(" ", "_"))
	var by_theme = {}
	for card in data.get("champions", {}):
		var th = str(data["champions"][card]["theme"])
		if not by_theme.has(th):
			by_theme[th] = card
	for th in by_theme:
		var card = by_theme[th]
		_save("champion", "%s (%s) sting" % [card, th], SoundMap.champion_sting(card), "champ_" + card.replace(":", "_"))
		_save("champion", "%s level-up sting" % card, SoundMap.level_sting(card), "champup_" + card.replace(":", "_"))
	var kws = data.get("keywords", {}).keys()
	kws.sort()
	var n = 0
	for id in kws:
		var r = SoundMap.keyword(id)
		if r.has("clip"):
			_save_samples("keyword", "%s (hand-made)" % id, Sound.samples(r["clip"]), "kw_" + id.replace(":", "_"))
		else:
			_save("keyword", "%s (%s)" % [id, r.get("v", "")], r, "kw_" + id.replace(":", "_"))
		n += 1
		if n >= 40 and not args.has("all"):
			break
	for name in Sound.EXTRA_NAMES:
		_save_samples("extra", name, Sound.samples(name), "extra_" + name)
	var f = FileAccess.open(out_dir + "/list.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(listed, " "))
	f.close()
	print("wrote %d sounds to %s" % [listed.size(), out_dir])
	quit(0)

func _save(group, label, recipe, file):
	if recipe.is_empty():
		return
	_write(group, label, Synth.render_bytes(recipe), Synth.RATE, file)

func _save_samples(group, label, data, file):
	var bytes = PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in range(data.size()):
		bytes.encode_s16(i * 2, int(clamp(data[i], -1.0, 1.0) * 32000.0))
	_write(group, label, bytes, Sound.RATE, file)

func _write(group, label, bytes, rate, file):
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	wav.save_to_wav(out_dir + "/" + file + ".wav")
	listed.append({"file": file + ".wav", "group": group, "name": label})
