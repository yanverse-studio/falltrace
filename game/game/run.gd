## Trail-space riding model. Always stepped at 120 Hz. No cameras, UI, user files or Input here.
## Positive x is the rider's right. Heading is in radians, v is actual metres per second.
extends RefCounted

const Bike = preload('res://game/bicycle.gd')
const Trail = preload('res://game/trail.gd')
const Frame = preload('res://game/chassis.gd')
const Terrain = preload('res://game/hazards.gd')
const G := 10.8
const LAP := 2400.0
const SAMPLE_INTERVAL := 1.0/20.0
const GHOST_FIELDS := 7
var over_edge:=0.
var fall_velocity:=Vector3.ZERO
var fall_origin:=Vector3.ZERO
var snow_pack:=.0
var road: Trail
var spec: Dictionary
var bike_id := 0
var frame: Frame
var hazards:=Terrain.new()
var rear_brake:=.0
var stance:=.0
var grip:=1.
var low_pose:=false
var pump_latch:=false
var altitude:=.0
var climb:=.0
var actual_grade:=.0
var ramp_pitch:=.0
var weather := 0
var assist := true
var clock := 0.0
var s := 0.0
var x := 0.0
var v := 3.0
var lateral := 0.0
var steer := 0.0
var brake := 0.0
var pedal := 0.0
var lean := 0.0
var spin := 0.0
var rear_spin := 0.0
var lift := 0.0
var vz := 0.0
var attitude := 0.0
var charge := 0.0
var tuck := false
var airtime := 0.
var total_air := 0.
var launch_lock := 0.
var pump_time := 0.
var was_down:=false
var jump_kind := 0
var wet := 0.
var deck := false
var alternate := false
var fork_id := 0
var margin := 0.
var flow := 0.
var surge := 0.
var streak := 0
var peak_streak := 0
var points := 0
var top := 0.
var marks := 0
var flights := 0
var cuts := 0
var grazes := 0
var falls := 0
var impacts := 0
var attempts := 0
var split_times := []
var draft:=0.
var recording:=true
var trail_log := PackedFloat32Array()
var next_sample := 0.
var done := false
var effects := []
var crash_timer := 0.
var crash_length := 0.
var recovery := 0.
var crush := 0.
var blink := 0.
var scrape_lock := 0.
var close_time := 0.
var reset_at := 0.
var upcoming_gate:=0
var upcoming_ramp:=0
var obstacles: Array
var jumps: Array
var gates: Array
var splits: Array
var forks: Array
var passed_obstacle := 0
var assist_factor:=1.

func _init(course: Trail, frame_id: int, climate: int, guided: bool) -> void:
	road=course
	bike_id=frame_id
	spec=Bike.SPECS[frame_id]
	frame=Frame.new(spec,v)
	weather=climate
	assist=guided
	assist_factor=.90 if assist else 1.22
	obstacles=[]
	for a in road.desc.rocks: obstacles.append([a[0],a[1],a[2],.83])
	for a in road.desc.logs: obstacles.append([a[0],a[1],a[2],.42])
	obstacles.sort_custom(func(a,b):return a[0]<b[0])
	jumps=road.desc.ramps
	gates=road.desc.gates
	splits=road.desc.sections
	forks=road.desc.forks
	wet=wetness()
	deck=true
	margin=road.width(0.)

func wetness() -> float:
	if weather==1:return 0.
	if weather==2:return 1.
	return smoothstep(815.,1045.,s)*(1.-smoothstep(1420.,1700.,s))

func position() -> Vector3:
	if over_edge!=.0:
		var dt:=crash_length-crash_timer
		return fall_origin+fall_velocity*dt-Vector3.UP*(.5*G*dt*dt)
	return road.point(s,x,lift,alternate)

func award(reason: String, power: float, score: int) -> void:
	streak+=1
	peak_streak=maxi(streak,peak_streak)
	points+=roundi(score*(1+.1*mini(streak-1,8)))
	var old:=flow
	flow=minf(100.,flow+power)
	_event('scored',reason,power)
	if flow>=50. and old<50.:_event('ready')

func _event(kind: String, caption:='', amount:=0.) -> void:
	effects.append([kind,caption,amount])

func _launch(push: float, kind: int) -> void:
	airtime=.0001
	frame.watts=.0
	frame.delivery=.0
	jump_kind=kind
	vz=push
	altitude=road.base_height(s,x,alternate)+lift
	climb=push-v*actual_grade+road.slope(s,alternate)*lateral
	pump_time=0.
	attitude=(.044 if kind==0 else .077)+ramp_pitch*.22
	charge=0.
	tuck=false
	launch_lock=.24
	_event('launch','',push)

