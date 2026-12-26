extends Node
# The whole of the little game that android-picture.yml puts on an emulator: it saves a picture in the gallery and opens
# the share sheet with src/save/picture_share.gd, exactly as the game does, and prints what came back.
const PictureShare = preload("res://src/save/picture_share.gd")

func _ready():
	await get_tree().create_timer(1.0).timeout
	var img = Image.create(1080, 1350, false, Image.FORMAT_RGB8)
	img.fill(Color("#7a1420"))
	img.fill_rect(Rect2i(90, 90, 900, 400), Color("#e2b85a"))
	print("PICTURE_CHECK api=%d can_share=%s picker=%s" % [PictureShare.api_level(), PictureShare.can_share(), PictureShare.needs_picker()])
	var r = PictureShare.save(img, PictureShare.file_name("Check"))
	print("PICTURE_CHECK save ok=%s text=%s" % [r["ok"], r["text"]])
	var again = PictureShare.save(img, PictureShare.file_name("Check"))   # the same name twice in one second
	print("PICTURE_CHECK again ok=%s" % again["ok"])
	var why = PictureShare.share(img, PictureShare.file_name("Check"), "Best hit: 47. Play the same run with code TEST")
	print("PICTURE_CHECK share ok=%s why=%s" % [why == "", why])
	print("PICTURE_CHECK done")
