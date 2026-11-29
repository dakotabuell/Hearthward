extends SceneTree
## Makes the Windows icon file the installer uses (packaging/windows/hearthward.ico) from the
## game's icon, icon.svg. Run it from the project folder after changing icon.svg:
##   tools/godot.sh --headless --script tools/make_icons.gd
## (Godot makes the game's own icons, for Windows, macOS and its window, from icon.svg as it
## exports, and the Linux package uses icon.svg as it is.)
##
## The icon is drawn afresh at each size, so the small ones stay crisp. Each is 32-bit colour
## with an alpha channel: the small ones as bitmaps, which every version of Windows and NSIS
## read, and the 256-pixel one as PNG, as Windows expects.

const SOURCE := "res://icon.svg"
const OUTPUT := "res://packaging/windows/hearthward.ico"
const SIZES: Array[int] = [16, 20, 24, 32, 40, 48, 64, 256]
## Sizes from this one up are stored as PNG.
const PNG_FROM := 256
## icon.svg's own size, in pixels.
const SVG_SIZE := 128.0


func _initialize() -> void:
	var svg := FileAccess.get_file_as_string(SOURCE)
	if svg.is_empty():
		printerr("Couldn't read %s" % SOURCE)
		quit(1)
		return
	var images: Array[PackedByteArray] = []
	for size in SIZES:
		var image := Image.new()
		var error := image.load_svg_from_string(svg, size / SVG_SIZE)
		if error != OK or image.get_width() != size or image.get_height() != size:
			printerr("Couldn't draw the icon at %d pixels: %s" % [size, error_string(error)])
			quit(1)
			return
		image.convert(Image.FORMAT_RGBA8)
		images.append(image.save_png_to_buffer() if size >= PNG_FROM else _bitmap(image))
	var ico := _icon_file(images)
	DirAccess.make_dir_recursive_absolute(OUTPUT.get_base_dir())
	var file := FileAccess.open(OUTPUT, FileAccess.WRITE)
	if file == null:
		printerr("Couldn't write %s: %s" % [OUTPUT, error_string(FileAccess.get_open_error())])
		quit(1)
		return
	file.store_buffer(ico)
	file.close()
	print("Drew %d sizes of the icon into %s (%d bytes)" % [SIZES.size(), OUTPUT, ico.size()])
	quit(0)


## An icon file: its header, an entry for each image, then the images.
func _icon_file(images: Array[PackedByteArray]) -> PackedByteArray:
	var header := PackedByteArray()
	header.resize(6 + 16 * images.size())
	header.encode_u16(0, 0)  # Reserved.
	header.encode_u16(2, 1)  # An icon (2 would be a cursor).
	header.encode_u16(4, images.size())
	var offset := header.size()
	for k in images.size():
		var size := SIZES[k]
		var entry := 6 + 16 * k
		header[entry] = size % 256  # 0 stands for 256.
		header[entry + 1] = size % 256
		header[entry + 2] = 0  # No palette.
		header[entry + 3] = 0
		header.encode_u16(entry + 4, 1)  # Colour planes.
		header.encode_u16(entry + 6, 32)  # Bits per pixel.
		header.encode_u32(entry + 8, images[k].size())
		header.encode_u32(entry + 12, offset)
		offset += images[k].size()
	var ico := header
	for image in images:
		ico.append_array(image)
	return ico


## An image as an icon bitmap: a BITMAPINFOHEADER (of twice the height, for the colour and the
## mask), the colour as blue, green, red and alpha, bottom row first, then a mask with a bit
## set for each fully see-through pixel, its rows padded to whole 32-bit words.
func _bitmap(image: Image) -> PackedByteArray:
	var w := image.get_width()
	var h := image.get_height()
	var rgba := image.get_data()
	var mask_row := ((w + 31) / 32) * 4
	var bitmap := PackedByteArray()
	bitmap.resize(40 + w * h * 4 + mask_row * h)
	bitmap.encode_u32(0, 40)
	bitmap.encode_s32(4, w)
	bitmap.encode_s32(8, h * 2)
	bitmap.encode_u16(12, 1)  # Planes.
	bitmap.encode_u16(14, 32)  # Bits per pixel.
	bitmap.encode_u32(16, 0)  # Uncompressed.
	bitmap.encode_u32(20, w * h * 4 + mask_row * h)
	var at := 40
	for y in range(h - 1, -1, -1):
		for x in w:
			var k := (y * w + x) * 4
			bitmap[at] = rgba[k + 2]
			bitmap[at + 1] = rgba[k + 1]
			bitmap[at + 2] = rgba[k]
			bitmap[at + 3] = rgba[k + 3]
			at += 4
	for y in range(h - 1, -1, -1):
		for x in w:
			if rgba[(y * w + x) * 4 + 3] == 0:
				bitmap[at + x / 8] |= 0x80 >> (x % 8)
		at += mask_row
	return bitmap
