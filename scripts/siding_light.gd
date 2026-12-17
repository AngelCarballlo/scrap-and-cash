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
			_place(bounce,Vector3(-3.60,2.16,-.93),"#d8dcc7",1.53,5.52)
			_place(practical,Vector3(3.34,2.14,-1.61),"#f6c68b",1.43,4.42)
		S.ORE:
			# Cool northlights separate the drive gallery from the
			# amber chute. The cupola glow is built into its grate.
			_place(practical,Vector3(0,1.71,-2.46),"#f9b37a",1.43,3.54)
			_place(bounce,Vector3(-2.91,2.68,-2.18),"#a8d7e5",1.65,5.70)
		S.STEAM:
			# Warm firebox on the left, enamel task light above the return grate.
			_place(practical,Vector3(-2.04,1.07,.26),"#ffc58d",1.36,3.55)
			_place(bounce,Vector3(2.64,1.86,-3.47),"#c1e1ea",1.65,5.51)
		S.LIGHT:
			# Sea-light through the faceted top glazing contrasts with the
			# amber ladder and the retained entry fill in the low annex.
			_place(bounce,Vector3(-2.64,4.92,-3.37),"#8ed7e9",1.88,5.35)
			_place(practical,Vector3(1.48,5.33,-2.92),"#ffe2a6",1.28,5.2)
		S.WEATHER:
			# Diffuse snow through the four panes, warm task lamp in the cabin.
			_place(bounce,Vector3(2.45,3.7,-.85),"#bfdeff",1.54,5.75)
			_place(practical,Vector3(-1.28,1.96,.25),"#ffcf94",1.38,4.15)
		S.SALT:
			# Deep shutter light in the plaster mill, direct sun over the open drying deck.
			_place(bounce,Vector3(-2.52,2.06,-2.28),"#d9eef4",1.26,5.28)
			_place(practical,Vector3(4.55,3.01,1.43),"#f7dec0",1.63,5.16)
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
