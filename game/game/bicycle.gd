## Each rig owns its chassis, wheel geometry, cable routing, fork and cockpit.
## The showroom and first-person rig use the same mechanical mounting points.
extends Node3D
const Archive=preload('res://game/archive.gd')
const Forest=preload('res://game/forest.gd')
const Chassis=preload('res://game/chassis.gd')
static var SPECS: Array = JSON.parse_string(FileAccess.get_file_as_string('res://game/bikes.json'))
var pack := Archive.new()
var enamel: StandardMaterial3D
var cables: Array[ShaderMaterial]=[]
var speedo:=ShaderMaterial.new()
var energy:=ShaderMaterial.new()
var ghost_mat:=ShaderMaterial.new()
var ghost: MeshInstance3D
var silhouette:=preload('res://game/rider.gd').new()
var textiles:Array[ShaderMaterial]=[]
var fp:=Node3D.new()
var fp_moving: Node3D
var fp_wheel: MeshInstance3D
var slider: Node3D
var showroom:=Node3D.new()
var bar: Vector3
var stem: Vector3
var axis: Vector3
var index:=-1
var wheel_radius:=.369
var light: OmniLight3D
var needle: MeshInstance3D
var levers: Array[Node3D]=[]
var fingers: Array[Node3D]=[]

func material(depth: float,gloss: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload('res://shaders/textile.gdshader')
	m.set_shader_parameter('weave',preload('res://ui/weave.png'))
	m.set_shader_parameter('noise_tex',preload('res://art/noise.png'))
	textiles.append(m)
	m.set_shader_parameter('texture_depth',depth)
	m.set_shader_parameter('gloss',gloss)
	return m

func decal(tex: Texture2D) -> StandardMaterial3D:
	var m:=Forest.basic(.42)
	m.albedo_texture=tex
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold=.41
	return m

func build(cam: Camera3D) -> void:
	enamel=Forest.basic(.247,.37)
	enamel.clearcoat_enabled=true
	enamel.clearcoat=.68
	enamel.clearcoat_roughness=.26
	for i in range(2):
		var cable:=ShaderMaterial.new()
		cable.shader=preload('res://shaders/hose.gdshader')
		cables.append(cable)
	for screen in [speedo,energy]:
		screen.shader=preload('res://shaders/instrument.gdshader')
		screen.set_shader_parameter('digits',preload('res://ui/digits.png'))
	energy.set_shader_parameter('power',true)
	pack.read_pack('bike',{
		'satin':Forest.basic(.37,.54),'bright':Forest.basic(.23,.78),'rubber':material(.73,.23),
		'cloth':material(1.73,.28),'composite':material(.36,.64),'coating':enamel,
		'transfer':decal(preload('res://ui/transfer.png')),'spec':decal(preload('res://ui/spec.png')),
		'blackline':cables[0],'hose':cables[1],'gauge':speedo,'meter':energy})
	add_child(showroom)
	showroom.name='Paddock'
	light=OmniLight3D.new()
	add_child(light)
	light.light_cull_mask=2
	light.light_color=Color('fff3d3')
	light.omni_range=3.1
	light.light_energy=1.8
	cam.add_child(fp)
	# Subtle sky fill on the bars in deep shade, not another light on the forest.
	var fill:=OmniLight3D.new()
	cam.add_child(fill)
	fill.light_cull_mask=4
	fill.light_energy=.29
	fill.light_color=Color('d9e7fb')
	fill.omni_range=1.4
	fill.position=Vector3(.12,.35,.23)
	silhouette.build(pack)
	add_child(silhouette)
	ghost=pack.instance('shadow')
	ghost_mat.shader=preload('res://shaders/ghost.gdshader')
	ghost.material_override=ghost_mat
	ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)
	ghost.hide()
	select(0)
	garage(true)

func _piece(parent: Node3D, code: String, pos: Vector3) -> MeshInstance3D:
	var mesh:=pack.instance(code)
	parent.add_child(mesh)
	mesh.position=pos
	mesh.layers=2 if parent==showroom else 4
	if parent!=showroom:mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var anchor:=Node3D.new()
	parent.add_child(anchor)
	anchor.position=at
	return anchor

