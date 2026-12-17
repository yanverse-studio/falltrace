extends Node3D
const Archive = preload('res://game/archive.gd')
const Trail = preload('res://game/trail.gd')
const SUN_DIR := Vector3(0.548,0.539,-0.64)
var ridge := Archive.new()
var wood := Archive.new()
var course: RefCounted
var mats := {}
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var env: Environment
var sector := -99
var quality := 1
var wet := 0.0
var cars: Array=[]
var zone:=0
var ray:=SUN_DIR
var terrain_sun:Color


static func basic(rough:=.75,metal:=0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = rough
	m.metallic = metal
	return m

func material(shader_name: String,params: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load('res://shaders/'+shader_name+'.gdshader')
	for key in params:
		var val: Variant = params[key]
		if val is String: val = load('res://art/'+val)
		mat.set_shader_parameter(key,val)
	return mat

func build(route:=0) -> void:
	zone=route/8
	var suffix:=Trail.suffix(route)
	ray=[SUN_DIR,Vector3(.61,.76,-.43),Vector3(.69,.62,-.46),Vector3(.51,.35,-.82)][zone]
	terrain_sun=Color(['ffe2b3','ffebce','fff0de','ffb368'][zone])
	var surf := {"cliffs":"stone.jpg","noise_tex":"noise.png","treads":"treads.png","contact":"contact.png"}
	for s in ['road','grit','loam']:
		surf[s] = s+'.jpg'
		surf[s+'_data'] = s+'_data.jpg'
	mats.ground = material('ground',surf)
	mats.water = material("water",{"noise_tex":"noise.png"})
	var i := 0
	for s in ['bark','wood','stone']:
		mats[s] = material('timber',{"albedo_map":s+'.jpg',"packed":s+'_data.jpg',"kind":i})
		i+=1
	mats.leaf = material('needles',{"green":"needles.png"})
	mats.far = material('needles',{"green":"needles.png","depth":1.0})
	mats.canvas = material('banner',{"sign_tex":"circuit.png"})
	mats.alloy = basic(.35,.74)
	mats.paint = basic(.57)
	mats.glass = basic(.127,.43)
	mats.reflect = basic(.21,.34)
	mats.reflect.emission_enabled=true
	mats.reflect.emission=Color('ffd5a2')
	mats.reflect.emission_energy_multiplier=2.4
	mats.massif=material('massif',{'base_map':'stone.jpg','noise_tex':'noise.png','zone':zone})
	mats.glacier=material('massif',{'base_map':'stone.jpg','noise_tex':'noise.png','zone':zone,'ice':true})
	mats.lake=material('water',{'noise_tex':'noise.png','lake':true,'zone':zone})
	mats.foothill=material('foothill',{'base_map':'stone.jpg','noise_tex':'noise.png','zone':zone})
	mats.cascade=material('cascade',{'noise_tex':'noise.png'})
	for key in ['ground','wood','stone','bark','leaf','far','water']:
		mats[key].set_shader_parameter('zone',zone)
	mats.ground.set_shader_parameter('original',route==0)
	ridge.read_pack('ridge'+suffix,mats,self)
	course = Trail.new(ridge)
	for cable in ridge.data.lifts:
		var pos: Array=cable[1]
		var dir: Array=cable[2]
		var car:=ridge.instance('gondola')
		add_child(car)
		car.hide()
		cars.append([car, Vector3(pos[0],pos[1],pos[2]), Vector3(dir[0],dir[1],dir[2]), cable[3],cable[4],cable[5],cable[0]])
	wood.read_pack('trees'+suffix,mats,self)
	sky_mat = material('sky',{"mountain":("summit.jpg" if zone==0 else "horizon%d.jpg"%zone),"sunlight":ray.normalized(),"zone":zone})
	sky_mat.set_shader_parameter('offset',[0.,.069,-.027,.118,-.156,.192,-.241,.277][route%8])
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(['c9dfeb','b3d4eb','adccef','f7ccbc'][zone])
	env.ambient_light_energy = [.63,.69,.74,.79][zone]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = [.99,.94,.833,.984][zone]
	env.tonemap_white = 5.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.05
	env.fog_enabled = true
	env.fog_sky_affect = .04
	env.fog_light_color = Color(['a7cbd6','92bdde','adcfef','fbaa72'][zone])
	env.fog_light_energy = .8
	env.fog_sun_scatter = .25
	env.fog_aerial_perspective = .13
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.name = 'Daybreak'
	add_child(sun)
	sun.look_at(-ray,Vector3.UP)
	sun.light_color = terrain_sun
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = .272
	sun.directional_shadow_blend_splits = true
	sun.shadow_opacity = .94
	sun.shadow_bias = .034
	sun.shadow_normal_bias = .82
	sun.shadow_blur = 1.05
	apply_quality(quality)
	weather(0.)
	stream(0.)

func apply_quality(q: int) -> void:
	quality=q
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if q==0 else Viewport.MSAA_2X
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q==0 else Viewport.SCREEN_SPACE_AA_DISABLED
	get_viewport().scaling_3d_scale = [.78,1.,1.][q]
	sun.directional_shadow_max_distance = [42.,69.,86.][q]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q==2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sector=-100

func weather(amount: float) -> void:
	wet = amount
	sun.light_energy = lerpf([2.95,2.67,2.21,2.89][zone],.97,amount)
	sun.light_color = terrain_sun.lerp(Color('d7e8ff'),amount)
	env.fog_density = lerpf([.00335,.00245,.00268,.0031][zone],.0125 if zone!=0 else .0152,amount)
	env.fog_light_energy = lerpf([.52,.60,.75,.69][zone],.69 if zone==2 else .47,amount)
	env.fog_sun_scatter = lerpf(.123,.045,amount)
	sky_mat.set_shader_parameter('cloud',amount)
	for tag in ['ground','bark','wood','stone','leaf','far','massif','glacier']:
		mats[tag].set_shader_parameter('wet',amount)

func stream(s: float) -> void:
	var next := floori(s/48.)
	if next != sector:
		sector=next
		ridge.cull(sector,quality,zone!=0)
		wood.cull(sector,quality,zone!=0)

func cableway(at: float,t: float) -> void:
	for item in cars:
		var car: MeshInstance3D=item[0]
		car.visible=absf(at-item[6])<137.
		if not car.visible:continue
		var x:=sin(t*.154+item[5])*27.5*float(item[4])
		car.position=item[1]+item[2]*x-Vector3.UP*(.71*(1.-x*x/1156.))
		car.rotation=Vector3(sin(t*2.)*.017,-item[3],sin(t*.54)*.02)
