## Two sprung contact patches and a separately damped rider. Metres, seconds, radians.
## Front compression and rear squat have different load, travel, rates and timing.
extends RefCounted
const Trail = preload('res://game/trail.gd')
const RIDER_KG := 75.
const PEAK_TORQUE_NM := 56.
# Local to the bottom bracket, right spindle at the top of its stroke.
const SPINDLE := Vector3(.162,.17,0.)
const ANKLE := Vector3(0.,.083,.029)
var base: float
var mass: float
var rolling_mass: float
var fork: float
var shock: float
var sag_f: float
var sag_r: float
var damping: float
var front_load := .45
var fork_delta := .0
var rear_delta := .0
var height_f := .0
var height_r := .0
var speed_f := .0
var speed_r := .0
var ground_f := .0
var ground_r := .0
var pitch := .0
var head := .0
var head_v := .0
var jar := .0
var stroke_energy := .0
var delayed_hit := .0
var front_delayed:=false
var shift_delay:=.0
var hit_timer := .0
var wheel_front := .0
var wheel_rear := .0

var cadence := .0
var crank := .0
var slip := .0
var tail := .0
var steering := .0
var bar_load := .0

var incline_rate := .0
var handle_lag := .0
var body_shift := .0
var shift_v := .0
var drift_timer := .0
var drift_cool := .0
var gear := 0
var ring_rate := .0
var delivery := 0.
var watts := 0.
var wind_force := .0

# The bike faces -Z. Positive cadence turns about -X: top -> front -> bottom.
# Mirror the entire spindle vector, not the sense of rotation of the left leg.
static func crank_basis(phase: float) -> Basis:
	return Basis(Vector3.RIGHT,-phase)

static func pedal_pose(turn: Basis,side: float,rpm: float) -> Transform3D:
	var pin:=turn*SPINDLE*side
	# The bearing lets the platform stay level with only a small ankle flex.
	var flex:=-.11*pin.z/SPINDLE.y*clampf(rpm/80.,0.,1.)
	return Transform3D(Basis(Vector3.RIGHT,flex),pin)

func _init(spec: Dictionary, speed: float) -> void:
	base=spec.base*.001
	mass=RIDER_KG+float(spec.kg)
	rolling_mass=mass+float(spec.inertia)
	fork=spec.fork*.001
	# Even a rigid rear triangle has a pneumatic tyre; no rear damper on Lark.
	shock=maxf(.031,spec.shock*.001)
	sag_f=fork*.265
	sag_r=shock*.302
	damping=spec.damping
	wheel_front=speed
	wheel_rear=speed

func strike(strength: float,trim:=.0) -> void:
	# Negative attitude = front wheel first. Second contact and crank kick lag it.
	var bias:=clampf(trim*3.24,-.45,.45)
	var front:=strength*(.79-bias*.81)
	var rear:=strength*(.62+bias*.79)
	front_delayed=trim>.022
	if front_delayed:
		speed_r-=rear
		delayed_hit=front
	else:
		speed_f-=front
		delayed_hit=rear
	hit_timer=.035+absf(trim)*.21
	head_v-=strength*(.143 if shock>.05 else .22)
	jar=clampf(strength*.133,.1,1.)

