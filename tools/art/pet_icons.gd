extends SceneTree
# Dev tool: paints the pet perk icons (art/powers/base--pet_<kind>.jpg, 512 px, the display size of power pictures)
# from the code-drawn pets (src/ui/pet_art.gd), so the perks need no AI art. Re-run after changing a pet's look.
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/art/pet_icons.gd
const PetArt = preload("res://src/ui/pet_art.gd")
const SIDE = 512
var frames = 0
var views = {}

class Icon extends Control:
	var kind = ""
	func _draw():
		var c = size / 2.0
		var aura = PetArt.AURA.get(kind, Color.WHITE)
		draw_rect(Rect2(Vector2.ZERO, size), Color("#05060f"))
		for i in range(24):   # a soft glow in the pet's colour behind it
			var f = i / 24.0
			draw_circle(c + Vector2(0, size.y * 0.04), size.x * (0.62 - f * 0.5), Color(aura.darkened(0.55).lerp(aura, f * 0.6), 0.06 + f * 0.03))
		for i in range(40):   # a few far stars
			var p = Vector2(fmod(i * 97.13, size.x), fmod(i * 61.7 + 23.0, size.y))
			draw_circle(p, 1.0 + (i % 3) * 0.6, Color(1, 1, 1, 0.12 + (i % 4) * 0.05))
		PetArt.draw(self, kind, Rect2(size * 0.08, size * 0.84), {"t": 1.3, "mood": "", "k": 0.0, "seed": 0.0, "still": true})

func _initialize():
	for kind in PetArt.KINDS:
		var sub = SubViewport.new()
		sub.size = Vector2i(SIDE, SIDE)
		sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var icon = Icon.new()
		icon.kind = kind
		icon.size = Vector2(SIDE, SIDE)
		sub.add_child(icon)
		root.add_child(sub)
		views[kind] = sub

func _process(_delta):
	frames += 1
	if frames == 4:
		for kind in views:
			var path = ProjectSettings.globalize_path("res://art/powers/base--pet_%s.jpg" % kind)
			views[kind].get_texture().get_image().save_jpg(path, 0.88)
			print("wrote ", path)
		quit()
	return false
