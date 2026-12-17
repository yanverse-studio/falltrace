## FALLTRACE — Four mountain districts
extends Node3D
const Peloton=preload('res://game/pack.gd')
const Racers=preload('res://game/competition.gd')
const Forest=preload('res://game/forest.gd')
const Bike=preload('res://game/bicycle.gd')
const Heat=preload('res://game/run.gd')
const Audio=preload('res://game/mixer.gd')
const Record=preload('res://game/records.gd')
const Trail=preload('res://game/trail.gd')
const Interface=preload('res://game/interface.gd')
const TrailFX=preload('res://game/trail_fx.gd')
const ACTIONS:={
	'routes':['choose'],
	'home':['start','race','routes','bikes','weather','guide','settings','exit'],
	'garage':['confirm','back'],
	'pause':['resume','restart','guide','settings','home'],
	'finish':['restart','bikes','home'],
	'guide':['back'],
	'ride':[], 'count':[]
}
const CONFIG:=['climate','steering','graphics','steady','ghost','hint','music','fx','full','back']
const MEDALS:=[94.,108.,128.]
var contest:Peloton
var field:=Racers.new()
var survey:=0
var bike:=Bike.new()
var forest:=Forest.new()
var effects:=TrailFX.new()
var mixer:=Audio.new()
var cam:=Camera3D.new()
var book: Record
var profile: Dictionary
var run: Heat
var course: Trail
var mode:='home'
var origin:='home'
var focus:=0
var choice: Array=[]
var gamepad:=false
var ui: Control
var lens:=ShaderMaterial.new()
var sky_layer:=CanvasLayer.new()
var count:=0.
var clock:=0.
var personal:=-1.
var best_splits:=[]
var weather_tick:=0.
var cam_yaw:=0.
var cam_grade:=.0
var cam_roll:=.0
var cam_fov:=68.
var handle_lean:=0.
var jump_edge:=false
var pulse_key:=false
var suspended:=false
var cockpit:=false
var inspect:=0.
var angle:=0.
var dragged:=false
var msg:=''
var msg_timer:=0.
var msg_type:=''
var event_power:=0.
var stage_timer:=0.
var last_split:=0
var flash:=0.
var ready_done:=false
var analog_lock:=false

func _ready() -> void:
	book=Record.new()
	profile=book.prefs
	var available:=DisplayServer.screen_get_usable_rect()
	var ratio:=minf(1.,minf(available.size.x/1984.,available.size.y/1178.))
	if ratio<1.:
		get_window().size=Vector2i(1920.*ratio,1080.*ratio)
		get_window().position=available.position+(available.size-get_window().size)/2
	get_window().min_size=Vector2i(928,522)
	if profile.full==1:get_window().mode=Window.MODE_FULLSCREEN
	Engine.max_fps=120
	add_child(forest)
	forest.quality=profile.graphics
	forest.build(profile.route)
	course=forest.course
	cam.near=.035
	cam.far=1120.
	cam.current=true
	add_child(cam)
	add_child(bike)
	bike.build(cam)
	add_child(field)
	field.hide()
	add_child(effects)
	effects.build(forest,cam)
	bike.select(profile.bike)
	add_child(mixer)
	mixer.build()
	apply_sound()
	run=Heat.new(course,profile.bike,profile.climate,profile.steering==1)
	add_child(sky_layer)
	var panel:=ColorRect.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sky_layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lens.shader=preload('res://shaders/lens.gdshader')
	lens.set_shader_parameter('noise_tex',preload('res://art/noise.png'))
	panel.material=lens
	ui=Interface.new()
	ui.g=self
	sky_layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().auto_accept_quit=false
	get_window().close_requested.connect(close_game)
	get_window().focus_exited.connect(_focus_lost)
	ready_done=true
	change('home')
	stand(0.)

func _focus_lost() -> void:
	if not ready_done:return
	if mode=='ride' or mode=='count':
		suspended=mode=='count'
		action('pause')

func apply_sound() -> void:
	mixer.sfx=float(profile.fx)*.1
	mixer.music=float(profile.music)*.1

