## Pooled rigs for pack racing. One set of bike meshes shared with the showroom;
## unique body colours, animated knees, shoes, wheels and leaning for each rider.
extends Node3D
const PackRace=preload('res://game/pack.gd')
const Heat=preload('res://game/run.gd')
const Bike=preload('res://game/bicycle.gd')
const Forest=preload('res://game/forest.gd')
const Archive=preload('res://game/archive.gd')
var library:=Archive.new()
var team:StandardMaterial3D
var racers:Array=[]
var bicycle:Bike

func xyz(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])

func paint(root:Node3D,source:Archive,key:String,tint:StandardMaterial3D)->MeshInstance3D:
	var piece:=source.instance(key)
	root.add_child(piece)
	for i in range(piece.mesh.get_surface_count()):
		var m:=piece.mesh.surface_get_material(i)
		if m==bicycle.enamel or m==team:piece.set_surface_override_material(i,tint)
	return piece

func node(parent:Node3D)->Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	return n

func _create(id:int)->Dictionary:
	var kit:Dictionary=bicycle.pack.data.rigs[id]
	var rig:=node(self)
	var close:=node(rig)
	var tag:=str(id)
	var shell:=Forest.basic(.42,.16)
	var tint:=Color(Bike.SPECS[id].paint)
	shell.albedo_color=tint
	shell.emission_enabled=true
	shell.emission=tint
	shell.emission_energy_multiplier=.14
	var far:=paint(rig,library,'pack'+tag,shell)
	for label in ['frame','bar','crown','cable','fork']:
		paint(close,bicycle.pack,label+tag,shell)
	var wheels:=[]
	var front:=xyz(kit.front)
	for pos in [front,xyz(kit.rear)]:
		var wheel:=paint(close,bicycle.pack,'wheel'+tag,shell)
		wheel.position=pos
		wheel.scale=Vector3(1.,pos.y/front.y,pos.y/front.y)
		wheels.append(wheel)
	var body:=paint(close,library,'jumper'+tag,shell)
	var lid:=paint(close,library,'helmet'+tag,shell)
	var legs:=[]
	for sg in [-1,1]:
		var key:=tag+'_'+str(sg)
		var pivots:Array=library.data.limbs[key]
		var hip:=xyz(pivots[0]);var knee:=xyz(pivots[1]);var ankle:=xyz(pivots[2])
		legs.append([float(sg),hip,knee,ankle,paint(close,library,'thigh'+key,shell),paint(close,library,'shin'+key,shell),paint(close,library,'shoe'+key,shell)])
	var quad:=QuadMesh.new()
	quad.size=Vector2(1.05,2.9)
	var shade:=Forest.basic()
	shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_texture=preload('res://ui/shadow.png')
	shade.albedo_color=Color(1.,1.,1.,.72)
	quad.material=shade
	var contact:=MeshInstance3D.new()
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact.mesh=quad
	close.add_child(contact)
	rig.hide()
	return {'root':rig,'low':far,'high':close,'jersey':body,'head':lid,'top':xyz(library.data.top[id][0]),'hip':xyz(library.data.top[id][1]),'bracket':xyz(kit.bb),'legs':legs,'wheels':wheels,'contact':contact}

func build(b:Bike)->void:
	bicycle=b
	team=Forest.basic(.29,.15)
	library.read_pack('team',{'suit':b.material(1.44,.21),'gloss':Forest.basic(.28,.29),'visor':Forest.basic(.16,.47),'team':team,'carbon':b.material(.86,.38),'transfer':b.decal(preload('res://ui/transfer.png'))})
	for j in range(6):racers.append(_create(j))

func reset()->void:
	hide()
	for actor in racers:actor.root.hide()

func _bone(mesh:MeshInstance3D,a:Vector3,b:Vector3,prev:Vector3,next:Vector3)->void:
	var delta:=next-prev
	var rest:=b-a
	var rotation:=Basis(Quaternion(rest.normalized(),delta.normalized()))
	mesh.transform=Transform3D(rotation,prev-rotation*a)

