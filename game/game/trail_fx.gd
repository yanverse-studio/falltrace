## Reusable event actors and fixed-size batched particles. Every animation is a
## function of the ride clock, so pause, restart and a slow frame remain in sync.
extends Node3D
const Features=preload('res://game/hazards.gd')
const Archive=preload('res://game/archive.gd')
const Forest=preload('res://game/forest.gd')
const Heat=preload('res://game/run.gd')
const Trail=preload('res://game/trail.gd')
const LEAVES:=[Color('aa8140'),Color('dca03b'),Color('b76523'),Color('838041'),Color('c2a15a')]
const STONE_SIZES:=[.976,.665,.42]
const UP:=Vector3.UP
const LOCAL_X:=Vector3.RIGHT
var road:Trail
var forest:Forest
var lib:=Archive.new()
var cam:Camera3D
var ground:ShaderMaterial
var mist:ShaderMaterial
var wind:ShaderMaterial
var posts: Array=[]
var birds: Array=[]
var rocks: Array[Node3D]=[]
var leaves:Cloud
var dust:Cloud
var flurry:Cloud
var grit:Cloud
var drops:Cloud
var rng:PackedVector4Array=[]
var hit_time:=-10.
var hit_power:=.0
var hit_side:=.0
var current_pool:=Vector4(-300.,0.,1.,1.)
var view:=Basis.IDENTITY
var basis_road:=Basis.IDENTITY
var comfort:=1.
var quality:=1

class Cloud:
	var mm:=MultiMesh.new()
	var used:=0
	func _init(parent:Node3D,mesh:Mesh,n:int) -> void:
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=mesh
		mm.instance_count=n
		for j in range(n):mm.set_instance_custom_data(j,Color(fposmod(.61*j,1.),fposmod(.87*j,1.),.3,1.))
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
		mm.visible_instance_count=0
	func add(pos:Vector3,frame:Basis,size:Vector3,color:Color) -> void:
		if used>=mm.instance_count:return
		mm.set_instance_transform(used,Transform3D(frame.scaled_local(size),pos))
		mm.set_instance_color(used,color)
		used+=1
	func flush() -> void:
		mm.visible_instance_count=used
		used=0

func _asset(name_id: String,root:Node3D,where:Vector3) -> MeshInstance3D:
	var model:=lib.instance(name_id)
	root.add_child(model)
	model.position=where
	return model

func _post(name_id: String,s: float,side: float,perch:=false) -> void:
	var node:=_asset(name_id,self,road.point(s,side*(road.width(s)+(-.12 if perch else .22))))
	node.rotation.y=-road.yaw(s)-side*.23
	if perch:
		node.rotation.y=-road.yaw(s)
		var sock:=_asset('sleeve',node,UP*3.59)
		sock.rotation.y=0. if side<0. else PI
	posts.append([node,s,side,perch])

func build(stage: Forest,camera:Camera3D) -> void:
	forest=stage
	road=forest.course
	cam=camera
	ground=forest.mats.ground
	mist=forest.material('mist',{'noise_tex':'noise.png'})
	wind=forest.material('fabric',{})
	var leaf:=Forest.basic(.77)
	leaf.rim_enabled=true
	leaf.rim=.39
	lib.read_pack('events',{'paint':Forest.basic(.66),'metal':Forest.basic(.37,.54),'fabric':wind,'leaflet':leaf,'mist':mist,'droplet':forest.material('beads',{})})
	for span in Features.WINDS:
		for s in [span.x+1.,span.y-6.]:_post('post',s,-signf(span.z),true)
	for at in Features.SLIDES:_post('slide',at.x-9.,at.y)
	for at in Features.POOLS:_post('ford',at.x-7.,signf(at.y))
	for j in range(3):
		var stone:=forest.wood.instance('stone'+str(2-j))
		add_child(stone)
		rocks.append(stone)
	for i in range(8):
		var crow:=_asset('bird',self,Vector3.ZERO)
		var pieces:=[crow]
		for sg in [-1,1]:
			var wing:=_asset('arm'+str(sg),crow,Vector3(.043*sg,.054,-.042))
			var tip:=_asset('tip'+str(sg),wing,Vector3(.273*sg,.0,-.047))
			pieces.append(wing)
			pieces.append(tip)
		birds.append(pieces)
	var rand:=RandomNumberGenerator.new()
	rand.seed=73017
	for i in range(512):rng.append(Vector4(rand.randf(),rand.randf(),rand.randf(),rand.randf()))
	leaves=Cloud.new(self,lib.meshes.windleaf,190)
	dust=Cloud.new(self,lib.meshes.vapour,104)
	grit=Cloud.new(self,lib.meshes.grains,164)
	drops=Cloud.new(self,lib.meshes.beads,184)
	if road.snow:
		var snow:=QuadMesh.new()
		snow.material=forest.material('flurry',{})
		flurry=Cloud.new(self,snow,1260)
	reset()

