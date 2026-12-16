## Live, local racing. Each opponent uses Run.step at 120 Hz just like the player.
## The controller sends ordinary inputs; it never moves an opponent to match a
## player's time. Only five residents, no recorded racing lines or network.
extends RefCounted
const Heat=preload('res://game/run.gd')
const Trail=preload('res://game/trail.gd')
const NAMES:=['阿岚','林澈','疾风','阿白','星野','野石']
const MODES:=['单人计时','六人入门','六人竞速','六人精英']
const GRID:=[Vector2(5.1,-2.63),Vector2(5.1,0.),Vector2(5.1,2.63),Vector2(2.49,-1.42),Vector2(2.49,1.42)]
class Pilot:
	var rider:Heat
	var lane:=.0
	var effort:=1.
	var steer:=.0
	var pedal:=.0
	var brake:=.0
	var boost:=false
	var low:=false
	var tick:=0
	var moved_ahead:=false
	var rewarded_at:=-100.
	var pass_lock:=.0
	var finish_age:=.0
	var finish_speed:=.0
	var side:=0.
	var slot:=0
	var cut_mask:=0
	var risk:=.0
var player:Heat
var pilots:Array[Pilot]=[]
var field:Array[Heat]=[]
var tier:=2
var rank:=6
var passes:=0
var drafted:=0.
var leader_gap:=.0
var podium: Array=[]
var pack_time:=.0
var overtake_side:=.0
var nearest:=100.
var nearest_x:=.0
var near_speed:=.0
var draft_target:=-1
var finished:=false

func _init(owner:Heat,level:int) -> void:
	player=owner
	tier=clampi(level,1,3)
	field.append(player)
	# Rotate the roster by district; each of the six bikes appears exactly once.
	var ids:=[0,1,2,3,4,5]
	ids.erase(owner.bike_id)
	for j in range(5):
		var id:int=ids[(j*3+owner.road.route)%5]
		var cpu:=Pilot.new()
		cpu.slot=j
		var r:=Heat.new(owner.road,id,owner.weather,true)
		r.recording=false
		r.s=GRID[j].x;r.x=GRID[j].y
		r.margin=r.road.width(r.s)-absf(r.x)
		cpu.lane=GRID[j].y
		cpu.side=-1. if j in [0,3] else 1.
		# 1/2/3 = first, second or both direct lines, 0 = both long bridges.
		cpu.cut_mask=[[0,2,1,0,0],[3,2,1,0,2],[3,3,1,2,3]][tier-1][j]
		cpu.risk=clampf([.51,.41,.61,.24,.30][j]+.19*(tier-2),.07,.89)
		cpu.effort=[.97,.945,1.,.87,.89][j]*[.78,.975,1.09][tier-1]
		cpu.rider=r
		pilots.append(cpu);field.append(r)