func change(state: String, selected:=0) -> void:
	mode=state
	mixer.transitions(state in ['pause','settings','guide'],state in ['home','garage','count'])
	choice=CONFIG.duplicate() if state=='settings' else ACTIONS[state].duplicate()
	if state=='settings' and origin=='pause':
		choice.erase('climate')
		choice.erase('steering')
	focus=clampi(selected,0,maxi(0,choice.size()-1))
	ui.mouse_id=''
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if state in ['count','ride'] else Input.MOUSE_MODE_VISIBLE
	if state in ['home','garage']:
		origin='home'
		cockpit=false
		if state=='home':inspect=0.
		bike.garage(true)
		field.reset()
		contest=null
		effects.reset()
		forest.stream(-2.)
		forest.weather(.73 if profile.climate==2 else 0.)
	elif state=='finish':
		origin='finish'
		bike.ghost.hide()
	elif state=='pause':origin='pause'
	if state=='ride':
		pulse_key=false
		jump_edge=false
	Engine.max_fps=60 if state not in ['ride','count'] else 120

func set_route(index: int) -> void:
	if index==profile.route:return
	# No holding the other thirty-one levels in GPU memory. Dispose of the
	# old environment before attaching the new directional light and sky.
	effects.free()
	forest.free()
	profile.route=clampi(index,0,31)
	book.refresh()
	forest=Forest.new()
	add_child(forest)
	forest.quality=profile.graphics
	forest.build(profile.route)
	course=forest.course
	effects=TrailFX.new()
	add_child(effects)
	effects.build(forest,cam)
	run=Heat.new(course,profile.bike,profile.climate,profile.steering==1)
	book.save_settings()
	stand(0.)

func fresh() -> void:
	book.refresh()
	book.session_best=false
	personal=book.best
	best_splits=book.results.get('splits',[]).duplicate()
	run=Heat.new(course,profile.bike,profile.climate,profile.steering==1)
	field.reset()
	contest=null
	if profile.race>0:
		if field.racers.is_empty():field.build(bike)
		contest=Peloton.new(run,profile.race)
	count=3.
	cam_yaw=course.yaw(0.)
	cam_roll=0.
	cam_grade=course.pitch(0.)
	cam_fov=67.
	handle_lean=0.
	weather_tick=0.
	stage_timer=0.
	flash=0.
	msg_timer=0.
	msg=''
	last_split=0
	origin='ride'
	bike.garage(false)
	effects.reset()
	forest.stream(0.)
	forest.weather(run.wet)
	suspended=false
	change('count')
	follow(0.)
	mixer.cue('tick',.43,.83)

func start_now() -> void:
	count=0.
	mixer.go()
	mixer.cue('green',.51)
	change('ride')

func action(id: String, step:=0) -> void:
	if not ready_done:return
	var n:=1 if step==0 else step
	match id:
		'start','restart':fresh()
		'skip':
			if mode=='count':start_now()
		'pause':
			if mode in ['ride','count']:
				suspended=mode=='count'
				change('pause')
				mixer.cue('shift')
		'resume':
			change('count' if suspended else 'ride')
			mixer.cue('shift')
		'home':
			change('home')
			mixer.cue('shift')
		'confirm':
			change('home')
			mixer.cue('green',.27,.72)
		'back':
			match mode:
				'pause':action('resume')
				'ride','count':action('pause')
				'garage','routes','finish':action('home')
				'guide','settings':
					change(origin)
					mixer.cue('shift')
				'home':
					focus=choice.find('exit') if focus!=choice.find('exit') else 0
		'routes':
			survey=profile.route
			change('routes')
			mixer.cue('shift',.51,.82)
		'zone':
			survey=clampi(step,0,3)*8+survey%8
			mixer.cue('tick',.31,.96)
		'row':
			survey=survey/8*8+clampi(step,0,7)
			mixer.cue('tick',.24,1.12)
		'choose':
			if mode!='routes':return
			set_route(survey)
			change('home')
			mixer.cue('green',.34,.86)
		'bikes':
			if mode=='pause':return
			change('garage')
			mixer.cue('shift',.73,.77)
		'preview':
			if mode!='garage':return
			cockpit=not cockpit
			bike.garage(true,cockpit)
			mixer.cue('shift',.59,.94 if cockpit else 1.14)
		'bike','bike_id':
			profile.bike=posmod(profile.bike+n,6) if id=='bike' else clampi(step,0,5)
			bike.select(profile.bike)
			mixer.cue('shift',.83,1.+float(profile.bike)*.079)
			angle=-.14*signf(float(n))
			book.save_settings()
		'guide','settings':
			origin=mode if mode in ['pause','home'] else origin
			change(id)
			mixer.cue('shift')
		'exit':
			close_game()
		'race':
			if mode!='home':return
			profile.race=posmod(profile.race+n,4)
			book.refresh()
			book.save_settings()
			mixer.cue('tick',.33,.83+.12*profile.race)
		'weather':action('climate',n)
		'climate','steering','graphics','steady','ghost','music','fx','full','hud','hint':
			if id in ['climate','steering'] and origin=='pause':return
			var top: int={'climate':3,'graphics':3,'music':11,'fx':11}.get(id,2)
			if id in ['music','fx'] and step!=0:profile[id]=clampi(profile[id]+n,0,10)
			else:profile[id]=posmod(profile[id]+n,top)
			match id:
				'graphics':forest.apply_quality(profile[id])
				'climate','steering':
					book.refresh()
					forest.weather(.73 if profile.climate==2 else 0.)
				'full':
					get_window().mode=Window.MODE_FULLSCREEN if profile.full==1 else Window.MODE_WINDOWED
				'music','fx':apply_sound()
			book.save_settings()
			mixer.cue('tick',.19,1.21)
		'center':
			if mode=='ride':run.to_center()
		'mute':
			mixer.active=not mixer.active
			tell('声音已开启' if mixer.active else '静音','status',1.1)