func _land() -> void:
	var timed:=pump_time>0.
	var trim:=absf(attitude+.034)
	var impact:=clampf(absf(vz)*(.92+1.54*trim)/float(spec.travel),.3,15.)
	frame.strike(impact*(.58 if timed else .98),attitude)
	pump_latch=timed
	if timed and airtime>.34 and trim<.194:
		v+=2.16
		award('压坡着陆',23.,260)
	elif jump_kind>0 and absf(attitude)<.146 and airtime>.4 and impact<=9.8:
		v+=.84
		award('干净着陆',10.,125)
	elif impact>9.8 or trim>.19:
		v*=.86
		streak=0
		_event('miss','落地过重')
	if jump_kind>0:flights+=1
	_event('land','',impact)
	pump_time=0.
	airtime=0.
	attitude=0.
	launch_lock=.155
	lift=0.
	vz=0.

func _bump(msg: String, force: float) -> void:
	crush=maxf(crush,force)
	frame.strike(force*6.42,-.15)
	impacts+=1
	streak=0
	flow=maxf(0.,flow-16.)
	v*=1.-.4*force
	surge=0.
	scrape_lock=.68
	_event('hit',msg,force)

func _crash(msg: String, reset: float, penalty: float) -> void:
	if crash_timer>0.:return
	falls+=1
	flow=maxf(0.,flow-25.)
	surge=0.
	streak=0
	v=0.
	pedal=.0
	frame.cadence=.0
	frame.delivery=.0
	frame.watts=.0
	airtime=0.
	crash_timer=penalty
	crash_length=penalty
	crush=1.
	reset_at=reset
	_event('crash',msg,penalty)

func to_center() -> void:
	if not done and crash_timer<=0.:
		_crash('返回赛道',s,1.25)

func _recover() -> void:
	# Keep station monotonic so a recovery can never farm a split or gate twice.
	s=reset_at
	draft=0.
	over_edge=.0
	fall_velocity=Vector3.ZERO
	x=0.
	lateral=0.
	steer=0.
	lean=0.
	lift=0.
	vz=0.
	v=8.1
	charge=0.
	attitude=0.
	frame=Frame.new(spec,v)
	stance=.0
	brake=.0
	rear_brake=.0
	pedal=.0
	ramp_pitch=.0
	hazards.depth=.0
	hazards.spray=.0
	pump_latch=false
	pump_time=0.
	tuck=false
	if alternate:
		alternate=false
		fork_id+=1
	recovery=1.04
	_event('respawn')

func _enter_link(id: int) -> void:
	var p:=road.point(s,x,0.,alternate)
	alternate=true
	var a:=road.yaw(s,true)
	x=clampf((p-road.point(s,0.,0.,true)).dot(Vector3(cos(a),0.,sin(a))),-2.,2.)
	lateral*=.38
	attempts+=1
	_event('fork','进入飞跃线')

func _exit_link() -> void:
	var p:=road.point(s,x,0.,true)
	alternate=false
	var a:=road.yaw(s)
	x=clampf((p-road.point(s)).dot(Vector3(cos(a),0.,sin(a))),-2.,2.)
	lateral*=.54
	fork_id+=1
	cuts+=1
	award('飞跃抄近路',32.,750)
	_event('cut')