func _wheels(dt: float,r,ground: bool) -> void:
	var spec:Dictionary=r.spec
	var response:float=dt*(185.-spec.inertia*10.)
	if ground:
		wheel_front=move_toward(wheel_front,r.v*(1.-r.brake*.043),response)
		wheel_rear=move_toward(wheel_rear,r.v*(1.-slip*.935),response*(1.-.26*slip))
	else:
		wheel_front=move_toward(wheel_front,0.,(.36+21.*r.brake)*dt)
		wheel_rear=move_toward(wheel_rear,0.,(.47+23.*maxf(r.brake,r.rear_brake))*dt)
	# The freehub decouples pedal speed from the rear wheel. The single speed has no shift steps.
	var ratio:=clampf(1.14+float(gear)*.55,1.,5.) if r.bike_id!=3 else 3.98
	var rpm:=wheel_rear*60./(TAU*.001*float(spec.rear)*ratio)
	shift_delay=maxf(0.,shift_delay-dt)
	if ground and r.bike_id!=3 and shift_delay<=0. and slip<.14 and delivery>.18:
		var old:=gear
		if rpm>122. and gear<7:gear+=1
		elif rpm<76. and gear>0:gear-=1
		if gear!=old:
			shift_delay=.201
			if delivery>.3:r._event('gear','',float(gear))
	cadence=move_toward(cadence,clampf(rpm,0.,133.)*delivery,dt*366.)
	crank=fmod(crank+cadence*dt*TAU/60.,TAU)
	ring_rate=clampf(wheel_rear/(.001*float(spec.rear)*65.),0.,1.38)
	r.spin+=maxf(0.,wheel_front)*dt
	r.rear_spin+=maxf(0.,wheel_rear)*dt

func powertrain(dt: float,r,grip: float,sine: float,airborne: bool) -> void:
	var spec: Dictionary=r.spec
	var speed: float=r.v
	var paddle: float=maxf(r.rear_brake,r.brake)
	var running:=smoothstep(.4,5.,speed)
	var low:=1.-smoothstep(9.,24.,speed)
	var normal:=sqrt(maxf(.7,1.-sine*sine))
	var old_load:=front_load
	var assist:float=(176.*low*r.pedal if r.bike_id==4 else 0.)
	var effective:float=r.pedal*(1.-paddle)*(1.-.48*r.stance)
	var brake_floor:=.38+.62*clampf(grip,.45,1.1)
	var front_stop:float=float(spec.brake)*.73*r.brake*brake_floor*clampf(old_load/.53,.71,1.05)
	var rear_stop:=minf(float(spec.brake)*.36*maxf(r.rear_brake,r.brake*.83),10.8*(1.-old_load)*grip)
	var braking:float=front_stop+rear_stop
	var weight:=clampf(.45+.68/base*(running*braking/9.81+sine*.49)-.041*effective-.065*r.stance-.077*running*r.brake,.19,.86)
	if airborne:weight=.45
	front_load=lerpf(old_load,weight,1.-exp(-dt*13.))
	# Hard rear braking can exceed the lightened rear patch on a wet deck.
	var lock:=clampf((.34*r.brake+.97*r.rear_brake)-.79*(1.-front_load)*grip,0.,1.)
	var over:=smoothstep(.55,1.,r.brake)*absf(r.steer)*(.46+.44*(1.-grip))
	var target:=clampf((lock+over)*running,0.,1.) if not airborne else 0.
	slip=lerpf(slip,target,1.-exp(-dt*(9. if target>slip else 6.6)*clampf(grip,.64,1.24)))
	delivery=effective if not airborne else .0
	_wheels(dt,r,not airborne)
	var tuck_drag:float=1.-.42*r.stance
	var air:float=.61*float(spec.drag)*tuck_drag*speed*speed*(1.-.36*r.draft)
	var gravity:=mass*9.81*sine
	var roll:float=mass*9.81*normal*(.0115 if r.deck else spec.rolling)*(1.+r.wet*(.13 if r.deck else .42))
	if r.road.snow:roll*=1.+r.snow_pack*(.37 if r.bike_id==1 else .96)
	if r.road.zone==3 and not r.deck:roll*=1.+.44*smoothstep(1.3,2.98,absf(r.x))
	var ground_loss:=.0
	var thrust:=.0
	if not airborne:
		var cadence_limit:=1.-.47*smoothstep(24.,33.,speed)
		var pulse:=1.-.088*cos(2.*crank)*running
		# Simulated crank input, not total wheel propulsion. Exclude gravity,
		# motor, arcade multiplication and boost. Damp the two peaks per turn.
		var torque:=PEAK_TORQUE_NM*delivery*cadence_limit*pulse
		watts=lerpf(watts,torque*cadence*TAU/60.,1.-exp(-dt*6.)) if delivery>0. and cadence>0. else .0
		# Arcade pedal torque is boosted, but *only* when a crank is actually driven.
		thrust=delivery*((148.+482.*exp(-speed*.155)+244.*(1.-smoothstep(1.,10.,speed)))*float(spec.drive)*cadence_limit*pulse+assist)
		var scrub:float=(absf(r.lateral)*.127+.58*slip+.43*absf(r.lean*r.steer))*running
		var ford:float=r.hazards.depth*speed*speed*(.017 if r.bike_id==1 else .028)
		if r.road.snow:ford*=.14
		ground_loss=roll+mass*(braking+scrub+ford)
	else:
		watts=.0
		# Velocity is projected along the nominal slope while flying. Vertical gravity
		# is integrated separately against the actual ground under the trajectory.
		gravity=0.
	var boost:=mass*5.6*(1.-paddle) if r.surge>0. and not airborne else .0
	var accel:float=(gravity+thrust+boost-air-ground_loss)/rolling_mass
	r.v=maxf(0.,speed+accel*dt)
	bar_load=lerpf(bar_load,clampf((-accel-1.)*.068,-.45,1.)*running,1.-exp(-dt*11.))