func navigate(id: String) -> void:
	if mode in ['ride','count']:
		if id=='back' or id=='menu':action('pause')
		elif id=='accept' and mode=='count':action('skip')
		return
	if id=='back' or id=='menu':action('back');return
	if choice.is_empty():return
	if id=='accept':action(choice[focus]);return
	var step:=1 if id in ['right','down'] else -1
	if mode=='routes':
		ui.mouse_id=''
		if id in ['right','left']:action('zone',posmod(survey/8+step,4))
		else:action('row',posmod(survey%8+step,8))
		return
	if id in ['right','left']:
		if mode=='home':
			action('race' if choice[focus]=='race' else ('climate' if choice[focus]=='weather' else 'bike'),step)
			return
		if mode=='garage':action('bike',step);return
		if mode=='settings' and choice[focus]!='back':action(choice[focus],step);return
	focus=posmod(focus+step,choice.size())
	ui.mouse_id=''
	mixer.cue('shift',.25,1.+.05*focus)

func _input(e: InputEvent) -> void:
	if not ready_done:return
	if e is InputEventMouseMotion:
		if mode not in ['ride','count']:
			if gamepad and e.relative.length()>3.:gamepad=false
			if mode=='garage' and dragged and not cockpit:
				inspect+=e.relative.x*.009
			else:ui.hover_at(e.position)
		return
	if e is InputEventMouseButton and mode not in ['ride','count']:
		gamepad=false
		if e.button_index==MOUSE_BUTTON_LEFT:
			dragged=false
			if e.pressed:
				var hit:bool=ui.click_at(e.position)
				if not hit and mode=='garage':dragged=true
		elif e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:navigate('back')
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			if mode=='routes':navigate('down' if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else 'up')
			elif mode=='garage':action('bike',1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		return
	if e is InputEventJoypadMotion:
		if absf(e.axis_value)>.25:gamepad=true
		if mode not in ['ride','count'] and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			if absf(e.axis_value)<.24:analog_lock=false
			if absf(e.axis_value)>.65 and not analog_lock:
				analog_lock=true
				navigate((('left' if e.axis_value<0. else 'right') if e.axis==JOY_AXIS_LEFT_X else ('up' if e.axis_value<0. else 'down')))
		return
	if e is InputEventJoypadButton and e.pressed:
		gamepad=true
		match e.button_index:
			JOY_BUTTON_A:
				if mode=='ride':jump_edge=true
				else:navigate('accept')
			JOY_BUTTON_B:navigate('back')
			JOY_BUTTON_X:
				if mode=='ride':pulse_key=true
				elif mode in ['home','finish']:action('bikes')
			JOY_BUTTON_Y:
				if mode=='ride':action('center')
				elif mode=='home':action('guide')
				elif mode=='garage':action('preview')
			JOY_BUTTON_RIGHT_STICK:
				if mode=='home':action('race')
			JOY_BUTTON_BACK:
				if mode=='home':action('routes')
				elif mode=='routes':action('back')
			JOY_BUTTON_START:
				if mode=='home':action('start')
				else:navigate('menu')
			JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_LEFT_SHOULDER:navigate('left')
			JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_RIGHT_SHOULDER:navigate('right')
			JOY_BUTTON_DPAD_UP:navigate('up')
			JOY_BUTTON_DPAD_DOWN:navigate('down')
		return
	if not e is InputEventKey or not e.pressed or e.echo or e.meta_pressed or e.ctrl_pressed:return
	gamepad=false
	var key: Key=e.physical_keycode if e.physical_keycode!=0 else e.keycode
	match key:
		KEY_ENTER,KEY_KP_ENTER:navigate('accept')
		KEY_ESCAPE:navigate('back')
		KEY_UP,KEY_W:navigate('up')
		KEY_DOWN,KEY_S:navigate('down')
		KEY_A,KEY_LEFT:navigate('left')
		KEY_D,KEY_RIGHT:navigate('right')
		KEY_SPACE:
			if mode=='ride':jump_edge=true
			else:navigate('accept')
		KEY_SHIFT:
			if mode=='ride':pulse_key=true
		KEY_F,KEY_F11:action('full')
		KEY_M:action('mute')
		KEY_H:action('hud')
		KEY_R:
			if mode in ['ride','count','pause','finish']:action('restart')
		KEY_P:action('race')
		KEY_T:
			if mode=='home':action('routes')
			elif mode=='routes':action('back')
		KEY_G:
			if mode in ['home','finish']:action('bikes')
			elif mode=='garage':action('back')
		KEY_C:
			if mode=='home':action('weather')
		KEY_O:
			if mode in ['home','pause']:action('settings')
			elif mode=='settings':action('back')
		KEY_TAB:
			if mode in ['home','pause']:action('guide')
			elif mode=='guide':action('back')
		KEY_BACKSPACE:action('center')
		KEY_V:
			if mode=='garage':action('preview')
		KEY_Q,KEY_E:
			if mode=='garage':inspect+=.49*(1. if key==KEY_E else -1.)
	if key>=KEY_1 and key<=KEY_8 and mode=='routes':action('row',key-KEY_1)
	if key>=KEY_1 and key<=KEY_6 and mode in ['home','garage']:
		action('bike_id',key-KEY_1)

func _physics_process(dt: float) -> void:
	if not ready_done or mode not in ['ride','count']:return
	if mode=='count':
		var last:=ceili(count)
		count=maxf(count-dt,0.)
		if count<=.0:start_now()
		elif last!=ceili(count):mixer.cue('tick',.45,1.-ceili(count)*.065)
		return
	var ids:=Input.get_connected_joypads()
	var steer:=float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var brake:=float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
	var pedal:=float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	var rear:=float(Input.is_physical_key_pressed(KEY_Q) or Input.is_physical_key_pressed(KEY_E))
	var low:=Input.is_physical_key_pressed(KEY_C)
	var jump:=jump_edge or Input.is_physical_key_pressed(KEY_SPACE)
	if not ids.is_empty():
		var pad: int=ids[0]
		var axis:=Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
		if steer==0.:steer=signf(axis)*pow(clampf((absf(axis)-.125)/.875,0.,1.),1.24)
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_LEFT):steer=-1.
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_RIGHT):steer=1.
		pedal=maxf(pedal,Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT))
		brake=maxf(brake,Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT))
		jump=jump or Input.is_joy_button_pressed(pad,JOY_BUTTON_A)
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_SHOULDER):rear=1.
		low=low or Input.is_joy_button_pressed(pad,JOY_BUTTON_RIGHT_SHOULDER)
	run.step(dt,steer,pedal,brake,jump,pulse_key,rear,low)
	if contest!=null:contest.step(dt)
	jump_edge=false
	pulse_key=false
	for event in run.effects:react(event)
	run.effects.clear()

