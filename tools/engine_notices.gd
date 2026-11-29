extends SceneTree
## Writes the Godot Engine's license, and the copyright and license of every third-party
## library built into it, to a text file, to ship beside each build (see
## THIRD-PARTY-NOTICES.md). They come from the engine itself, so they always match the
## pinned version. tools/export.sh runs it:
##   tools/godot.sh --headless --script tools/engine_notices.gd -- <output file>


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Usage: tools/godot.sh --headless --script tools/engine_notices.gd -- <output file>")
		quit(2)
		return
	var lines := PackedStringArray()
	lines.append("Godot Engine %s" % Engine.get_version_info().string)
	lines.append("")
	lines.append(Engine.get_license_text().strip_edges())
	lines.append("")
	lines.append("")
	lines.append("Godot Engine is built with these components, under these licenses:")
	for component: Dictionary in Engine.get_copyright_info():
		lines.append("")
		lines.append(component.name)
		for part: Dictionary in component.parts:
			for owner: String in part.copyright:
				lines.append("  Copyright (c) " + owner)
			lines.append("  License: " + part.license)
	var licenses := Engine.get_license_info()
	for license: String in licenses:
		lines.append("")
		lines.append("")
		lines.append("License: " + license)
		lines.append("")
		lines.append((licenses[license] as String).strip_edges())
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		printerr("Couldn't write %s: %s" % [args[0], error_string(FileAccess.get_open_error())])
		quit(1)
		return
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("Wrote the engine's licenses to " + args[0])
	quit(0)
