## Station triggers and simulation-time animations. No wall clock or random lane changes:
## the same inputs always encounter the same hazards, even during a ghost run.
extends RefCounted
# station and side of hillside; the other side is always safe
const SLIDES := [Vector2(244.,-1.),Vector2(1925.,1.)]
# (station, centre offset, transverse and longitudinal radii). Shared with the water shader.
const POOLS := [Vector4(354.,.85,2.07,5.35),Vector4(966.,-.93,2.21,5.87),Vector4(1378.,.79,1.92,4.83)]
# exposed decks: start, end, push in trail right axis
const WINDS := [Vector3(533.,571.,5.77),Vector3(2019.,2056.,-6.37)]
const ROOSTS := [91.,884.,1782.,2169.]
var slide := -1
var rock_time := -1.
var slide_contact := false
var roost := -1
var wing_time := -1.
var pond := -1
var splash_lock := false
var jumped := false
var depth := 0.
var mud := 0.
var residue := 0.
var spray := 0.
var spray_age := 0.
var spray_side := 0.
var gust := -1
var wind := 0.
var drift_limit := 0.
var milestones := 0
var warnings := 0
var diverted := 0
var soaked := 0
var crossed := 0
var cleared := 0

static func water(q: Vector4, s: float, x: float) -> float:
	var u:=(s-q.x)/q.w
	var w:=(x-q.y)/q.z
	return 1.-smoothstep(.56,1.,u*u+w*w)

static func rock(t: float,sg: float,k: int) -> Vector3:
	# (track offset, height of bottom of stone, longitudinal displacement)
	var a:=maxf(0.,t-.117*k)
	var x:=lerpf(4.39+.32*k,.71+.839*k,1.-pow(1.-clampf(a/(1.85-.126*k),0.,1.),1.77))
	var z:=lerpf(-1.32+k*.61,.47*k,smoothstep(.04,1.55,a))
	var y:=maxf(0.,4.5-6.88*a*a)
	if a>.809:
		y=maxf(0.,sin((a-.809)*5.85))*.74*(1.-smoothstep(1.28,1.46,a))
		if a>1.345:y=maxf(0.,sin((a-1.345)*9.)) * .164*(1.-smoothstep(1.56,1.70,a))
	return Vector3(x*sg,y,z)

func _fall(dt: float,r,s: float,prev: float) -> void:
	for i in range(SLIDES.size()):
		var at:Vector2=SLIDES[i]
		var dist:=at.x-s
		if dist>64. or dist< -18.:continue
		if slide!=i and dist<=clampf(r.v*1.69,32.,55.) and dist>0.:
			slide=i
			rock_time=0.
			slide_contact=false
			warnings+=1
			r._event('tumble','',at.y)
		if slide!=i:continue
		var old:=rock_time
		rock_time+=dt
		if old<.809 and rock_time>=.809:r._event('stone','',at.y)
		if slide_contact or prev>=at.x-.33 or s<at.x-.33:continue
		slide_contact=true
		milestones+=1
		var m:=rock(rock_time,at.y,0)
		var lane:float=r.x*at.y
		if lane>absf(m.x)-1.1 and lane<3.23 and r.lift<1.12+m.y and r.recovery<=0.:
			r._bump('剐蹭落石',.87)
			r.lateral=-at.y*2.84
		elif r.v>9. and r.recovery<=0.:
			var jump:bool=lane>absf(m.x)-1.1 and r.lift>1.12
			r.award('腾跃落石' if jump else '避开落石',23. if jump else 13.,310 if jump else 160)
			diverted+=1

func _fords(dt: float,r,s: float,prev: float) -> void:
	depth=.0
	residue=move_toward(residue,.0,dt*.38)
	mud=move_toward(mud,.0,dt*(.018+.12*r.wet))
	spray_age+=dt
	spray=move_toward(spray,.0,dt*.65)
	for i in range(POOLS.size()):
		var q:Vector4=POOLS[i]
		if absf(s-q.x)>q.w+2.:continue
		if pond!=i:
			pond=i
			jumped=false
			splash_lock=false
		var fraction:=water(q,s,r.x)
		if r.lift<.075:
			depth=fraction
			if depth>.105:
				residue=maxf(depth,residue)
				if not splash_lock:
					splash_lock=true
					soaked+=1
					mud=minf(1.,mud+minf(1.,r.v/18.)*(.39 if r.bike_id==1 else .82))
					spray=clampf(r.v/21.,.19,1.)*(.76 if r.bike_id==1 else 1.)
					spray_side=clampf((q.y-r.x)*.45,-.72,.72)
					spray_age=0.
					r._event('splash','',spray)
		elif fraction>.53:jumped=true
		if prev<q.x+q.w and s>=q.x+q.w:
			milestones+=1
			if not splash_lock and r.recovery<=0. and r.v>8.:
				cleared+=1
				r.award((('飞越薄冰' if jumped else '避开薄冰') if r.road.snow else ('飞越积水' if jumped else '干线通过')),20. if jumped else 9.,232 if jumped else 95)

func _draft(r,s: float,prev: float) -> void:
	wind=0.
	for i in range(WINDS.size()):
		var span:Vector3=WINDS[i]
		if s<span.x-12. or s>span.y+1.:continue
		if gust!=i:
			gust=i
			drift_limit=0.
			r._event('gust','',signf(span.z))
		if s<span.x:continue
		var blend:=smoothstep(span.x,span.x+5.,s)*(1.-smoothstep(span.y-7.,span.y,s))
		wind=span.z*blend*(1.-sin(s*.406)*.19)
		drift_limit=maxf(drift_limit,absf(r.x))
		if prev<span.y and s>=span.y:
			milestones+=1
			if drift_limit<1.76 and r.recovery<=0. and r.v>10.:
				crossed+=1
				r.award('稳过横风',18.,214)

func advance(dt: float,r,prev: float) -> void:
	var s:float=r.s
	_fall(dt,r,s,prev)
	_fords(dt,r,s,prev)
	_draft(r,s,prev)
	if roost>=0:wing_time+=dt
	for i in range(ROOSTS.size()):
		var at:float=ROOSTS[i]
		if roost!=i and s>=at-clampf(r.v*1.01,14.,32.) and s<at:
			roost=i
			wing_time=0.
			r._event('wings')
