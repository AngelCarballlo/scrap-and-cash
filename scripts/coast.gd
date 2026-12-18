extends RefCounted

const RIDGE := Rect2(4.,-57.,10.,15.35)
const PASS := Vector2(8.,-41.65)
const WIDTH := 14.2
const SOUTH := 12.25
const CRANE := Vector2(-4.3,-38.5)
const CRANE_RETURN := Vector2(39.,-8.5)
const DISPATCH := Vector2(1.70,-23.65)
const RELAY_COMPONENT := 2
const BARGE_MOOR := Vector2(-3.1,-40.65)
const BARGE_LOCKER := Vector2(-3.1,-44.18)
const BARGE_HALF_WIDTH := .93
const BARGE_END := -44.98
const BARGE_ANCHOR := 21
const BARGE_SPARES_KG := 15

static func barge_lane(x: float) -> bool:
	return absf(x-BARGE_MOOR.x)<=BARGE_HALF_WIDTH+.001

# Point and territory. First four are also the crane progression components.
enum Cache { JUMP_COIL=12, MOTOR_GEAR=13 }
const FIRST_JUMP_CACHE := Cache.JUMP_COIL
const MagneticStore := preload("res://scripts/wrecks.gd")
enum MarineCache { GOVERNOR=14, BEACON, VANE, KEEL, FILTER }
const PLATFORM_HEIGHT := .72
const CORRAL := Rect2(-22.2,13.85,2.4,2.3)
const CORRAL_PANELS := [Rect2(-22.34,13.71,2.68,.14), Rect2(-22.34,16.15,2.68,.14), Rect2(-22.34,13.85,.14,2.3), Rect2(-19.8,13.85,.14,2.3)]
const JUMP_PLATFORM := Rect2(66.2,-13.,2.8,2.4)
const CACHES := [
	[Vector2(-11.74,7.62),0],
	[Vector2(-57,-6),1],
	[Vector2(54.,-14.),2],
	[Vector2(11.0,-34.0),3],
	[Vector2(10.3,9.3),0],
	[MagneticStore.LOCKER,1],
	[Vector2(49.,6.),2],
	[Vector2(-44.,-40.),3],
	[Vector2(12.,-55.),3],
	[Vector2(-11.,-54.),3],
	[Vector2(37.,-17.),2],
	[Vector2(48.,-56.),3],
	[Vector2(-21.,15.),0],
	[Vector2(67.6,-11.8),2],
	# Append only: the bits in salvage are also the permanent boat upgrades.
	[Vector2(-40.55,30.75),3],
	[Vector2(57.9,31.9),3],
	[Vector2(-9.1,-73.8),3],
	[Vector2(-40.25,-73.55),3],
	[Vector2(-10.8,32.4),3],
]
# Stable cache indexes double as permanent discovery flags in old and new saves.
const CACHE_NAMES := [
	"Rodamientos de carga","Regulador de prensa","Relé del muelle","Acople magnético",
	"Servomotor ligero","Núcleo magnético","Celda de guardia","Reactor auxiliar",
	"Cucharón eficiente","Bomba de extracción","Garras de tracción","Pinza de caudal",
	"Bobina de salto","Marcha larga",
	"Regulador de caldera","Baliza de recalada","Veleta de deriva","Quilla de salina","Filtro de juncos",
]
const CACHE_REWARDS := [
	"Menos lastre · pieza de grúa","Prensa +10% · pieza de grúa",
	"Extrae un 10% antes · grúa","Imán +10 cm · pieza de grúa",
	"+0,60 m/s a pie","Imán +28 cm","+2 energía/s por la noche","Armas: −8% de consumo",
	"Pala: −15% de gasto · plano","Barco: +15% extracción · plano",
	"+8 pt en barro · plano de moto","Extrae +15% · plano de pinza",
	"Botas: +45% de velocidad de carga","Moto: +20% de velocidad",
	"Barco: +20% de aceleración","Venta naval +12%","Barco: +20% de giro",
	"La carga frena la mitad","Barco: +10% de velocidad",
]
const CACHE_COLORS := ["#e6b35b","#e6b35b","#e6b35b","#e6b35b","#79b1a3","#78cbd0","#aa92da","#dc8b67","#bd81db","#78cbd0","#aa92da","#bd81db","#ebbc70","#ebbc70",
	"#e99651","#dbe0c6","#7bc4c8","#df95b3","#79b1a3"]
