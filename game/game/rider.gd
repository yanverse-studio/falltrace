## Articulated sunlight proxy. Uses the selected frame's actual axles and BB.
extends Node3D
const Archive=preload('res://game/archive.gd')
const Chassis=preload('res://game/chassis.gd')
var limbs: Array[MeshInstance3D]=[]
var rear: Vector3
var front: Vector3
var bb: Vector3
var bar: Vector3
var reach: float
var bar_width: float
var tube: float

func build(assets: Archive) -> void:
	for id in ['rim','rim','link','link','link','link','link','back','lid','link','link','link','link','shoe','link','link','link','link','shoe','link','link']:
		var mesh:=assets.instance(id)
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(mesh)
		limbs.append(mesh)

func configure(c: Vector3,a: Vector3,b: Vector3,handle:Vector3,grip:Vector3,index:int) -> void:
	bb=c;front=a;rear=b;bar=handle+Vector3(0.,grip.y,grip.z)
	bar_width=grip.x+.079
	reach=clampf((bar.y-.98)*.44,.0,.099)
	tube=[.041,.038,.059,.027,.077,.065][index]

func _join(k:int,p:Vector3,q:Vector3,r:float=1.) -> void:
	var vec:=q-p
	var up:=vec.normalized()
	var reference:=Vector3.UP if absf(up.x)>.95 else Vector3.RIGHT
	var normal:=up.cross(reference).normalized()
	var x:=normal.cross(up)
	limbs[k].transform=Transform3D(Basis(x*r,vec,normal*r),p)

func ride(r) -> void:
	var ch=r.frame
	var turn:=Chassis.crank_basis(ch.crank)
	var steer:float=ch.steering*.21
	var lean:float=r.lean
	var pump:float=r.stance*.17+.11*ch.jar
	var y:=Vector3.UP
	var x:=Vector3.RIGHT
	var stretch:=Basis(y,-steer)
	var low:float=(ch.height_f+ch.height_r)*.5
	var head_tube: Vector3=bar-y*.15+y*ch.height_f
	var bars: Vector3=bar+y*ch.height_f
	var seat: Vector3=bb+Vector3(.0,.348,.093)+y*ch.height_r
	var drive:=bb+y*low
	var bow:=front+Vector3(0.,ch.ground_f,.0)
	var rear_axle:=rear+Vector3(0.,ch.ground_r,.0)
	var torso:=Vector3(-.058*lean,1.025+low-pump*.64,.25+ch.bar_load*.069)
	var neck:=Vector3(.024*lean,1.389+reach+ch.head-pump,-.098-pump*.53)
	limbs[0].transform=Transform3D((stretch*Basis(x,-r.spin/front.y)).scaled_local(Vector3.ONE*front.y),bow)
	limbs[1].transform=Transform3D(Basis(x,-r.rear_spin/rear.y).scaled_local(Vector3.ONE*rear.y),rear_axle)
	_join(2,drive,head_tube,tube)
	_join(3,drive,rear_axle,.027)
	_join(4,drive,seat,.026)
	_join(5,head_tube,seat,.028)
	_join(6,bars+stretch.x*bar_width,bars-stretch.x*bar_width,.023)
	_join(7,torso,neck)
	limbs[8].position=neck+Vector3(0.,.117,-.072)
	limbs[8].rotation=Vector3(.0,steer,.19*lean)
	for i in range(2):
		var sign_side:=float(i*2-1)
		var sg:=x*sign_side
		var start:=9+5*i
		var palm: Vector3=bars+stretch.x*sign_side*bar_width
		var elbow:=neck+sg*.375+Vector3(.0,-.202+ch.bar_load*.035,.04)
		var platform:=Chassis.pedal_pose(turn,sign_side,ch.cadence)
		var shoe:=drive+platform*Chassis.ANKLE
		var knee:=(torso+shoe)*.5+sg*.079+Vector3(.0,.077,-.233)
		_join(start,torso+sg*.072,knee,.095)
		_join(start+1,knee,shoe,.061)
		_join(start+2,neck+sg*.145,elbow,.072)
		_join(start+3,elbow,palm,.054)
		limbs[start+4].transform=Transform3D(platform.basis,drive+platform*Vector3(0.,.042,0.))
		_join(19+i,bow+sg*.064,bars+sg*.064,.024)
