extends SceneTree

const SOURCE_TEXTURES := [
	"castle_stone",
	"dark_timber",
	"glade_grass",
	"glade_path",
	"tiberius_sand",
]


func _initialize() -> void:
	for texture_name in SOURCE_TEXTURES:
		var source_path := "res://assets/textures/%s.png" % texture_name
		var destination_path := "res://assets/textures/%s_normal.png" % texture_name
		var image := Image.load_from_file(source_path)
		if image == null or image.is_empty():
			push_error("Unable to load %s" % source_path)
			quit(1)
			return
		image.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		var normal_image := _height_to_normal(image, 5.2)
		var error := normal_image.save_png(destination_path)
		if error != OK:
			push_error("Unable to save %s: %s" % [destination_path, error_string(error)])
			quit(1)
			return
		print("NORMAL_MAP_GENERATED ", destination_path)
	quit(0)


func _height_to_normal(source: Image, strength: float) -> Image:
	var width := source.get_width()
	var height := source.get_height()
	var result := Image.create(width, height, false, Image.FORMAT_RGB8)
	for y in range(height):
		var up_y := wrapi(y - 1, 0, height)
		var down_y := wrapi(y + 1, 0, height)
		for x in range(width):
			var left_x := wrapi(x - 1, 0, width)
			var right_x := wrapi(x + 1, 0, width)
			var height_left := _luminance(source.get_pixel(left_x, y))
			var height_right := _luminance(source.get_pixel(right_x, y))
			var height_up := _luminance(source.get_pixel(x, up_y))
			var height_down := _luminance(source.get_pixel(x, down_y))
			var normal := Vector3(
				(height_left - height_right) * strength,
				(height_up - height_down) * strength,
				1.0
			).normalized()
			result.set_pixel(
				x,
				y,
				Color(normal.x * 0.5 + 0.5, normal.y * 0.5 + 0.5, normal.z * 0.5 + 0.5)
			)
	return result


func _luminance(color: Color) -> float:
	return color.r * 0.2126 + color.g * 0.7152 + color.b * 0.0722