func _choose(p:Pilot) -> void:
	var r:=p.rider
	var v:=r.v
	var s:=r.s
	var road:=r.road
	var k:=p.slot
	var home:=p.lane*(1.-smoothstep(6.,43.,s))
	var target:=home+smoothstep(8.,45.,s)*(p.side*(.21+.18*k)+.28*sin(s*.061+k*2.94))
	var steer_in:=clampf(road.bend(s+6.)*36.,-1.,1.)
	var reference:=road.bend(s+clampf(.094*v,.85,2.4),r.alternate)
	var apex:=absf(road.bend(s+v*.63,r.alternate))
	var push:=1.
	var cap:=float(r.spec.speed)*p.effort
	if tier==3:cap+=1.45
	var picking:=false
	if r.upcoming_gate<r.gates.size():
		var gate:Array=r.gates[r.upcoming_gate]
		if gate[0]-s<maxf(13.,v*(.84+.28*p.risk)):
			target=lerpf(target,float(gate[1]),.64+.33*p.risk)
		else:target+=.43*steer_in
	var obstacle:=false
	if r.passed_obstacle<r.obstacles.size():
		var obj:Array=r.obstacles[r.passed_obstacle]
		if obj[0]-s<clampf(v*.91,12.,23.):
			target=-signf(obj[1])*(.23+.17*k)
			obstacle=true
	for slide in r.hazards.SLIDES:
		if s>slide.x-26. and s<slide.x+1.:
			target=-slide.y*(1.02+.1*k);obstacle=true
	for pool in r.hazards.POOLS:
		if s>pool.x-19. and s<pool.x+pool.w:
			target=-signf(pool.y)*(1.37+.06*k) if r.bike_id!=1 else -.58*signf(pool.y)
			obstacle=true
	var hold_fire:=false
	for j in range(2):
		var dist:float=r.forks[j][0]-s
		if dist>0. and dist<93.:
			hold_fire=true
			if dist<64. and not r.alternate:cap=minf(cap,20.7+p.risk*4.)
		if dist> -4.1 and dist<36.4 and not r.alternate:
			picking=true
			var short:bool=(p.cut_mask&(1<<j))!=0 and v>13.35
			target=float(r.forks[j][2])*(1.51 if short else -1.26)
			break
	if r.alternate:target=.0
	var width:=maxf(.88,road.width(s,r.alternate)-.66)
	if s<14.:width=3.57
	var retain:=.0
	# Anticipate a slower rider. Pass on the open side if there is room;
	# don't cut in front of somebody who is already alongside us.
	for other in field:
		if other==r or other.done or other.crash_timer>0. or other.alternate!=r.alternate:continue
		var ds:=other.s-s
		if ds< -1.99 or ds>11.9:continue
		var closing:float=v-other.v
		var side:float=r.x-other.x
		var clearance:=absf(side)
		var overlap:=clampf((7.75+.17*closing-ds)*.23,.0,1.)
		var avoid:=signf(side)
		if clearance<.23:avoid=-signf(other.x) if absf(other.x)>.25 else p.side
		if not r.alternate and ds>2.1 and clearance<.92 and absf(other.x+avoid*1.25)>width:avoid=-avoid
		if ds<=.0 and clearance<1.26:target=lerpf(target,other.x+avoid*1.51,.73)
		if ds>0. and clearance<1.8 and absf(target-other.x)<1.52:
			if not picking and not obstacle:
				target=lerpf(target,other.x+avoid*(1.47 if not r.alternate else 1.12),overlap)
			if clearance<1.08 and ds<4.9+maxf(0.,closing)*.38:
				retain=maxf(retain,clampf((4.-ds)*.45+closing*.121,0.,.93))
		if ds>0. and ds<5.5 and absf(target-other.x)<1.04 and clearance>1.08 and not picking:
			target=lerpf(target,other.x+avoid*1.39,overlap)
	target=clampf(target,-width,width)
	if s<13.:target=home
	if apex>.022:cap=minf(cap,sqrt((15.3+p.risk*6.9)*clampf(r.grip,.63,1.1)/apex))
	var edge_risk:bool=road.exposure(s)*r.x>0. and r.margin<1.13
	if edge_risk:target=0.;cap=minf(cap,19.)
	if r.alternate and r.margin<.71:target=0.
	var drift:=reference*v*v*r.assist_factor*clampf(1.08/r.grip,.8,1.48)
	var force:=24.45*float(r.spec.turn)*clampf(1.27/r.frame.base,.91,1.1)*clampf(r.grip,.74,1.08)
	var feed:float=(drift-r.frame.wind_force)/force
	var steer:=clampf((target-r.x)*.82-r.lateral*.209+feed,-1.,1.)
	p.steer=steer
	p.low=absf(r.hazards.wind)>1. or (v>23. and absf(reference)<.007 and r.road.on_wood(s))
	p.boost=r.flow>=50. and s>(132.+k*21.) and not hold_fire and absf(reference)<.023 and apex<.027 and retain<=0. and not edge_risk
	if r.surge>0.:cap+=5.
	if r.alternate:cap=maxf(19.,cap)
	if v>cap-1.2:push=clampf((cap+.51-v)*.71,0.,1.)
	if v<10.5:retain=0.
	p.brake=clampf(maxf(retain,(v-cap-.78)*.22),0.,.93)
	p.pedal=push*(1.-p.brake)

func _draft(dt:float) -> void:
	draft_target=-1
	var pull:=.0
	var closest:=1e3
	nearest_x=0.;near_speed=0.
	for cpu in pilots:
		var r:Heat=cpu.rider
		if r.done or r.crash_timer>0. or player.crash_timer>0. or player.alternate!=r.alternate:continue
		var ds:=r.s-player.s
		var lateral:=absf(player.x-r.x)
		if absf(ds)<14.:
			var dist:=sqrt(ds*ds+lateral*lateral)
			if dist<closest:
				closest=dist;nearest_x=r.x-player.x;near_speed=r.v
		if ds<2.1 or ds>12.7 or lateral>1.14 or player.v<10. or r.v<10. or player.airtime>.0 or r.airtime>.0:continue
		var gain:float=(1.-smoothstep(6.,12.7,ds))*(1.-smoothstep(.44,1.14,lateral))
		if gain>pull:pull=gain;draft_target=r.bike_id
	nearest=closest
	player.draft=move_toward(player.draft,pull,dt*(3.7 if pull>player.draft else 5.))
	if player.draft>.15 and player.crash_timer==0. and player.surge==0.:
		drafted+=player.draft*dt
		var before:=player.flow
		player.flow=minf(100.,player.flow+player.draft*dt*7.2)
		if before<50. and player.flow>=50.:player._event('ready')

