extends Node3D
## Static practicals for the compatibility renderer. Puzzle lights still belong to their machinery.
const S := preload("res://scripts/siding.gd")
var fill:=OmniLight3D.new()
var bounce:=OmniLight3D.new()
var practical:=OmniLight3D.new()

func _init() -> void:
	name="WorkshopLighting"
	fill.name="EntryFill"
	bounce.name="SideBounce"
	practical.name="Practical"
	for lamp in [fill,bounce,practical]:
		lamp.shadow_enabled=false
		add_child(lamp)
	_place(fill,Vector3(0,3.6,2.4),"#ffe6be",1.66,6.4)

func configure(id:int) -> void:
	_place(fill,Vector3(0,3.6,2.4),"#ffe6be",1.66,6.4)
	match id:
		S.GRID:
			# Cool service strips above the two banks, neutral across the aisle.
			_place(bounce,Vector3(-3.31,2.35,-1.93),"#c9efda",1.58,5.25)
			_place(practical,Vector3(3.21,2.39,-1.61),"#a7d8f0",1.33,4.85)
		S.LOFT:
			# Side opening onto the quay and task lamp fitted under the hoist.
			_place(bounce,Vector3(-3.10,2.55,-.58),"#b8daef",1.52,5.52)
			_place(practical,Vector3(2.35,2.66,-1.62),"#ffcc91",1.39,4.24)
		S.ORE:
			# The built-in amber caged lamp lights the ditch under the rollers;
			# it is not the indication of success. Spare cold fill on the rock.
			_place(practical,Vector3(0,1.72,-2.62),"#ffbc74",1.45,3.2)
			_place(bounce,Vector3(-2.38,3.45,-1.62),"#a5cbef",1.40,6.15)
		S.STEAM:
			# Local glow on furnace metal and cool edge at the delivery pipe.
			_place(practical,Vector3(-1.27,1.52,-.72),"#ffc58d",1.13,3.55)
			_place(bounce,Vector3(2.61,2.62,-1.75),"#c1e1ea",1.45,5.51)
		S.LIGHT:
			# Cool daylight from the left glazing, neutral bounce at the back
			# right. The center lens remains dark until it is aligned.
			_place(bounce,Vector3(-2.58,1.92,-3.02),"#8cceff",1.88,5.35)
			_place(practical,Vector3(2.31,3.05,-1.37),"#dbebf3",1.28,5.2)
		S.WEATHER:
			# High clouded daylight from the panoramic glazing.
			_place(bounce,Vector3(-1.77,2.48,-3.05),"#a7d9ff",1.82,5.85)
			_place(practical,Vector3(2.39,3.2,-1.21),"#d5e8e9",1.22,5.35)
		S.SALT:
			# The white mineral bed returns diffuse pale light to the hopper.
			_place(bounce,Vector3(-2.25,1.28,-1.79),"#d9eef4",1.29,4.54)
			_place(practical,Vector3(1.81,3.21,-2.18),"#f7dec0",1.53,5.62)
		S.REED:
			# Daylight through the cutaway; the right hand deck lantern
			# and the west shutters both have physical counterparts.
			_place(fill,Vector3(.34,3.10,3.08),"#dcf2ea",1.58,6.1)
			_place(bounce,Vector3(-3.05,1.96,-1.55),"#9ed0c3",1.40,5.25)
			_place(practical,Vector3(2.76,1.98,1.48),"#ffd69b",1.39,4.35)
		_:
			_place(bounce,Vector3(-2.64,3.64,-2.07),"#79c8ff",1.78,6.86)
			_place(practical,Vector3(2.72,3.4,-2.21),"#ffbb73",1.26,5.8)

func _place(lamp:OmniLight3D,at:Vector3,tint:String,energy:float,reach:float) -> void:
	lamp.position=at
	lamp.light_color=Color(tint)
	lamp.light_energy=energy
	lamp.omni_range=reach
