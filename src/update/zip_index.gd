extends RefCounted
# Reads a big zip file by its own list of entries. Godot's ZIPReader looks for every file from the start of that list
# (0.4 ms for the first file of the 3.3 Windows zip, 130 ms for the last of its 33,000), so unpacking an update took
# the square of the number of files. Here the list is read once and every file is then one jump away.
#
#   var zip = ZipIndex.new()
#   if zip.open(path):          # false: not a zip this can read (too big, damaged): use ZIPReader
#       for name in zip.names: var bytes = zip.read(name)      # null = damaged
#
# Reads what release.yml and `zip` write: stored and deflated entries, below 4 GB and 65,535 files, no password.

const END = 0x06054b50      # "end of the list" record
const ENTRY = 0x02014b50    # one line of the list
const LOCAL = 0x04034b50    # the header in front of a file's data

var names = []
var _at = {}                # name -> [method, crc, packed size, size, offset of its local header]
var _file = null

func open(path) -> bool:
	_file = FileAccess.open(path, FileAccess.READ)
	if _file == null:
		return false
	# The end record is the last 22 bytes, or further up when the zip has a comment (at most 65,535 bytes).
	var length = _file.get_length()
	var tail_size = mini(length, 22 + 65535)
	_file.seek(length - tail_size)
	var tail = _file.get_buffer(tail_size)
	var end = -1
	for i in range(tail.size() - 22, -1, -1):
		if tail[i] == 0x50 and tail.decode_u32(i) == END:
			end = i
			break
	if end < 0:
		return false
	var count = tail.decode_u16(end + 10)
	var list_size = tail.decode_u32(end + 12)
	var list_at = tail.decode_u32(end + 16)
	if count == 0xFFFF or list_at == 0xFFFFFFFF or list_at + list_size > length:
		return false
	_file.seek(list_at)
	return _read_list(_file.get_buffer(list_size), count)

func _read_list(list, count) -> bool:
	var p = 0
	for i in count:
		if p + 46 > list.size() or list.decode_u32(p) != ENTRY:
			return false
		var flags = list.decode_u16(p + 8)
		var method = list.decode_u16(p + 10)
		var name_size = list.decode_u16(p + 28)
		var next = p + 46 + name_size + list.decode_u16(p + 30) + list.decode_u16(p + 32)
		if next > list.size() or flags & 1 or not method in [0, 8]:
			return false
		var name = list.slice(p + 46, p + 46 + name_size).get_string_from_utf8()
		if not _at.has(name):
			names.append(name)
		_at[name] = [method, list.decode_u32(p + 16), list.decode_u32(p + 20), list.decode_u32(p + 24), list.decode_u32(p + 42)]
		p = next
	return true

# The file's bytes, or null when the zip is damaged there.
func read(name) -> Variant:
	if not _at.has(name):
		return null
	var e = _at[name]
	_file.seek(e[4])
	var head = _file.get_buffer(30)
	if head.size() < 30 or head.decode_u32(0) != LOCAL:
		return null
	_file.seek(e[4] + 30 + head.decode_u16(26) + head.decode_u16(28))
	var packed = _file.get_buffer(e[2])
	if packed.size() != e[2]:
		return null
	if e[0] == 0:
		return packed
	if e[3] == 0:
		return PackedByteArray()
	# A deflated entry is a gzip file without its first and last bytes: put them on and Godot unpacks it (and checks
	# the CRC).
	var gz = PackedByteArray([0x1f, 0x8b, 8, 0, 0, 0, 0, 0, 0, 3])
	gz.append_array(packed)
	var ends = PackedByteArray()
	ends.resize(8)
	ends.encode_u32(0, e[1])
	ends.encode_u32(4, e[3])
	gz.append_array(ends)
	var out = gz.decompress(e[3], FileAccess.COMPRESSION_GZIP)
	return out if out.size() == e[3] else null

func close():
	_file = null
