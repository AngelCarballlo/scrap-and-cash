extends RefCounted

# One portrait per pickup ID, baked from World._part by tools/render_parts.gd.
const PATH := "res://assets/parts/thumbs/%02d.png"

static func icon(part: int) -> Texture2D:
	return load(PATH % part)
