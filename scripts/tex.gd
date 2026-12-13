extends RefCounted
class_name Tex
## Runtime PNG loader (avoids editor import dependency).


static func load_texture(path: String) -> ImageTexture:
	var img := Image.new()
	var err := img.load(path)
	if err != OK:
		push_warning("Failed to load texture: %s (%s)" % [path, error_string(err)])
		return null
	return ImageTexture.create_from_image(img)


static func sprite_from(path: String, centered: bool = true) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = load_texture(path)
	spr.centered = centered
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return spr