func track(dt: float,r,grip: float,curve: float,bank: float) -> void:
	var spec:Dictionary=r.spec
	var v:float=r.v
	var in_air:bool=r.airtime>0.
	var control:=clampf(v*.18,0.,1.)
	var ratio:=clampf(1.08/grip,.8,1.48)
	var late:=smoothstep(14.,33.,v)
	var turn_strength:=float(spec.turn)*clampf(1.27/base,.91,1.1)
	var corner_load:=curve*v*v
	# Banking props up the inside tyre; the combined brake/lateral limit shrinks on wet timber.
	var inertia:float=(corner_load+bank*minf(14.,v*.58))*r.assist_factor*ratio
	var force:=24.45*turn_strength*clampf(grip,.74,1.08)
	var bite:=sqrt(maxf(.37,1.-pow(r.brake*(.61+.21*late),2.)))
	var center:=.86 if r.assist else .18
	if r.alternate:
		center=3.96 if r.assist else 1.54
		force*=.66
		if r.s<float(r.forks[r.fork_id][0])+17.:center+=4.2
	var sustain:=clampf(absf(r.steer)*.74+absf(corner_load)*.027,0.,1.)
	var yaw:float=slip*clampf(.22*r.steer+corner_load*.0055,-.24,.24)*sustain
	tail=lerpf(tail,yaw,1.-exp(-dt*(6.1 if absf(yaw)>absf(tail) else 3.87)))
	var rate:=4.38+maxf(0.,.14*(18.-v))
	rate*=1.-.24*slip
	if r.road.snow:rate*=1.-.29*r.snow_pack-.27*r.hazards.depth
	var command:float=float(r.steer)*force*bite*(1.-.07*r.stance)
	wind_force=r.hazards.wind*(1.-r.stance*.69)*(1.44 if in_air else 1.)*93./mass
	var response:float=command-inertia-center*r.x+wind_force+tail*13.
	if in_air:
		response=.27*command-.47*inertia-.3*center*r.x+wind_force
		rate*=.48
	r.lateral+=dt*(response*control-rate*r.lateral)
	r.lateral=clampf(r.lateral,-8.5,8.5)
	r.x+=r.lateral*dt*control
	# Countersteer on turn-in, body follows, wheel unwinds toward corner exit.
	var target_lean:=clampf(.65*r.steer+curve*v*.68-wind_force*.028+tail*1.42,-1.,1.)*control
	var freq:=10.4*sqrt(turn_strength)*(1.-.12*late)
	incline_rate+=dt*((target_lean-r.lean)*freq*freq-1.64*freq*incline_rate)
	r.lean=clampf(r.lean+dt*incline_rate,-1.1,1.1)
	var steering_angle:=clampf(float(r.steer)*lerpf(1.1,.64,late)+.33*r.lean-incline_rate*.16-tail*2.66,-1.24,1.24)
	steering=lerpf(steering,steering_angle,1.-exp(-dt*23.))
	handle_lag=lerpf(handle_lag,steering,1.-exp(-dt*6.5))
	var shift:=clampf(r.lean*.19+r.lateral*.0077+tail*.13,-.252,.252)
	shift_v+=dt*(103.*(shift-body_shift)-16.6*shift_v)
	body_shift+=dt*shift_v
	# Award only a controlled skid with a clean exit, never repeatedly for holding the brake.
	drift_cool=maxf(0.,drift_cool-dt)
	if r.rear_brake>.54 and slip>.32 and absf(tail)>.032 and absf(curve)>.012 and v>11. and not in_air and r.margin>.51:
		drift_timer+=dt
	elif r.rear_brake<.18:
		if drift_timer>.13 and drift_cool<=0. and r.margin>.54 and r.scrape_lock<=0. and v>10.:
			r.award('控滑出弯',14.,175)
			drift_cool=2.1
		drift_timer=0.
	if in_air or r.scrape_lock>0. or r.margin<.33 or (absf(curve)<.005 and absf(tail)<.03):drift_timer=0.

