## Integration: six riders share one course; all are advanced with ordinary inputs.
extends SceneTree
const Heat=preload('res://game/run.gd')
const Course=preload('res://game/trail.gd')
const Archive=preload('res://game/archive.gd')
const Peloton=preload('res://game/pack.gd')
var failures:=0
var checks:=0
var total:=0
class Data:
	var data:Dictionary
	var arrays:={}
func expect(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		printerr('FAILED: ',what)
func course(id:int) -> Course:
	var f:=Archive.Reader.new('res://meshes/ridge'+Course.suffix(id)+'.ride')
	var data:=Data.new()
	var magic:=f.get_buffer(4).get_string_from_ascii()
	var header:Dictionary=JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	data.data=header.data
	data.arrays.alignment=f.data.slice(-5089*18*4).to_float32_array()
	return Course.new(data)
func trial(id:int,bike:int,tier:int,sky:int,debug:bool=false)->void:
	var track:=course(id)
	var hero:=Heat.new(track,bike,sky,true)
	var pack:=Peloton.new(hero,tier)
	var tag:='%02d %d %d %d'%[id+1,bike,tier,sky]
	var x:=.0
	var stop:=.0
	var seen:={}
	var changes:=0
	var frames:=0
	var min_sep:=1e3
	var frame_check:=true
	var proximity:=0
	var contested:=0
	var crash_count:=0
	var previous:=6
	for p in pack.field:seen[p.bike_id]=true
	expect(seen.size()==6 and pack.pilots.size()==5,tag+' complete six-rider field')
	for tick in range(26400):
		var v:=hero.v;var s:=hero.s
		if tick%4==0:
			var target:=.0
			if hero.upcoming_gate<hero.gates.size():
				var gate=hero.gates[hero.upcoming_gate]
				if gate[0]-s<26.:target=gate[1]
			if hero.passed_obstacle<hero.obstacles.size():
				var o=hero.obstacles[hero.passed_obstacle]
				if o[0]-s<21.:target=-signf(o[1])*.52
			for seg in hero.forks:
				if s>seg[0]-31 and s<seg[0]+4:target=seg[2]*1.43
			for slide in hero.hazards.SLIDES:
				if slide.x-36.<s and s<slide.x+3.:target=-slide.y*1.29
			var drift:float=track.bend(s+1.9,hero.alternate)*v*v*hero.assist_factor
			var pull:float=24.45*hero.spec.turn*clampf(1.27/hero.frame.base,.91,1.1)*clampf(hero.grip,.74,1.08)
			x=clampf((target-hero.x)*.76-hero.lateral*.207+(drift*clampf(1.08/hero.grip,.8,1.48)-hero.frame.wind_force)/pull,-1,1)
			stop=.38 if absf(track.bend(s+15.,hero.alternate))>.031 and v>23. else 0.
		var pump:=hero.airtime>.42 and hero.vz< -3.53 and hero.lift<.94
		hero.step(1./120.,x,1.,stop,pump,hero.flow>=50. and s>168. and absf(track.bend(s+23.,hero.alternate))<.028 and hero.airtime==0.)
		pack.step(1./120.)
		hero.effects.clear();frames+=1
		if pack.rank!=previous:changes+=1
		previous=pack.rank
		if pack.nearest<15.:proximity+=1
		if tick%12==0:
			var count:=0
			for r in pack.field:
				if r!=hero and absf(r.s-hero.s)<24.:count+=1
				frame_check=frame_check and r.position().is_finite() and is_finite(r.v) and r.v<=35.81 and r.s<=2400.
			if count>=2:contested+=1
			for j in range(6):
				var a:=pack.field[j]
				for k in range(j):
					var b:=pack.field[k]
					if a.alternate!=b.alternate or a.crash_timer>0. or b.crash_timer>0. or a.recovery>0. or b.recovery>0. or a.done or b.done or absf(a.s-b.s)>2.:continue
					min_sep=minf(min_sep,a.position().distance_to(b.position()))
		if debug and (tick%240==0 or tick==90):
			print('%05.1f '%[hero.clock],'hero %.0f m'%s,' pos ',pack.rank,' lead %.1f '%pack.leader_gap,pack.field.map(func(a):return '%d@%.1f|%.1f,%.1f km/h %d/%d'%[a.bike_id,a.s,a.x,a.v*3.6,a.falls,a.cuts]))
		if hero.done:break
	var distances:=[];var times:=[];var all_done:=true;var fastest:=0.
	for p in pack.pilots:
		var r:=p.rider;distances.append(roundi(r.s));crash_count+=r.falls
		frame_check=frame_check and r.trail_log.is_empty()
		if r.done:times.append(r.clock)
	for r in pack.podium:
		if not r.done:continue
		all_done=all_done and r.clock>=fastest;fastest=r.clock
	expect(frame_check and hero.done and pack.finished and pack.rank>=1 and pack.rank<=6,tag+' finite finish')
	expect(pack.podium.size()==6 and pack.podium[pack.rank-1]==hero and all_done and (pack.rank==times.size()+1 or (times.has(hero.clock) and pack.rank<=times.size()+1)),tag+' correct finish order')
	expect(distances.min()>1000.,tag+' every opponent travels the course')
	expect(min_sep>.56,tag+' pack geometry separation')
	var old:=hero.clock
	pack.step(1./120.);expect(old==hero.clock and pack.rank==pack.podium.find(hero)+1,tag+' standings locked')
	total+=1
	print('RACE ',tag,' | %.2fs #%d, %d passes, %.2fs draft, %d position changes, %d%% near, %d%% pack, %.2fm minimum, %d CPU falls '%[hero.clock,pack.rank,pack.passes,pack.drafted,changes,100.*proximity/frames,1200.*contested/frames,min_sep,crash_count],distances)

func formation_tests()->void:
	var trail:=course(8)
	var r:=Heat.new(trail,0,1,true)
	var contest:=Peloton.new(r,2)
	r.s=97.;r.v=18.
	var wheel:Heat=contest.field[1]
	wheel.s=101.;wheel.x=0.;wheel.v=21.
	for j in range(120):contest._draft(1./120.)
	expect(r.flow>4. and r.draft>.91 and contest.draft_target==wheel.bike_id,'draft behind, not next to rider')
	wheel.x=2.5
	for j in range(52):contest._draft(1./120.)
	expect(r.draft==0. and contest.draft_target==-1,'break away from wake')
	wheel.x=0.;wheel.s=97.7
	for j in range(12):contest._space(r,wheel,1./120.)
	expect(abs(r.x-wheel.x)>.99,'overlap resolves laterally')
	var ids:=[]
	for cpu in contest.pilots:ids.append(cpu.cut_mask)
	expect(ids.has(0) and ids.has(1) and ids.has(2) and ids.has(3),'different bridge decisions')
	# Two different decks can occupy the same horizontal station. Never draft across the canyon.
	r.s=746.;r.x=0.;r.alternate=true;wheel.s=749.
	for j in range(120):contest._draft(1./120.)
	expect(r.draft==0. and contest.draft_target==-1,'different branches')
	contest._rank(.01)
	var prize:=r.flow
	wheel.s=741.;contest._rank(.01)
	var rewarded:=r.flow
	wheel.s=754.;contest._rank(2.7)
	wheel.s=741.;contest._rank(.01)
	expect(rewarded>prize and r.flow==rewarded,'one reward per clean pass, not repeated oscillation')

func _init():
	formation_tests()
	var args:=OS.get_cmdline_user_args()
	if args.has('probe'):
		var i:=args.find('probe')
		trial(int(args[i+1]),int(args[i+2]),int(args[i+3]),0,true)
	else:
		for id in range(32):
			if args.has('district') and id/8!=int(args[args.find('district')+1]):continue
			for level in [1,2,3]:trial(id,(id+level*3)%6,level,(id+level)%3)
	expect(total>0,'no runs executed')
	print('GROUP TEST: ',total,' complete races | ',checks,' assertions | ',failures,' failures')
	quit(1 if failures else 0)