func _check_events(was: float) -> void:
	if fork_id<forks.size():
		var seg: Array=forks[fork_id]
		var first: float=seg[0]
		var last: float=seg[1]
		if not alternate and was<first+4. and s>=first+4.:
			if x*float(seg[2])>.57:
				_enter_link(fork_id)
			else:
				fork_id+=1
				_event('main','主栈道')
		elif alternate:
			var edge: float = first+seg[4]
			var landing: float = first+seg[5]
			if was<edge and s>=edge and airtime==0.:
				lift=1.08
				_launch(3.61+.074*(v-13.85)+charge*.43,2)
			elif s>=edge and s<landing and airtime==0.:
				_crash('没跨过断桥 · 需要 50 km/h',s,2.2)
			elif s>=last-3.:
				_exit_link()
	if upcoming_ramp<jumps.size():
		var jump: Array=jumps[upcoming_ramp]
		if s>=jump[0]:
			if airtime==0. and absf(x)<2.45:
				lift=jump[1]
				_launch(clampf(1.74+.114*v*sqrt(float(jump[1]))+charge*.68,1.35,6.08),1)
			upcoming_ramp+=1
	if upcoming_gate<gates.size():
		var gate: Array=gates[upcoming_gate]
		if s>=gate[0]:
			if absf(x-float(gate[1]))<=.98 and lift<1.48:
				marks+=1
				award('穿门',21.,180)
				_event('gate')
			upcoming_gate+=1
	if passed_obstacle<obstacles.size():
		var rock: Array=obstacles[passed_obstacle]
		if s>=rock[0]-.35:
			var clear:=absf(x-float(rock[1]))-float(rock[2])-.142
			if recovery<=.0:
				if clear<0. and lift<float(rock[3]):
					if clear<-.5 and v>17.35:
						_crash('撞上障碍',s,1.47)
					else:
						_bump('碰撞减速',.92)
						lateral=-signf(float(rock[1]))*2.67
				elif clear<.0 and lift>=float(rock[3]):
					award('飞越障碍',18.,220)
				elif clear<=.49 and v>12.5:
					grazes+=1
					award('极限擦身',16.,145)
					_event('skim')
			passed_obstacle+=1
	if split_times.size()+1<splits.size() and s>=splits[split_times.size()+1]:
		split_times.append(clock)
		if s>=LAP:
			done=true
			_event('finish')
		else:_event('split',road.area.sectors[split_times.size()],float(split_times.size()))

func _boundaries(dt: float) -> void:
	var w:=road.width(s,alternate)
	margin=w-absf(x)
	if alternate and margin<.03:
		_crash('偏离飞跃线',s,2.04)
		return
	if alternate:return
	# On an exposed shoulder there is no guardrail to rebound from. Inertia takes the
	# bike along a world-space parabola. Stop station progress until the reset so
	# jumping off can never bypass a turn, a checkpoint or a timed event.
	if margin<.59 and road.exposure(s)*x>0. and recovery<=.0:
		if margin<=.015:
			fall_origin=position()
			over_edge=signf(x)
			var tangent:=Basis(Vector3.UP,-road.yaw(s))
			fall_velocity=tangent*Vector3(over_edge*maxf(6.8,absf(lateral)),clampf(vz-v*actual_grade,-6.,1.),-clampf(v*.53,3.,14.))
			_crash('冲出悬崖',s,2.12)
			return
		if margin<.38:v=maxf(.1,v-1.8*dt)
	elif margin<.47:
		var sign_side:=signf(x)
		if margin<.11 and absf(lateral)>4.7 and v>19. and recovery<=0. and not deck:
			_crash('冲出弯道',s,1.67)
			return
		if margin<.23:
			x=sign_side*(w-.23)
			if scrape_lock<=0. and recovery<=0.:
				_bump('擦碰护栏' if deck else '偏离路面',.59 if deck else .67)
			lateral=-sign_side*maxf(.83,absf(lateral)*.43)
		else:
			lateral-=sign_side*dt*6.
			v=maxf(.1,v-dt*(4. if deck else 6.))
	if margin>.33 and margin<.8 and v>15.:
		close_time+=dt
		if close_time>.49:
			close_time=-.8
			grazes+=1
			award('贴边过弯',12.,100)
			_event('skim')
	else:close_time=move_toward(close_time,0.,dt*.64)

func _sample() -> void:
	if not recording:return
	if clock+0.0002<next_sample and not done:return
	var pt:=position()
	trail_log.append_array(PackedFloat32Array([clock,s,pt.x,pt.y,pt.z,road.yaw(s,alternate),lean]))
	next_sample+=SAMPLE_INTERVAL

func _in_flight(dt: float,crouch: bool) -> void:
	airtime+=dt
	total_air+=dt
	if crouch and not was_down and airtime>.13:
		pump_time=.266
	# Trim about the centre of mass; the wheels follow a ballistic world-space
	# path rather than staying glued to a changing grade or to the bank.
	attitude=lerpf(attitude,.184*brake-.084*pedal,1.-exp(-dt*4.74))
	altitude+=climb*dt-.5*G*dt*dt
	climb-=G*dt
	var height:=altitude-road.base_height(s,x,alternate)
	vz=(height-lift)/dt
	lift=height
	if lift<=0.:
		var in_gap:=false
		if alternate:
			var f:Array=forks[fork_id]
			in_gap=s>=float(f[0])+float(f[4]) and s<float(f[0])+float(f[5])-.2
		if in_gap:_crash('没跨过断桥 · 需要 50 km/h',s,2.2)
		else:_land()

