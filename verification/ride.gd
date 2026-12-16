# Deterministic integration tests, no disk writes in the player's profile.
extends SceneTree
const Course = preload('res://game/trail.gd')
const Run = preload('res://game/run.gd')
const FileBook = preload('res://game/records.gd')
const STEP := 1.0 / 120.0
class Data:
	var data: Dictionary
	var arrays := {}
var road: Course
var laps := 0
var checks := 0
var fails := 0

func expect(ok: bool, case_name: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		printerr('FAILED: ',case_name)

const Archive = preload('res://game/archive.gd')

func load_road(id:int):
	var f := Archive.Reader.new('res://meshes/ridge'+Course.suffix(id)+'.ride')
	var data := Data.new()
	expect(f.get_buffer(4).get_string_from_ascii()=='FTR2','mesh header')
	var header: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	f.cursor=f.data.size()-int(header.arrays.alignment[0] * header.arrays.alignment[1] * 4)
	data.data = header.data
	data.arrays.alignment = f.get_buffer(f.data.size()-f.cursor).to_float32_array()
	road = Course.new(data)
	expect(road.length==2400 and road.desc.drop==road.info.drop,'grade matches atlas')
	expect(road.route==id and road.zone==id/8,'package id')
	expect(road.desc.gates.size()==31 and road.desc.ramps.size()==11,'features')
	if road.zone>0:
		var side:float=road.edges[0][2]
		var near:float=road.edges[0][0]+12.
		var h:=probe(0,1,near,20.)
		h.x=(road.width(h.s)-.001)*side
		h.lateral=4.38*side
		h.step(STEP,side,1.,0.,false,false)
		var start:=h.position()
		expect(h.over_edge==side and h.falls==1 and h.v==0.,'real open edge')
		for i in range(139):h.step(STEP,side,1.,0.,false,false)
		expect(h.position().y<start.y-6. and h.s<near+.8 and h.crash_timer>0.,'gravity in the ravine')
		for i in range(117):h.step(STEP,0.,1.,0.,false,false)
		expect(h.v>7. and abs(h.x)<.26 and h.over_edge==0. and h.falls==1,'recover without a shortcut')
		var other:=probe(0,1,near,12.)
		other.x=-side*road.width(near)
		other.step(STEP,0.,0.,0.,false,false)
		expect(other.over_edge==0. and other.falls==0,'opposite shoulder has ground')
	if road.snow:
		var normal:=probe(0,1,84.,21.)
		var frost:=probe(1,1,84.,21.)
		for i in range(32):
			normal.step(STEP,0.,0.,1.,false,false)
			frost.step(STEP,0.,0.,1.,false,false)
		expect(normal.grip<.93 and frost.grip>normal.grip and normal.v>frost.v,'snow grip and braking')

func _init():
	var args:=OS.get_cmdline_user_args()
	var full:=args.has('full')
	for id in range(32):
		if args.has('district') and id/8!=int(args[args.find('district')+1]):continue
		load_road(id)
		if id==0:
			boundary_tests()
			mechanical_tests()
			event_tests()
		for frame in range(6):
			for sky in range(3):
				for assisted in range(2):
					if not full and id!=0 and (sky!=(frame+id)%3 or assisted!=(frame+id)%2):continue
					var heat:=drive(frame,sky,assisted,(frame+sky+assisted+id)%2==1 if full or id==0 else (frame+id)%2==1)
					if id==0 and frame==0 and sky==0 and assisted==1:validate_ghost(heat)
	print('ROUTE TEST: ',laps,' complete runs | ',checks,' assertions | ',fails,' failures')
	quit(1 if fails>0 else 0)

func boundary_tests() -> void:
	var r:=Run.new(road,0,0,true)
	for j in range(80):r.step(STEP,0,0,1,false,false)
	expect(r.v==0.0,'brake holds')
	for j in range(200):r.step(STEP,0,1,0,false,false)
	expect(r.v>8.,'restart from stop')
	for j in range(48):r.step(STEP,.5,1,0,true,false)
	expect(r.tuck and r.charge>.6 and r.x>.2,'steering and preload')
	for j in range(25):r.step(STEP,0,1,0,false,false)
	expect(r.lift>.35 and r.airtime>.15,'release jumps')
	for j in range(96):r.step(STEP,0,0,0,false,false)
	expect(r.lift<.05 and r.airtime==0.,'gravity lands')
	r.flow=49.
	r.step(STEP,0,1,0,false,true)
	expect(r.surge==0.,'not charged')
	r.flow=53.
	r.step(STEP,0,1,0,false,true)
	expect(r.surge>2.3 and r.flow==3.,'charge consumption')
	var old:=r.s
	r.to_center()
	for j in range(156):r.step(STEP,0,0,0,false,false)
	expect(r.crash_timer<.01 and r.v>=8. and abs(r.x)<.1 and r.s>=old,'recovery is forward only')
	r.s=1160.
	expect(is_equal_approx(r.wetness(),1.),'storm')
	r.s=1950.
	expect(is_equal_approx(r.wetness(),0.),'clears')
	for i in range(2):
		for speed in [9.,50./3.6,24.]:
			var q:=Run.new(road,0,1,true)
			var seg:Array=q.forks[i]
			q.s=float(seg[0])+float(seg[4])-.06
			q.fork_id=i
			q.alternate=true
			q.v=speed
			q.jumps=[];q.gates=[];q.obstacles=[];q.splits=[]
			for k in range(144):q.step(STEP,0,0,0,false,false)
			expect(q.falls==(1 if speed<12 else 0),'gap %d, %.2f m/s' % [i,speed])

func drive(bike: int, climate: int, assist: int, shortcut: bool) -> Run:
	var r:=Run.new(road,bike,climate,assist==1)
	var steer:=0.
	var brake:=0.
	var last_s:=0.
	var coast:=false
	var valid:=true
	var max_jump:=0.
	for tick in range(34000):
		if tick%5==0:
			var target:=0.
			if r.upcoming_gate<r.gates.size():
				var gate:Array=r.gates[r.upcoming_gate]
				if gate[0]-r.s < 23.: target=gate[1]
			if r.passed_obstacle<r.obstacles.size():
				var rock:Array=r.obstacles[r.passed_obstacle]
				if rock[0]-r.s<22.:target=-signf(rock[1])*.52
			coast=false
			if not r.alternate:
				for seg in r.forks:
					# Ease off before the jump instead of trying to switch lanes at 120 in midair.
					if r.s>seg[0]-112. and r.s<seg[0]+4.:coast=true
					if r.s>seg[0]-39. and r.s<seg[0]+4.:target=seg[2]*(1.34 if shortcut else -1.13)
			var f:=road.bend(r.s+1.5,r.alternate)*r.v*r.v*r.assist_factor
			steer=clampf((target-r.x)*.78-r.lateral*.216+f/(24.*r.spec.turn*(1.-r.wet*.37)*r.spec.grip),-1.,1.)
			brake=.45 if absf(road.bend(r.s+13.,r.alternate))>.028 and r.v>22. else 0.
			if coast:brake=clampf((r.v-18.7)*.37,0.,.84)
		var pump:=r.airtime>.4 and r.vz< -3.4
		r.step(STEP,steer,1.,brake,pump,r.flow>=50. and not coast)
		valid=valid and r.s>=last_s and is_finite(r.v) and r.position().is_finite() and r.v<=35.81
		last_s=r.s
		max_jump=maxf(max_jump,r.lift)
		r.effects.clear()
		if r.done:break
	var tag := '%02d %s %s / weather %d / assist %d' % [road.route+1,road.info.name,r.spec.name,climate,assist]
	expect(valid and r.done and r.s==2400.,tag+' monotonic finish')
	expect(r.split_times.size()==5 and r.split_times.back()==r.clock,tag+' splits')
	expect(r.trail_log.size()%Run.GHOST_FIELDS==0 and r.trail_log.size()>6000,tag+' ghost length')
	expect(0.<=r.flow and r.flow<=100. and r.marks<=31 and r.points>0,tag+' scoring')
	expect(max_jump>1.7 and r.top>18.,tag+' lift and pace')
	expect(r.hazards.milestones==7 and r.hazards.warnings==2 and r.hazards.roost==3,tag+' all event triggers')
	expect(r.cuts==(2 if shortcut else 0),tag+' branch choice')
	var frozen:=r.s
	r.step(STEP,1.,1.,0.,true,true)
	expect(r.clock==r.split_times.back() and r.s==frozen,tag+' final time locked')
	print('%s  %.2fs / %.1f km/h / %d gates / %d cuts / %d recoveries' % [tag,r.clock,r.top*3.6,r.marks,r.cuts,r.falls])
	laps+=int(r.done)
	return r

func validate_ghost(r: Run) -> void:
	var root:=ProjectSettings.globalize_path('user://qa-%d-%d/' % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(root)
	var v1:=ConfigFile.new()
	v1.set_value('controls','bike',3)
	v1.set_value('controls','race',0)
	v1.save(root+'rider.ini')
	var keep:=FileAccess.get_sha256(root+'rider.ini')
	var store:=FileBook.new(root)
	expect(store.prefs.bike==3 and store.current_key.begins_with('ridge-v2-'),'import v1 options, isolate old PB')
	store.prefs.bike=4
	store.commit(r,'S')
	store.save_settings()
	var fresh:=FileBook.new(root)
	expect(fresh.prefs.bike==4 and FileAccess.get_sha256(root+'rider.ini')==keep,'old settings stay intact')
	expect(fresh.disk_ok and absf(fresh.best-r.clock)<.001 and fresh.ghost.size()==r.trail_log.size(),'offline save')
	expect(fresh.time_at(2222.)>fresh.time_at(1240.),'PB timing order')
	fresh.prefs.race=2
	fresh.refresh()
	expect(fresh.best==0. and fresh.ghost.size()==0,'group racing never overwrites a solo ghost')
	fresh.prefs.race=0
	fresh.prefs.route=31
	fresh.refresh()
	expect(fresh.best==0. and fresh.ghost.size()==0,'course records isolated')
	fresh.save_settings()
	var branch:=FileBook.new(root)
	expect(branch.prefs.route==31 and branch.best<=0.,'store route selection')
	fresh.prefs.route=0
	fresh.prefs.climate=2
	fresh.refresh()
	expect(fresh.best<=0. and fresh.ghost.size()==0,'independent weather records')
	fresh.prefs.climate=0
	fresh.refresh()
	expect(fresh.best>0.,'record reload')
	for filename in ['rider.ini',FileBook.SETTINGS,fresh.current_key]:DirAccess.remove_absolute(root+filename)
	DirAccess.remove_absolute(root)

func probe(bike:int,weather:int,station:float,speed:float) -> Run:
	# Local segment (no queued ramp or activity from the skipped approach).
	var r:=Run.new(road,bike,weather,true)
	r.s=station
	r.v=speed
	r.frame.wheel_front=speed
	r.frame.wheel_rear=speed
	r.margin=road.width(station)
	r.gates=[];r.jumps=[];r.obstacles=[];r.splits=[];r.forks=[]
	return r

func mechanical_tests() -> void:
	var heavy:=probe(5,1,130.,20.)
	var light:=probe(3,1,130.,20.)
	for trial in [heavy,light]:
		trial.vz=-8.2;trial.airtime=.83;trial.attitude=0.;trial.jump_kind=1
		trial._land()
	expect(light.v<heavy.v-2. and light.streak==0 and heavy.streak>0,'hardtail versus long travel, same heavy landing')
	var front_first:=probe(0,1,8.,20.)
	front_first.frame.strike(5.,-.083)
	expect(front_first.frame.speed_f<0. and front_first.frame.speed_r==0.,'nose down lands front first')
	var rear_first:=probe(0,1,8.,20.)
	rear_first.frame.strike(5.,.083)
	expect(rear_first.frame.speed_r<0. and rear_first.frame.speed_f==0.,'nose up lands rear first')
	var roll:=[]
	var forks:=[]
	var jump:=[]
	var wet_grip:=[]
	var start:=[]
	for j in range(6):
		var r:=probe(j,1,531.,22.5)
		var low:=probe(j,1,531.,22.5)
		var w:=probe(j,2,531.,22.5)
		var sprint:=probe(j,1,.0,0.)
		for i in range(84):
			r.step(STEP,0.,0.,0.,false,false)
			low.step(STEP,0.,0.,0.,false,false,0.,true)
			w.step(STEP,0.,0.,0.,false,false)
			sprint.step(STEP,0.,1.,0.,false,false)
		roll.append(r.v);wet_grip.append(w.grip);start.append(sprint.v)
		expect(r.frame.cadence==0. and r.frame.delivery==0. and r.frame.wheel_rear>18.,'freehub %d'%j)
		expect(low.v>r.v+.23 and low.lift==.0,'aero tuck, no hop %d'%j)
		expect(w.grip<r.grip,'wet timber traction %d'%j)
		expect(absf(low.frame.wind_force)<absf(r.frame.wind_force)*.55,'gust crouch %d'%j)
		expect(sprint.v>3. and sprint.frame.cadence>16.,'driven cadence %d'%j)
		var stop:=probe(j,1,531.,24.)
		var skid:=probe(j,1,531.,24.)
		for k in range(54):
			stop.step(STEP,.0,.0,1.,false,false)
			skid.step(STEP,.76,.0,.0,false,false,1.,false)
		var c:=stop.frame
		forks.append(c.fork_delta)
		expect(c.front_load>.65 and c.pitch<-.022 and c.fork_delta>.027 and c.rear_delta<.0,'brake transfer %d'%j)
		expect(stop.v<skid.v-1.2 and skid.frame.slip>.35 and skid.frame.wheel_rear<skid.frame.wheel_front*.75,'separate rear brake %d'%j)
		expect(absf(skid.frame.tail)>.034,'breakaway %d'%j)
		for k in range(65):skid.step(STEP,.0,.0,.0,false,false)
		expect(skid.frame.slip<.068,'grip restoration %d'%j)
		var hop:=probe(j,1,42.,20.)
		var height:=0.
		var peak:=0.
		var settle:=0.
		for k in range(237):
			hop.step(STEP,.0,.0,.0,k<72,false)
			height=maxf(height,hop.lift)
			if k>100 and hop.airtime==0.:
				peak=maxf(hop.frame.fork_delta,peak)
				if k>=225:settle=maxf(settle,hop.frame.fork_delta)
		jump.append(height)
		expect(peak>settle+.022 and peak<hop.frame.fork and hop.total_air>.5,'land, compress & rebound %d'%j)
		print('MECHANICAL ',r.spec.code,' / freewheel ',snappedf(r.v*3.6,.01),' / tuck ',snappedf(low.v*3.6,.01),' km/h / dive ',roundi(c.fork_delta*1000.),' mm / wet grip ',snappedf(w.grip,.001),' / launch ',snappedf(sprint.v*3.6,.01),' km/h / hop ',snappedf(height,.01),' m')
	expect(roll.max()==roll[2],'Cinder retains speed')
	expect(wet_grip.max()==wet_grip[1],'Frost wet grip')
	expect(start.max()==start[4],'Volt assist launch')
	expect(forks.max()==forks[5],'Basalt travel')
	expect(jump.max()==jump[3],'Lark hop')
	var c:=probe(0,1,200.,.0)
	for j in range(95):c.step(STEP,0.,0.,0.,false,false)
	expect(c.v>.6,'roll downhill by gravity without pedalling')
	var moving:=probe(1,1,23.,14.5)
	var samples:=0
	for j in range(97):
		moving.step(STEP,0.,0.,0.,false,false)
		if absf(moving.frame.ground_f-moving.frame.ground_r)>.006:samples+=1
	expect(samples>40,'two different sequential tyre patches')
	var air:=probe(0,1,600.,20.)
	air._launch(4.73,0)
	for k in range(45):air.step(STEP,0.,0.,1.,false,false)
	expect(air.airtime>.31 and air.v>19. and air.frame.wheel_front<16. and air.frame.fork_delta<-.02,'in-air brake spins down the wheel but not the bike')
	var skid:=probe(0,1,50.,20.)
	for k in range(62):skid.step(STEP,-.74,0.,0.,false,false,float(k<47),false)
	expect(skid.flow>0. and skid.frame.drift_cool>0.,'skid rewards only on release')
	var no_power:=probe(0,1,598.,21.)
	no_power.flow=63.
	for k in range(20):no_power.step(STEP,0.,0.,0.,false,false,1.,false)
	no_power.step(STEP,0.,0.,0.,false,true,1.,false)
	expect(no_power.surge==0. and no_power.flow==63.,'braking blocks boost')

func event_tests() -> void:
	for at in Run.Terrain.SLIDES:
		for sign_side in [1.,-1.]:
			var r:=probe(0,1,at.x-53.,22.)
			var saw:=false
			for j in range(283):
				var prev:=r.s
				r.s+=.21;r.x=at.y*sign_side*1.24
				r.hazards.advance(STEP,r,prev)
				if r.s<at.x-22. and r.hazards.rock_time>0.:saw=true
			expect(saw and r.hazards.warnings==1 and r.hazards.milestones==1,'rock warning and single contact')
			expect(r.impacts==int(sign_side>0.) and r.hazards.diverted==int(sign_side<0.),'rock side and hit')
	for q in Run.Terrain.POOLS:
		for path in [0,1,2]:
			var r:=probe(0,2,q.x-9.,26.)
			for j in range(131):
				var prev:=r.s
				r.s+=.153;r.x=q.y if path!=1 else -signf(q.y)*1.94
				r.lift=1.2 if path==2 else 0.
				r.hazards.advance(STEP,r,prev)
			expect(r.hazards.soaked==int(path==0) and r.hazards.cleared==int(path>0) and r.hazards.milestones==1,'water choices %d'%path)
			expect((r.hazards.spray>0.)==(path==0) and (r.hazards.jumped)==(path==2),'spray and jump')
	for span in Run.Terrain.WINDS:
		for path in [0.,2.1]:
			var r:=probe(0,1,span.x-11.,20.)
			var peak:=0.
			for k in range(315):
				var prev:=r.s
				r.s+=.17;r.x=path
				r.hazards.advance(STEP,r,prev)
				peak=maxf(peak,r.hazards.wind*signf(span.z))
			expect(peak>5. and r.hazards.wind==.0 and r.hazards.crossed==int(path==0.),'crosswind span, direction and control')
	var water:=probe(0,1,352.,24.)
	var dry:=probe(0,1,352.,24.)
	dry.x=-1.96
	for k in range(20):
		water.step(STEP,0.,0.,0.,false,false)
		dry.step(STEP,0.,0.,0.,false,false)
	expect(dry.v>water.v+1. and dry.grip>water.grip+.15,'ford drag and grip')
	var a:=probe(4,1,302.,24.)
	var b:=probe(4,1,302.,24.)
	for k in range(1290):
		for r in [a,b]:
			r.step(STEP,sin(k*.07),1.,0.,k>612 and k<702,k==50,float(k<42),k>823)
			r.effects.clear()
	expect(a.trail_log==b.trail_log and a.hazards.soaked==b.hazards.soaked and a.frame.tail==b.frame.tail,'deterministic trace')
