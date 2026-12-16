extends SceneTree
## Periodic wave packets and lacy foam, baked once, not on a player's device.
## Rebuild: godot --headless --path . -s tools/bake_surf.gd

const SIDE := 256
const CELLS := 16
var sites := PackedVector2Array()

func _initialize():
	var rng := RandomNumberGenerator.new()
	rng.seed = 14067
	for i in CELLS*CELLS:
		sites.append(Vector2(rng.randf_range(.1,.9),rng.randf_range(.1,.9)))
	var image := Image.create(SIDE,SIDE,false,Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var uv := Vector2(x,y)/SIDE
			var p := uv*TAU
			# A long swell breaks into several offset shoulders. Integer
			# frequencies ensure opposite edges meet in all four channels.
			var a := p.y*4.+p.x+.85*sin(p.x*3.-p.y)+.41*sin(p.x*5.+p.y*2.)
			var b := p.y*7.-p.x*2.+1.06*sin(p.x*2.+p.y)+.68*sin(p.x*4.-p.y)
			var c := p.y*9.+p.x*4.+.72*sin(p.x*7.+p.y*2.)
			var height := .50+.24*sin(a)+.16*sin(b)+.10*sin(c)
			var slope := .50+.22*cos(a)+.17*cos(b)+.11*cos(c)
			var grain := .50+.23*sin(p.y*13.+p.x*3.+1.38*sin(b))+.16*sin(p.y*17.-p.x*5.+sin(c))+.11*sin(p.y*22.+p.x*8.)
			var froth := _foam(uv*CELLS+Vector2(sin(c),cos(b))*.34)
			image.set_pixel(x,y,Color(height,slope,grain,froth))
	image.generate_mipmaps()
	var sea := ImageTexture.create_from_image(image)
	var result := ResourceSaver.save(sea,"res://assets/parts/surf.res",ResourceSaver.FLAG_COMPRESS)
	print("Surf: ",error_string(result))
	quit(result)

func _foam(p: Vector2) -> float:
	var cell := Vector2i(p.floor())
	var first := 4.
	var second := 4.
	for y in range(cell.y-1,cell.y+2):
		for x in range(cell.x-1,cell.x+2):
			var site := sites[posmod(x,CELLS)+CELLS*posmod(y,CELLS)]
			var d := p.distance_squared_to(Vector2(x,y)+site)
			second = minf(second,maxf(d,first))
			first = minf(first,d)
	return 1.-smoothstep(.0,.44,sqrt(second)-sqrt(first))