func tell(text: String,tag: String,secs: float,number:=0.) -> void:
	msg=text
	msg_timer=secs
	msg_type=tag
	event_power=number

func vibrate(amount: float,duration: float) -> void:
	if not gamepad or profile.steady==1:return
	var ids:=Input.get_connected_joypads()
	if not ids.is_empty():Input.start_joy_vibration(ids[0],amount*.4,amount,duration)

func react(e: Array) -> void:
	effects.kick(run,e)
	match e[0]:
		'scored':tell(e[1],'scored',1.04,e[2])
		'ready':mixer.cue('tick',.34,1.52)
		'gate':mixer.cue('line',.34,1.+mini(7,run.streak)*.038)
		'launch':mixer.cue('rush',.47,1.06)
		'land':
			mixer.cue('land',clampf(.34+e[2]*.071,.45,.93),1.08-float(e[2])*.023)
			mixer.cue('spring',minf(.58,e[2]*.063),1.2-float(run.spec.travel)*.21)
			vibrate(clampf(e[2]*.069,.13,.7),.113)
		'gear':mixer.cue('shift',.18,1.31+.052*e[2])
		'tumble':mixer.cue('fall_l' if e[2]<0. else 'fall_r',.73)
		'stone':mixer.cue('impact_l' if e[2]<0. else 'impact_r',.78)
		'gust':mixer.cue('gust_l' if e[2]>0. else 'gust_r',.7)
		'wings':mixer.cue('wings',.51)
		'splash':
			mixer.cue('splash',e[2]*(.52 if course.snow else .82),1.43 if course.snow else .82+.17*e[2])
			vibrate(.21*e[2],.11)
			if profile.hint:tell('薄冰侧滑' if course.snow else '涉水减速','miss',.82)
		'flow':
			mixer.cue('flow',.66)
			tell('破风','flow',1.24)
		'fork','main':
			tell(e[1],'status',1.)
			mixer.cue('shift',.66)
		'skim':mixer.cue('rush',.64,1.42)
		'pass':
			mixer.cue('gust_l' if e[2]<0. else 'gust_r',.49,1.64)
			mixer.cue('line',.43,1.43)
		'cut':mixer.cue('green',.47,1.24)
		'miss':tell(e[1],'miss',.79)
		'hit':
			tell(e[1],'miss',.9)
			mixer.cue('hit',.69)
			vibrate(.56,.134)
		'crash':
			if run.over_edge!=0.:mixer.cue('rush',.7,.61)
			mixer.cue('wipe',.79)
			vibrate(.64,.224)
			tell(e[1],'crash',e[2])
		'respawn':
			cam_yaw=course.yaw(run.s)
			cam_roll=0.
			flash=.7
		'split':
			stage_timer=2.28
			last_split=int(e[2])
			mixer.cue('green',.48,.92+.043*last_split)
		'finish':
			book.commit(run,award_rank())
			mixer.cue('finish',.74)
			change('finish')

