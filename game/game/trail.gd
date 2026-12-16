## Both the render mesh and the riding surface are sampled from the same graded centre line.
extends RefCounted
static var TOUR: Array=JSON.parse_string(FileAccess.get_file_as_string('res://game/trails.json'))
var desc: Dictionary
var route: int
var zone: int
var area: Dictionary
var info: Dictionary
var edges: Array
var snow: bool
var title: String

static func suffix(number: int) -> String:
	return ('_%02d'%(number+1)) if number else ''

func exposure(s: float) -> float:
	for span in edges:
		if s>=span[0] and s<=span[1]:return span[2]
	return 0.

func conditions() -> Array:
	return ['晴转雪','晴雪','风雪'] if snow else ['晴转雨','晴朗','雨天']

var samples: PackedFloat32Array
var length: float
var row_count: int
const STRIDE := 18
func _init(archive: RefCounted):
	desc = archive.data
	route = int(desc.get('route',0))
	zone = route/8
	area = TOUR[zone]
	info = area.trails[route%8]
	title = area.name+'   /   '+info.name
	edges = desc.get('edges',[])
	snow = zone==2
	samples = archive.arrays.alignment
	length = desc.length
	row_count = samples.size() / STRIDE
func value(station: float, col: int) -> float:
	var q := clampf((station+48.0)*2.0,0.0,row_count-1.01)
	var i := int(q) * STRIDE + col
	return lerpf(samples[i],samples[i+STRIDE],q-floorf(q))
func yaw(s: float,alt:=false) -> float: return value(s,13 if alt else 3)
func pitch(s: float,alt:=false) -> float: return atan(value(s,4)/metric(s,alt))
func bend(s: float,alt:=false) -> float: return value(s,16 if alt else 5)
func slope(s: float,alt:=false) -> float: return value(s,17 if alt else 7)
func metric(s: float,alt:=false) -> float: return value(s,14) if alt else 1.0
func width(s: float,alt:=false) -> float: return value(s,15 if alt else 6)
func on_wood(s: float) -> bool: return value(s,8)>.28
func lip(s: float) -> float: return value(s,9)
func point(s: float,offset:=0.0,lift:=0.0,alt:=false) -> Vector3:
	var j := 10 if alt else 0
	var y := yaw(s,alt)
	return Vector3(value(s,j) + cos(y)*offset, value(s,j+1) + lift + slope(s,alt)*offset, value(s,j+2)+sin(y)*offset)
func elapsed_sector(s: float) -> int:
	return clampi(int(s/480.0),0,4)

func base_height(s: float,x: float,alt: bool) -> float:
	return value(s,11 if alt else 1)+slope(s,alt)*x

func grade(s: float,x: float,alt: bool) -> float:
	# Use the actual local change of elevation, not just the ideal grade table.
	var d:=1.94/metric(s,alt)
	return clampf((base_height(s-d,x,alt)-base_height(s+d,x,alt))/3.88,-.15,.46)

func tread(s: float,x: float,alt: bool) -> float:
	# Micro relief from the same ruts and ripples as ridge.ground_y. In between
	# road samples, a low-amplitude tyre contact patch fills the small details.
	if alt or on_wood(s) or lip(s)>.01:
		return .0023*sin(s*5.11)+.0021*cos(s*9.12)+.007*pow(maxf(0.,cos(s*PI*.5)),16.)
	var ripple:=.019*sin(x*4.2+sin(s*.4))+.013*cos(x*4.56+s*2.48)+.009*sin(x*15.-s*1.54)
	var shoulder:=smoothstep(width(s)*.56,width(s)+.62,absf(x))
	var stone:=sin(s*5.98+x*7.2)*sin(s*.871-x*2.9)
	return ripple+(.006+.013*shoulder)*stone+shoulder*(.074+.062*sin(s*.42+x))
