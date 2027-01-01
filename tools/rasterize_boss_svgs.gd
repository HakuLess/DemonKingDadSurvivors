extends SceneTree


func _init() -> void:
	var boss_ids := ["frost_warden", "black_drake", "wailing_colossus", "doomsday_arbiter"]
	for bid in boss_ids:
		var svg_path := ProjectSettings.globalize_path("res://assets/portraits/svg/%s.svg" % bid)
		var out_raw := ProjectSettings.globalize_path("res://assets/portraits/%s.png" % bid)
		var svg_text := FileAccess.get_file_as_string(svg_path)
		if svg_text.is_empty():
			push_error("Missing SVG: " + svg_path)
			quit(1)
			return
		var img := Image.new()
		var err := img.load_svg_from_string(svg_text, 1.5) # 900x1200 supersampled
		if err != OK:
			push_error("Failed load_svg_from_string for %s: %d" % [bid, err])
			quit(1)
			return
		img.resize(480, 640, Image.INTERPOLATE_LANCZOS)
		img.save_png(out_raw)
		print("Rasterized SVG via Godot ThorVG: ", out_raw)
	quit(0)