func award_rank() -> String:
	for j in range(3):
		if run.clock<=MEDALS[j]:return ['S','A','B'][j]
	return 'C'

func stand(dt: float) -> void:
	if cockpit and mode=='garage':
		cam.fov=66.
		cam.position=course.point(4.,0.,1.52)
		cam.rotation=Vector3(-.171,0.,0.)
		bike.pose(cam.fov,.12*sin(clock*1.81),0.,.018+.003*sin(clock*1.42),.0,0.,0.,.0,.024,0.)
		return
	var s:=-2.
	var pl:=course.point(s,.07,.002)
	var theta:=-.25+.071*sin(clock*.19)+(angle*.081)
	var bs:=Basis(Vector3.UP,-theta)
	var display:=mode=='garage'
	if display:
		var devices:=Input.get_connected_joypads()
		if not devices.is_empty():
			var val:=Input.get_joy_axis(devices[0],JOY_AXIS_RIGHT_X)
			if absf(val)>.19:inspect+=val*dt*2.27
	var swivel:= -1.87 - theta + angle + inspect + sin(clock*.243)*.107
	bike.arrange(pl,swivel,course.pitch(s))
	angle=lerpf(angle,0.,1.-exp(-dt*6.))
	cam.fov=40.5 if not display else 37.6
	var dx:=-.617 if not display else -.632
	var dist:=3.04+.052*cos(clock*.263) if not display else 3.39+.052*cos(clock*.4)
	var up:=.766+.073*sin(.26*clock) if not display else 1.166+.073*sin(.41*clock)
	var offset:=.665 if not display else .616
	cam.position=pl+bs*Vector3(dx,up,dist)
	cam.look_at(pl+bs*Vector3(dx,offset,0.))
	forest.stream(s)
	forest.cableway(s,0.)