func reset() -> void:
	hit_time=-10.
	current_pool=Vector4(-300.,0.,1.,1.)
	ground.set_shader_parameter('ford',current_pool)
	for b in birds:b[0].hide()
	for k in rocks:k.hide()
	for p in posts:p[0].hide()
	for cloud in [leaves,dust,grit,drops]:cloud.flush()
	hide()

func kick(r: Heat,e: Array) -> void:
	if e[0] in ['land','hit','skim','crash']:
		hit_time=r.clock
		hit_side=0. if e[0]=='land' else signf(r.x)
		hit_power=clampf(e[2]*.14,.24,1.) if e[0]=='land' else (.42 if e[0]=='skim' else .89)

func _motion(wing: Node3D,finger: Node3D,u: float,sign_w: float,at_rest: float) -> void:
	wing.rotation.z=sign_w*lerpf(.26,sin(u)*.89+.18,at_rest)
	wing.rotation.y=-sign_w*1.22*(1.-at_rest)
	finger.rotation.z=sign_w*(-.16+cos(u-.83)*.46)*at_rest
	finger.rotation.y=-sign_w*.51*(1.-at_rest)

func _birds(r:Heat) -> void:
	var mark:=-1
	for i in range(Features.ROOSTS.size()):
		var delta:float=Features.ROOSTS[i]-r.s
		if delta<78. and delta> -25.:mark=i;break
	if mark<0:
		for b in birds:b[0].hide()
		return
	var age:=r.hazards.wing_time if r.hazards.roost==mark else -1.
	var s:float=Features.ROOSTS[mark]
	var facing:=-road.yaw(s)
	for i in range(birds.size()):
		var q:=rng[i+48]
		var body:MeshInstance3D=birds[i][0]
		var side:=1. if i%2==1 else -1.
		var t:=maxf(0.,age-q.x*.32)
		body.visible=t<3.3
		if not body.visible:continue
		var wing:=smoothstep(.0,.14,t)
		var phase:=t*(20.+q.z*6.9)+q.y*4.
		var h:=.148+minf(t,2.4)*(2.26+q.y*1.32)+(.225*sin(3.1*t)+.046*cos(phase))*wing
		var glide:=t*t/(t+.59)
		var x:=side*(.43+1.72*q.z)
		body.position=road.point(s+i*.86,x,h)+Basis(UP,facing)*Vector3(side*glide*(2.68+q.x*3.47),.0,-glide*(6.32+q.w*5.9))
		body.rotation=Vector3((.34+.034*sin(phase))*wing,facing-side*(.39+q.x*.46),-.146*side*wing)
		body.scale=Vector3.ONE*(.97+.43*q.w)
		_motion(birds[i][1],birds[i][2],phase,-1.,wing)
		_motion(birds[i][3],birds[i][4],phase,1.,wing)

func _stones(r: Heat) -> void:
	var hz:=r.hazards
	var live:=hz.slide>=0 and absf(Features.SLIDES[hz.slide].x-r.s)<76. and hz.rock_time>=0.
	for stone in rocks:stone.visible=live
	if not live:return
	var spot:Vector2=Features.SLIDES[hz.slide]
	var side:=spot.y
	var now:=hz.rock_time
	var local:=Basis(UP,-road.yaw(spot.x))
	for k in range(3):
		var p:=Features.rock(now,side,k)
		var a:float=STONE_SIZES[k]
		var mesh:=rocks[k]
		mesh.position=road.point(spot.x+p.z,p.x,p.y+a*.519)
		mesh.basis=(local*Basis(Vector3(1.,.6,1.9*side).normalized(),minf(now,1.83)*(3.6+k)+.52*k)).scaled_local(Vector3(a,a*1.02,a*.87))
	# Dust displaced from the face precedes the stone; grains travel independently after impact.
	var count:=30 if quality==0 else 57
	for j in range(count):
		var q:=rng[j+87]
		var delay:=.77 if j%3==0 else .0
		var t:=now-.82*q.x-delay
		if t<.0 or t>1.32:continue
		var k:=j%3
		var p:=Features.rock(q.x*.82+delay,side,k)
		var x:=p.x-side*t*(1.13+2.49*q.y)
		var y:=p.y+.22+(2.+q.w*1.83)*t-5.94*t*t
		var z:=p.z+(q.z-.5)*4.*t
		var size:float=.039+.101*q.y
		if y>0.:
			grit.add(road.point(spot.x+z,x,y),local*Basis(LOCAL_X,now*7.56*q.z),Vector3(size,size*.79,size*.91),Color(.073,.052,.039))
		if j%2==0:
			var shade:=Color('b19874').lerp(Color('756d62'),r.wet)
			shade.a=(.105-.059*r.wet)*sin(t*2.38)*(1.-smoothstep(.81,1.41,t))
			dust.add(road.point(spot.x+z,lerpf(p.x,x,.16)+side*.55,p.y*.74+.27+.88*t),view,Vector3(.96+t*2.92,.92+t*1.69,1.),shade)