const CACHE_FAMILY := ["basic","industrial","tech","industrial","basic","industrial","tech","rare","rare","tech","tech","rare","industrial","tech",
	"industrial","tech","tech","rare","industrial"]
const CACHE_TOOL := [0,0,0,0,0,0,0,0,3,3,2,3,0,0,0,0,0,0,0]
const PARTS := [
	["Chapa plegada",2,9,0,.24],["Cobre pelado",2,14,0,.32],["Aislador",1,7,0,.25],
	["Válvula",4,36,1,.62],["Muelle",3,24,1,.53],["Engranaje",4,35,1,.64],
	["Hélice",6,68,2,.80],["Cojinete",3,32,2,.58],["Bobina",6,64,2,.86],
	["Turbina",10,148,3,1.04],["Ancla",12,162,3,1.18],["Volante",8,96,3,.94],
	["Dínamo",4,34,1,.60],["Condensador",3,30,2,.56],
]
# kind, x, z, quantity, territory. The first 24 IDs remain in yard.gd for v1 saves.
const SITES := [
	[11,-7.2,9.5,8,0],[12,-7.8,5.2,9,0],[14,-12.7,8.0,12,0],[0,-9.6,10.6,13,0],
	[13,6.6,9.0,9,0],[11,8.2,6.3,8,0],[1,11.1,5.3,9,0],[12,13.2,7.3,8,0],
	[2,-12,4.0,8,0],[13,-6.8,3.8,8,0],[0,9.1,11.3,8,0],[11,6.8,11.0,8,0],
	[14,-7.9,.8,8,1],[15,-10.0,-.8,8,1],[16,-12.2,1.4,9,1],[11,-8.2,-4.8,10,1],
	[15,7.4,1.1,10,1],[17,9.5,.4,8,1],[16,8.2,-3.2,9,1],[14,12.6,-4.4,12,1],
	[4,-13.0,-5.7,8,1],[13,5.9,-5.7,8,1],[5,11.0,1.7,8,1],[11,-6.1,-2.5,10,1],
	[17,-7.2,-8.1,8,2],[18,-9.7,-10.6,8,2],[19,-13.2,-8.6,9,2],[12,-8.8,-14.5,9,2],
	[19,7.8,-8.8,10,2],[17,10.2,-11.9,8,2],[18,12.7,-9.3,8,2],[4,7.9,-14.5,9,2],
	[20,5.4,-12.9,6,2],[15,-5.9,-11.6,9,2],[8,11.6,-13.7,9,2],[19,10.8,-8.4,10,2],
	[20,-7.7,-19.5,8,3],[21,-8.9,-24.4,8,3],[22,-11.8,-23.1,7,3],[19,-11.2,-28.3,12,3],
	[21,7.4,-18.6,8,3],[22,10.3,-22,8,3],[20,12,-27.5,7,3],[18,8.7,-30.6,9,3],
	[18,-5.6,-27.0,10,3],[22,-2.5,-32.2,9,3],[20,3.2,-33.5,11,3],[21,-8.9,-34.7,11,3],
	[22,-11.2,-38.4,9,3],[20,6.6,-37.4,9,3],[18,9.4,-39.5,12,3],[6,1.8,-40.0,7,3],
	# Service spares by the pump outfall and the switch house, off the aprons.
	[23,-13.7,1.15,5,1],[24,12.5,-10.25,5,2],
]