func follow(dt: float) -> void:
	forest.stream(run.s)
	forest.cableway(run.s,run.clock)
	bike.silhouette.ride(run)
	bike.silhouette.position=run.position()
	bike.silhouette.rotation=Vector3(-course.pitch(run.s,run.alternate)+run.attitude+run.ramp_pitch,-course.yaw(run.s,run.alternate),-run.lean*.235)
	bike.surface(maxf(run.wet,run.hazards.residue),run.hazards.mud)
	weather_tick-=dt
	if weather_tick<=0.:
		if absf(forest.wet-run.wet)>.006:forest.weather(run.wet)
		weather_tick=.079
	var amount:=.21 if profile.steady else 1.
	var v:=run.v
	var f:=clampf(v/26.,0.,1.23)
	var ch:=run.frame
	var airborne:=run.airtime>0.
	var push:=clampf(run.surge*2.3,0.,1.)
	var shake:=run.crush*amount
	var flop:=smoothstep(0.,.69,run.crash_length-run.crash_timer) if run.crash_timer>0. else .0
	var approach:=clampf(1.8+v*.116,2.,5.) if not run.alternate else 1.
	var bearing:=course.yaw(run.s+approach,run.alternate)
	var drift:=atan(run.lateral/maxf(9.,v))
	var grade:=course.pitch(run.s+2.,run.alternate)+.106
	var roll:=(-run.lean*.14+ch.wind_force*.0031+ch.tail*.13)*amount
	var dive:=(ch.bar_load*.043-ch.pitch*.3+run.stance*.023-run.ramp_pitch*.37)*amount
	cam_yaw=lerp_angle(cam_yaw,bearing+drift*.29+ch.steering*.03+ch.tail*.27,1.-exp(-dt*15.6))
	cam_grade=lerpf(cam_grade,grade+dive-(run.attitude*.46+.063*float(run.jump_kind>0 and airborne))*amount,1.-exp(-dt*9.6))
	cam_roll=lerpf(cam_roll,roll,1.-exp(-dt*7.4))
	cam_fov=lerpf(cam_fov,67.5+(11.6*pow(f,1.44)+3.7*push+1.85*run.stance-ch.bar_load*2.1)*amount,1.-exp(-dt*5.))
	var rider:=clampf(ch.cadence*.011,0.,1.)*amount
	var rise:=sin(ch.crank*2.)*rider*.008
	var sway:=sin(ch.crank)*rider
	handle_lean=lerpf(handle_lean,run.lean,1.-exp(-dt*14.6))
	var eye:=1.565+rise+amount*(ch.head-ch.bar_load*.052-.135*run.stance-.062*run.charge)-flop*.67
	if mode=='count':eye+=sin(clock*2.86)*.014
	var side:=(ch.body_shift*amount+.012*sway+.023*shake*sin(clock*63.))
	cam.position=run.position()+Vector3.UP*eye+Vector3(cos(cam_yaw),0.,sin(cam_yaw))*side
	cam.rotation=Vector3(-cam_grade+ch.head_v*.008*amount+sin(clock*73.)*.018*shake,-cam_yaw+sin(clock*61.)*.026*shake,cam_roll+flop*.43*amount)
	if run.over_edge!=0.:
		var elapsed:=run.crash_length-run.crash_timer
		var yaw_out:=smoothstep(.02,.87,elapsed)
		cam.rotation.x-=.68*smoothstep(.12,1.57,elapsed)*amount
		cam.rotation.y-=run.over_edge*.89*yaw_out*amount
		cam.rotation.z=cam_roll-.63*yaw_out*run.over_edge*amount
	cam.fov=cam_fov
	# Body, frame, bars and slider are independent. Keep the contact patch legible on a hard hit.
	var bob:=.023*run.stance+(ch.height_f-ch.head)*.32+ch.jar*.018+.015*ch.bar_load+run.attitude*.108
	var reach:=(-ch.bar_load*.024+.022*run.stance+.014*run.charge+ch.pitch*.026)*amount
	var handle_pitch:=(run.attitude*.54+ch.pitch*.87+run.ramp_pitch*.47)*amount
	var hand_sway:=ch.incline_rate*.0032+ch.tail*.068+sway*.006
	var handle_roll:=ch.tail*.42-sway*.019+(ch.steering-ch.handle_lag)*.031
	bike.pose(cam.fov,ch.steering,handle_lean,bob*amount+rise*.46,handle_pitch,handle_roll*amount,run.spin,ch.fork_delta,reach,hand_sway*amount)
	var hose:=Vector2((ch.handle_lag-ch.steering)*.033+ch.wind_force*.0015,clampf(-ch.speed_f*.018-ch.pitch*.038,-.024,.028))
	bike.controls(run.brake,maxf(run.rear_brake,run.brake*.82),hose*amount,v if mode=='ride' else .0,run.surge/2.44*100. if push>0. else run.flow,push,cam_yaw)
	effects.render(run,profile.steady==1)
	if contest!=null:
		field.render(contest,profile.graphics)
		bike.ghost.hide()
	else:book.replay(run.clock,bike.ghost,run.position(),cam_yaw)