func _animate(actor:Dictionary,r:Heat,change:float)->void:
	var c:=r.frame
	var sink:=clampf((c.height_f+c.height_r)*.46,-.075,.065)
	var hip:Vector3=actor.hip
	var lift:=Vector3(0.,sink-.026*r.stance-.047*c.jar,.0)
	var upper:=Basis(Vector3.RIGHT,-.047*r.stance-.11*c.bar_load+.073*c.pitch)*Basis(Vector3.FORWARD,-r.lean*.095)
	actor.jersey.transform=Transform3D(upper,lift+hip-upper*hip)
	actor.head.position=actor.jersey.transform*actor.top
	actor.head.rotation=Vector3(.095+r.attitude*.27,-c.steering*.19,-.12*r.lean)
	actor.wheels[0].rotation.x=-fmod(r.spin/actor.wheels[0].position.y,TAU)
	actor.wheels[1].rotation.x=-fmod(r.spin/actor.wheels[1].position.y,TAU)
	var pedal:=Vector3(0.,cos(c.crank+.881)*.17,sin(c.crank+.881)*.17)
	for leg in actor.legs:
		var a:Vector3=leg[1]+lift
		var shoe:Vector3=actor.bracket+Vector3(.162*leg[0],.064,.025)+pedal*leg[0]
		var axis:Vector3=shoe-a
		var d:=maxf(.04,axis.length())
		var len1:float=leg[1].distance_to(leg[2]);var len2:float=leg[2].distance_to(leg[3])
		var reach:=clampf((len1*len1-len2*len2+d*d)/(2.*d),.0,len1)
		var pivot:=a+axis.normalized()*reach
		var tip:Vector3=Vector3(.21*leg[0],0.,-1.)
		var dir:=tip.slide(axis.normalized()).normalized()
		var knee:=pivot+dir*sqrt(maxf(.0,len1*len1-reach*reach))
		_bone(leg[4],leg[1],leg[2],a,knee)
		_bone(leg[5],leg[2],leg[3],knee,shoe)
		leg[6].position=shoe-leg[3]
	actor.contact.visible=r.airtime==0. and r.over_edge==0.
	actor.contact.position=Vector3(0.,.039,.0)
	actor.contact.rotation=Vector3(-PI*.5,0.,change)

func pose(r:Heat,distance:float,quality:int,runoff:=0.)->void:
	var actor:Dictionary=racers[r.bike_id]
	var node3:Node3D=actor.root
	node3.visible=distance<[50.,82.,104.][quality] and runoff<24. and r.crash_timer<=0.
	if not node3.visible:return
	var near:bool=distance<[11.,18.,24.][quality]
	actor.high.visible=near
	actor.low.visible=not near
	var s:=r.s+runoff
	var road:=r.road
	var rise:=.025
	if not r.deck and r.airtime==.0:rise+=clampf(road.tread(s,r.x,r.alternate)*.78,-.021,.092)
	node3.position=road.point(s,r.x,r.lift+rise,r.alternate)
	var heading:float=road.yaw(s,r.alternate)+atan2(r.lateral,maxf(8.,r.v))*.68+r.frame.tail*.41
	var pitch:float=-road.pitch(s,r.alternate)+r.attitude+r.ramp_pitch*.72
	var roll:=r.lean*.427
	if r.airtime>0.:roll*=.51
	var tilting:=Basis(Vector3.FORWARD,roll)
	node3.basis=Basis(Vector3.UP,-heading)*Basis(Vector3.RIGHT,pitch)*tilting
	if near:_animate(actor,r,roll+road.slope(s,r.alternate))

func render(pack:PackRace,quality:int)->void:
	show()
	for cpu in pack.pilots:
		var r:=cpu.rider
		var ds:=r.s-pack.player.s
		if ds< -8. or absf(ds)>145.:
			racers[r.bike_id].root.hide()
			continue
		var d:=pack.player.position().distance_to(r.position())
		var runoff:=cpu.finish_age*maxf(cpu.finish_speed,12.) if r.done else 0.
		pose(r,d,quality,runoff)