func select(id: int) -> void:
	if index==posmod(id,6):return
	index=posmod(id,6)
	var spec:Dictionary=SPECS[index]
	var rig:Dictionary=pack.data.rigs[index]
	var tag:=str(index)
	enamel.albedo_color=Color(spec.paint)
	cables[1].set_shader_parameter('tint',Color(spec.paint))
	bar=xyz(rig.bar)
	stem=xyz(rig.stem)
	axis=xyz(rig.axis)
	var front:=xyz(rig.front)
	var rear:=xyz(rig.rear)
	var grip:=xyz(rig.grip)
	wheel_radius=front.y
	silhouette.configure(xyz(rig.bb),front,rear,bar,grip,index)
	for root in [showroom,fp]:
		for child in root.get_children():child.free()
	levers.clear()
	fingers.clear()
	needle=null
	for piece in ['frame','bar','crown','cable','fork']:
		_piece(showroom,piece+tag,Vector3.ZERO)
	var bb:=xyz(rig.bb)
	var rest_turn:=Chassis.crank_basis(-.881)
	_piece(showroom,'crank',bb).basis=rest_turn
	for side in [-1.,1.]:
		var pose_at_rest:=Chassis.pedal_pose(rest_turn,side,0.)
		_piece(showroom,'pedal',bb+pose_at_rest.origin).basis=pose_at_rest.basis
	contact(.0,Vector2(1.56,3.14),.42)
	for loc in [front,rear]:
		var wheel:=_piece(showroom,'wheel'+tag,loc)
		wheel.scale=Vector3(1.,loc.y/front.y,loc.y/front.y)
		contact(loc.z,Vector2(.52,.99),.78)
		contact(loc.z,Vector2(.178,.39),.95)
	_piece(fp,'frame'+tag,-bar)
	fp_moving=_pivot(fp,stem-bar)
	slider=_pivot(fp_moving,Vector3.ZERO)
	for piece in ['bar','crown','cable']:_piece(fp_moving,piece+tag,-stem)
	_piece(slider,'fork'+tag,-stem)
	fp_wheel=_piece(slider,'wheel'+tag,front-stem)
	for sg in [-1.,1.]:
		var side:=Vector3(sg,1.,1.)
		var p:=bar+xyz(rig.lever)*side
		var control:=_pivot(fp_moving,p-stem)
		levers.append(control)
		var code:='lever'+str(int(sg))
		_piece(showroom,code,p)
		_piece(control,code,Vector3.ZERO)
		var hand:=bar-stem+grip*side
		_piece(fp_moving,'hand'+str(int(sg)),hand)
		var knuckle:=Vector3(.031*sg,.029,.022)
		var digit:=_pivot(fp_moving,hand+knuckle)
		_piece(digit,'finger'+str(int(sg)),-knuckle)
		fingers.append(digit)
	if rig.has('compass'):
		_piece(showroom,'needle',xyz(rig.compass))
		needle=_piece(fp_moving,'needle',xyz(rig.compass)-stem)
	rest()

func surface(wet: float,mud: float) -> void:
	for mat in textiles:
		mat.set_shader_parameter('wet',wet)
		mat.set_shader_parameter('silty',mud)

func rest() -> void:
	surface(.0,.0)
	for m in cables:m.set_shader_parameter('bend',Vector2.ZERO)
	speedo.set_shader_parameter('value',0.)
	energy.set_shader_parameter('value',0.)
	energy.set_shader_parameter('boost',0.)
	for element in levers+fingers:element.rotation=Vector3.ZERO
	if needle:needle.rotation=Vector3.ZERO
	pose(68.,0.,0.,0.,0.,0.,0.,0.,0.,0.)

func garage(is_parked: bool,preview:=false) -> void:
	showroom.visible=is_parked and not preview
	light.visible=showroom.visible
	fp.visible=not is_parked or preview
	silhouette.visible=not is_parked
	ghost.hide()
	rest()

func arrange(pos: Vector3,heading: float,angle:=0.) -> void:
	showroom.position=pos
	showroom.basis=Basis(Vector3.RIGHT,-angle)*Basis(Vector3.UP,heading)
	light.position=pos+Vector3(1.18,1.64,1.34)

func pose(fov: float, steer: float, lean: float, bob: float, pitch: float, roll: float, distance: float, compression: float, reach: float, sway: float) -> void:
	var r:=tan(deg_to_rad(fov*.5))/.68
	var depth:float=[.431,.460,.411,.413,.443,.467][index]
	var height:float=[-.206,-.201,-.204,-.228,-.206,-.216][index]
	fp.position=Vector3(.021*lean+sway,height+bob,-(depth+reach)/pow(r,.64))
	fp.rotation=Vector3(.57+pitch,-steer*.034,-lean*.128+roll)
	fp_moving.basis=Basis(axis,steer*.145)
	slider.position=-axis*compression
	fp_wheel.rotation.x=-fmod(distance/wheel_radius,TAU)

func controls(front: float, rear: float, cable_bend: Vector2, speed: float, flow: float, power: float, bearing: float) -> void:
	levers[0].rotation.y=front*.269
	levers[1].rotation.y=-rear*.269
	fingers[0].rotation.x=-front*.246
	fingers[1].rotation.x=-rear*.246
	for cable in cables:cable.set_shader_parameter('bend',cable_bend)
	if index==2:speedo.set_shader_parameter('value',speed*3.6)
	if index==4:
		energy.set_shader_parameter('value',flow)
		energy.set_shader_parameter('boost',power)
	if needle:needle.basis=Basis(Vector3(0.,1.,.61).normalized(),bearing)

func xyz(a: Array) -> Vector3: return Vector3(a[0],a[1],a[2])

func contact(z: float, size: Vector2, alpha: float) -> void:
	var q:=QuadMesh.new()
	q.size=size
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=preload('res://ui/shadow.png')
	mat.albedo_color=Color(1.,1.,1.,alpha)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	q.material=mat
	var shadow:=MeshInstance3D.new()
	shadow.mesh=q
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	showroom.add_child(shadow)
	shadow.position=Vector3(0.,.013,z)
	shadow.rotation.x=-PI/2