# Body length matters even in the narrow flying lane. Sudden cut-ins are
# resolved with a yielding shoulder and a speed check, never a time warp.
func _space(a:Heat,b:Heat,dt:float) -> void:
	if a.done or b.done or a.crash_timer>0. or b.crash_timer>0.:return
	var gap:=absf(a.s-b.s)
	if gap>3.45 or absf(a.lift-b.lift)>1.61:return
	var dx:=a.x-b.x
	if a.alternate!=b.alternate:
		# Resolve a converging pair in a common frame just before the decks rejoin.
		var branch:=a if a.alternate else b
		if float(branch.forks[branch.fork_id][1])-branch.s>13.:return
		var h:=branch.road.yaw(branch.s,true)
		var delta:=a.position()-b.position()
		dx=delta.dot(Vector3(cos(h),0.,sin(h)))
		gap=absf(delta.dot(Vector3(sin(h),0.,-cos(h))))
		if gap>2.29:return
	var sep:=absf(dx)
	if sep>1.26:return
	var front:=a if a.s>b.s else b
	var rear:=b if front==a else a
	if gap>1.52 and sep<.94:
		if rear.v>front.v and gap<2.49:
			rear.v=minf(rear.v,front.v+maxf(0.,gap-2.06)*3.)
		if gap<2.12 and sep<.76 and rear.v>front.v-.52:
			rear.v=maxf(0.,front.v-.52)
	if gap>2.29 or sep>1.2:return
	var sign_side:=1. if dx>=0. else -1.
	var limit:=1.085 if gap<1.66 else lerpf(1.085,.71,smoothstep(1.66,2.29,gap))
	if sep>=limit:return
	var wa:=a.road.width(a.s,a.alternate)-.26
	var wb:=b.road.width(b.s,b.alternate)-.26
	var dist:=maxf(minf(limit-sep,dt*12.),minf(.84,limit)-sep if gap<1.78 else 0.)
	var share:=.5
	if a==player:share=.10
	if b==player:share=.90
	var da:=clampf(dist*share,0.,maxf(0.,wa-a.x*sign_side))
	var db:=clampf(dist-da,0.,maxf(0.,wb+b.x*sign_side))
	da=clampf(dist-db,0.,maxf(0.,wa-a.x*sign_side))
	a.x+=da*sign_side;b.x-=db*sign_side
	if a.lateral*sign_side<0.:a.lateral*=.44
	if b.lateral*sign_side>0.:b.lateral*=.44

func standings() -> Array:
	var sorted:=field.duplicate()
	sorted.sort_custom(func(a:Heat,b:Heat):
		if a.done and b.done and a.clock!=b.clock:return a.clock<b.clock
		if a.s!=b.s:return a.s>b.s
		return a.bike_id<b.bike_id)
	return sorted

func _rank(dt:float) -> void:
	var lead:=player.s
	rank=1
	for cpu in pilots:
		var r:=cpu.rider
		if r.done and r.clock<player.clock or (not player.done and r.s>player.s):rank+=1
		lead=maxf(lead,r.s)
		cpu.pass_lock=maxf(0.,cpu.pass_lock-dt)
		if r.s>player.s+1.55:cpu.moved_ahead=false
		if r.s<player.s-.76 and not cpu.moved_ahead:
			cpu.moved_ahead=true
			if cpu.pass_lock<=0. and player.s>9. and player.crash_timer==0. and not r.done:
				passes+=1
				cpu.pass_lock=2.15
				overtake_side=signf(r.x-player.x)
				if player.s>cpu.rewarded_at+65. and not player.done:
					cpu.rewarded_at=player.s
					player.award('超越 '+NAMES[r.bike_id],12.,135)
					player._event('pass','',overtake_side)
	leader_gap=lead-player.s
	if player.done:
		finished=true
		podium=standings()
		rank=podium.find(player)+1

func step(dt:float) -> void:
	if finished:return
	pack_time+=dt
	for cpu in pilots:
		var r:=cpu.rider
		if r.done:
			cpu.finish_age+=dt
			continue
		if cpu.tick%5==0:_choose(cpu)
		cpu.tick+=1
		var pump:=r.airtime>.39 and r.vz< -3.36 and r.lift<1.11 and cpu.risk>.24
		r.step(dt,cpu.steer,cpu.pedal,cpu.brake,pump,cpu.boost,.0,cpu.low)
		r.effects.clear()
		if r.done:cpu.finish_speed=r.v
	for i in range(field.size()):
		for j in range(i):_space(field[i],field[j],dt)
	_draft(dt)
	_rank(dt)