func suspension(dt: float,r) -> void:
	var road:Trail=r.road
	var airborne:bool=r.airtime>0.
	var d:=base*.5/road.metric(r.s,r.alternate)
	var lead:=clampf(r.lateral/maxf(5.,r.v),-.6,.6)*base*.5
	ground_f=0. if airborne else road.tread(r.s+d,r.x+lead,r.alternate)
	ground_r=0. if airborne else road.tread(r.s-d,r.x-lead,r.alternate)
	var crest:=0.
	if not airborne and not r.alternate:
		var y:=road.base_height(r.s,r.x,false)
		var a:=road.base_height(r.s-d,r.x-lead,false)
		var b:=road.base_height(r.s+d,r.x+lead,false)
		crest=clampf(((a+b)*.5-y)*minf(25.,r.v*r.v*.05),-.115,.128)
	var transfer:=front_load-.45
	var load:float=crest+jar*.276+absf(r.lean)*.052+r.charge*.202
	var pitch_f:=ground_f-fork*clampf(transfer*1.06+load,-.24,.596)
	var pitch_r:=ground_r-shock*clampf(-transfer*.69+load,-.26,.586)
	if airborne:
		pitch_f=sag_f
		pitch_r=sag_r
	if hit_timer>0.:
		hit_timer-=dt
		if hit_timer<=0.:
			if front_delayed:speed_f-=delayed_hit
			else:speed_r-=delayed_hit
	var wf:=21.6*sqrt(.18/fork)
	var wr:=20.5*sqrt(.17/shock)
	# Semi-implicit, damped second-order response. Slower rebound than compression.
	speed_f+=dt*((pitch_f-height_f)*wf*wf-(1.48 if speed_f<0. else 2.16)*damping*wf*speed_f)
	speed_r+=dt*((pitch_r-height_r)*wr*wr-(1.48 if speed_r<0. else 2.16)*damping*wr*speed_r)
	height_f=clampf(height_f+dt*speed_f,ground_f+sag_f-fork,ground_f+sag_f)
	height_r=clampf(height_r+dt*speed_r,ground_r+sag_r-shock,ground_r+sag_r)
	fork_delta=ground_f-height_f
	rear_delta=ground_r-height_r
	pitch=lerpf(pitch,(height_f-height_r)/base,1.-exp(-dt*23.))
	var mean_height:=height_f*.54+height_r*.46
	head_v+=dt*(167.*(mean_height-head)-19.2*head_v)
	head+=dt*head_v
	jar=move_toward(jar,0.,dt*4.6)
	var rough:=minf(1.,(absf(speed_f)+absf(speed_r))*.55+absf(fork_delta-rear_delta)*4.)
	stroke_energy=lerpf(stroke_energy,rough if not airborne else .0,1.-exp(-dt*17.))