func _blow(r: Heat) -> void:
	for span in Features.WINDS:
		if r.s<span.x-75. or r.s>span.y+6.:continue
		var sig:=signf(span.z)
		var local:=Basis(UP,-road.yaw(span.x))
		for i in range(86 if quality==0 else 186):
			var q:=rng[i]
			var s:float=span.x+q.x*(span.y-span.x+9.)-3.
			var phase:=r.clock+q.w*3.21
			var x:=(fposmod((phase*(6.1+q.w*8.48)+q.y*9.),17.)-8.5)*sig
			var y:=.46+q.z*2.7+sin(q.x*41.+x*.89)*.44
			if absf(x)>6.8 or s<r.s+.4:continue
			var a:float=(.128+.237*q.y)*comfort
			var spin:=Basis.from_euler(Vector3(phase*6.58,q.y*42.+phase*7.16,phase*11.72))
			var clr:Color=Color('ecfaff') if road.snow else LEAVES[i%5]
			if road.snow:a*=.46
			leaves.add(road.point(s,x,y),spin,Vector3.ONE*a,clr)
		for i in range(12):
			var q:=rng[i+162]
			var s:=lerpf(span.x,span.y,q.w)
			var x:=(fposmod(r.clock*(12.+q.x*3.)+q.z*19.,23.)-11.5)*sig
			var tint:=Color(.82,.86,.75,.16*comfort)
			dust.add(road.point(s,x,.76+q.y*1.32),local,Vector3(4.6+q.x*8.,.87+q.z*.49,1.),tint)
		return

# A world-anchored volume of falling flakes. Wrapping is hidden beyond the
# depth fade. The ride clock freezes both snow and waterfall animation on pause.
func snowfield(origin:Vector3,time:float,storm:float) -> void:
	var count:=int((591.+649.*storm)*(.55 if quality==0 else 1.))
	for i in range(count):
		var q:=rng[i%512]
		var seed:=13.4*float(i/512)
		var x:=fposmod(37.*q.x+seed+time*(.72+storm*3.71)+sin(q.y*31.+time*.7)-origin.x,37.)-18.5
		var y:=fposmod(15.*q.y+seed*.4-time*(1.21+.7*q.x+storm*1.18)-origin.y,15.)-7.5
		var z:=fposmod(43.*q.z+seed*.72-time*(.26+storm*.73)-origin.z,43.)-21.5
		var d:=Vector3(x,y,z)
		var dist:float=d.length()
		if dist>18. or dist<.95 or view.z.dot(d)>-.32*dist:continue
		var a:=.85*smoothstep(1.,3.,dist)*(1.-smoothstep(14.,18.,dist))*comfort
		var h:=(.052+q.w*.117)*(.91+storm*.43)
		flurry.add(origin+d,view,Vector3(h,h*1.29,1.),Color(1.,1.,1.,a))
	flurry.flush()

func _trail(r: Heat) -> void:
	if road.snow:
		snowfield(cam.position,r.clock,r.wet)
		return
	if road.zone==3:return
	# Low-level pollen rides the air, with occasional dead leaves lifted off the shoulder.
	var light:float=(1.-r.wet)*(1.-float(r.deck))
	if light<.16 or quality==0:return
	var base:=floorf(r.s/2.)*2.
	for k in range(23):
		var i:=int(base*.5)+k
		var q:=rng[i%512]
		var s:=base+float(k)*2.+q.y*1.87
		if s-r.s<1.1:continue
		var x:=sin(i*1.57)*(4.81*q.y-2.34)+.9*cos(q.x*7.77+r.clock)
		var pos:=road.point(s,x,.59+q.w*2.98+.31*sin(q.z*4.+r.clock*.93))
		var size:=minf(.022,.003+.00054*(s-r.s))
		drops.add(pos,view,Vector3.ONE*size*light,Color('fff2c2'))
		if i%4==0:
			var spin:=Basis.from_euler(Vector3(r.clock*2.,q.y*37.,r.clock*4.2))
			leaves.add(pos+Vector3.UP*(1.3+sin(r.clock*1.32+q.w*20.)),spin,Vector3.ONE*.116,LEAVES[i%5])