func _surface(dt: float) -> void:
	var rise:=0.
	lift=0.
	if alternate:
		var edge:float=forks[fork_id][0]+forks[fork_id][4]
		if s<edge:
			lift=1.08*smoothstep(edge-6.,edge,s)
			rise=.16*smoothstep(edge-6.,edge-2.,s)
	elif absf(x)<2.45:
		lift=road.lip(s)
		rise=clampf(road.lip(s+.4)-road.lip(s-.6),0.,.35)
	ramp_pitch=lerpf(ramp_pitch,rise,1.-exp(-dt*21.))

func step(dt: float, turn: float, drive: float, slowing: float, crouch: bool, fire: bool, rear:=.0, aero:=false) -> void:
	if done:return
	clock+=dt
	crush=move_toward(crush,0.,dt*1.93)
	blink=move_toward(blink,0.,dt*1.48)
	if crash_timer>0.:
		crash_timer=maxf(0.,crash_timer-dt)
		if crash_timer<=0.:_recover()
		_sample()
		return
	launch_lock=maxf(0.,launch_lock-dt)
	recovery=maxf(0.,recovery-dt)
	scrape_lock=maxf(0.,scrape_lock-dt)
	pump_time=maxf(0.,pump_time-dt)
	surge=maxf(0.,surge-dt)
	var was:=s
	wet=wetness()
	deck=road.on_wood(s) or road.lip(s)>.05
	var curve:=road.bend(s,alternate)
	var bank:=road.slope(s,alternate)
	actual_grade=road.grade(s,x,alternate)
	var moisture:=maxf(wet,hazards.residue*.69)
	var water_loss:=.14 if bike_id==1 else .32
	grip=float(spec.grip)*(1.-moisture*float(spec.wet_loss)*(1.39 if deck else 1.))*(1.-hazards.depth*water_loss)
	if road.snow:
		# A firmer rut, loose powder on either side and slick meltwater in the fords.
		snow_pack=.0 if deck else .43+.26*wet+smoothstep(1.15,2.84,absf(x))*.31
		grip*=1.-snow_pack*(.115 if bike_id==1 else .315)
		if hazards.depth>.0:grip*=1.-hazards.depth*(.21 if bike_id==1 else .45)
	elif road.zone==3 and not deck:
		grip*=1.-.12*smoothstep(1.2,2.83,absf(x))
	brake=move_toward(brake,clampf(slowing,0.,1.),dt*6.54)
	rear_brake=move_toward(rear_brake,clampf(rear,0.,1.),dt*8.81)
	var push:=clampf(drive,0.,1.)
	pedal=move_toward(pedal,push,dt*(6.5 if push>pedal else 13.6))
	steer=move_toward(steer,clampf(turn,-1.,1.),dt*(8.67 if turn*steer<=0. else 7.16)*float(spec.turn))
	if fire and flow>=50. and surge<=0. and maxf(brake,rear_brake)<.1:
		surge=2.44
		flow-=50.
		blink=1.
		_event('flow','破风')
	if not crouch:pump_latch=false
	if airtime<=0.:
		if crouch and not pump_latch and launch_lock<=0.:
			tuck=true
			charge=minf(1.,charge+1.82*dt)
		elif tuck and launch_lock<=0.:
			if v>4.:_launch((2.67+charge*2.29)*clampf(1.+(16.4-spec.kg)*.018,.91,1.12),0)
			charge=0.
			tuck=false
	low_pose=aero and airtime<=0.
	var want:=maxf(charge,float(low_pose))*(1.-brake*.78)
	stance=lerpf(stance,want,1.-exp(-dt*8.24))
	frame.powertrain(dt,self,grip,actual_grade,airtime>0.)
	var limit:=float(spec.speed)+(6.12 if surge>0. else 0.)
	if v>limit:v=move_toward(v,limit,dt*4.2)
	v=minf(v,35.8)
	frame.track(dt,self,grip,curve,bank)
	var path_dist:=v*dt*sqrt(maxf(.66,1.-pow(lateral/maxf(v,.1),2.)))
	s=minf(LAP,s+path_dist/(road.metric(s,alternate)*clampf(1.-x*curve,.85,1.15)))
	if airtime>0.:
		ramp_pitch=move_toward(ramp_pitch,0.,dt*2.75)
		_in_flight(dt,crouch)
	else:_surface(dt)
	was_down=crouch
	if crash_timer<=0.:
		hazards.advance(dt,self,was)
		_check_events(was)
		if crash_timer<=0.:_boundaries(dt)
	v=minf(v,35.8)
	top=maxf(top,v)
	frame.suspension(dt,self)
	_sample()