func post() -> void:
	var race:=mode=='ride'
	var veil:=.0
	if run.crash_timer>0. and race:
		veil=smoothstep(run.crash_length*.68,run.crash_length,run.crash_length-run.crash_timer)*.93
	lens.set_shader_parameter('velocity',minf(run.v/28.,1.) if race else .0)
	lens.set_shader_parameter('crash',run.crush if race else 0.)
	lens.set_shader_parameter('blink',run.blink if race else 0.)
	lens.set_shader_parameter('burst',clampf(run.surge*1.7,0.,1.) if race else 0.)
	var wet:=forest.wet
	if run.s>1168. and run.s<1194.:wet*=.27
	lens.set_shader_parameter('rain',wet if race and not course.snow else 0.)
	lens.set_shader_parameter('splash',run.hazards.spray*(.24 if course.snow else 1.)*(.42 if profile.steady else 1.) if race else 0.)
	lens.set_shader_parameter('age',run.hazards.spray_age)
	lens.set_shader_parameter('lean',run.hazards.spray_side)
	lens.set_shader_parameter('skid',run.frame.tail if race and not profile.steady else 0.)
	var toward:=forest.ray.normalized()
	var sun_angle:=maxf(.0,toward.dot(-cam.global_basis.z))
	var shaft:=smoothstep(.49,.855,sun_angle)*(1.-forest.wet)
	if profile.graphics==0 or not race:shaft=0.
	lens.set_shader_parameter('shaft',shaft)
	if shaft>.0:
		var pos:=cam.unproject_position(cam.global_position+toward*100.)
		lens.set_shader_parameter('sun_uv',pos/get_viewport().get_visible_rect().size)
	lens.set_shader_parameter('fade',maxf(veil,flash) if race else 0.)
	lens.set_shader_parameter('t',run.clock)
	lens.set_shader_parameter('park',float(bike.showroom.visible))
	lens.set_shader_parameter('blur_amount',.0 if profile.steady==1 else .78)

func _process(dt: float) -> void:
	if not ready_done:return
	dt=minf(.1,dt)
	clock+=dt
	if mode in ['home','garage']:stand(dt)
	if mode in ['ride','count']:
		follow(dt)
		stage_timer=maxf(stage_timer-dt,0.)
		flash=maxf(flash-dt*2.91,0.)
	if mode not in ['settings','guide','pause']:msg_timer=maxf(msg_timer-dt,0.)
	post()
	mixer.mix_all(dt,run,mode=='ride',mode not in ['count','ride'],forest.wet,contest)
	ui.queue_redraw()


func close_game() -> void:
	if not ready_done:return
	ready_done=false
	mixer.shutdown()
	await get_tree().create_timer(.39).timeout
	get_tree().quit()