func _tyre(r: Heat) -> void:
	var hz:=r.hazards
	var since:=r.clock-hit_time
	var speed:=smoothstep(1.,18.,r.v)
	var scrub:=maxf(r.frame.slip,absf(r.lean)*.38 if r.margin<1.1 else .0)*speed
	var kick:=hit_power*(1.-smoothstep(.0,.42,since))
	var spray:=maxf(hz.depth,hz.spray*(1.-smoothstep(.0,.47,hz.spray_age)))
	var chunk:=maxf(kick,scrub*.87)
	if r.airtime>0. or r.deck:chunk=.0
	if r.deck and r.wet<=.6:return
	var water:=clampf((spray+.36*chunk*r.wet)*speed,.0,1.)
	var amount:=maxf(chunk,water)*comfort
	if amount<.055:return
	var center:=r.position()
	var side:=basis_road.x
	var forward:=-basis_road.z
	var count:=122 if quality==0 else 172
	var wet:=water>.08
	if not wet:count=71
	# In a tyre-local slipstream: grains start below the fork, rise in two curved fans
	# and shear past the helmet. Tangent stretch gives a short real-space motion trail.
	for i in range(int(count*amount)):
		var q:=rng[231+i]
		var sg:=1. if i%2==0 else -1.
		if not wet and kick>.1 and hit_side!=.0 and hit_side!=sg and i%5!=0:continue
		var t:=fposmod(r.clock*(2.34+q.z*2.63)+q.y,1.)
		var arc:=4.*t*(1.-t)
		var offset:=.23+(.52+q.x*1.67)*t
		var h:float=.04+arc*(.49+q.y*.99)*(.78+.22*water)
		var distance:=1.6+q.w*.71-t*1.67
		var where:=center+side*offset*sg+forward*distance+UP*(h-.18*distance)
		var a:float=(.004+.009*q.z)*arc
		if wet or road.snow:
			var axis:=(sg*side+.94*UP*(1.-2.*t)-forward*.31).normalized()
			var rot:=Basis.looking_at(axis,UP)
			drops.add(where,rot,Vector3(a*.88,a,a*(1.21+q.w*2.6)),Color(.81,.91,.93))
		else:
			grit.add(where,Basis(LOCAL_X,t*6.),Vector3.ONE*a,Color(.26,.17,.10) if i%2==0 else Color(.12,.083,.052))
	for i in range(int((28 if wet else 16)*amount)):
		var q:=rng[i+337]
		var sg:=1. if i%2==0 else -1.
		var t:=fposmod(r.clock*3.4+q.y,1.)
		var rad:=.25+t*.83
		var pos:=center+side*sg*(.51+q.x*t*1.31+t*.56)+UP*(.11+t*(.61+q.z*.59))+forward*(1.33-.55*t)
		var col:=Color(.76,.84,.84,.45) if wet or road.snow else Color(.49,.33,.19,.51)
		col.a*=sin(t*PI)
		dust.add(pos,view,Vector3(rad*1.43,rad,1.),col)

func render(r: Heat,steady: bool) -> void:
	visible=true
	quality=forest.quality
	comfort=.53 if steady else 1.
	view=cam.global_basis
	basis_road=Basis(UP,-road.yaw(r.s,r.alternate))
	wind.set_shader_parameter('t',r.clock)
	mist.set_shader_parameter('t',r.clock)
	ground.set_shader_parameter('t',r.clock)
	forest.mats.cascade.set_shader_parameter('t',r.clock)
	for item in posts:
		var post:MeshInstance3D=item[0]
		post.visible=item[1]>r.s-12. and item[1]<r.s+118.
		if post.visible and item[3]:
			post.get_child(0).rotation.y=(0. if item[2]<0. else PI)+.169*sin(r.clock*2.46+item[1])
	for q in Features.POOLS:
		if q.x>r.s-18. and q.x<r.s+141. and current_pool!=q:
			current_pool=q
			ground.set_shader_parameter('ford',current_pool)
	_birds(r)
	_stones(r)
	_blow(r)
	_trail(r)
	_tyre(r)
	for cloud in [leaves,dust,grit,drops]:cloud.flush()
