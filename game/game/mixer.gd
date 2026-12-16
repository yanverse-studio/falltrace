## Two sample-aligned music stems, independent surfaces, braking, freewheel and foley.
extends Node
var loops:={}
var sounds:={}
var gain:={}
var active:=true
var music:=.68
var sfx:=.86
var mix_sprint:=0.
var main_bus:=0

func build() -> void:
	# No listener, no mixer threads or Vorbis voices during non-visual headless checks.
	if DisplayServer.get_name()=='headless':return
	# Keep transient peaks in check when a landing and gate happen together.
	var limiter:=AudioEffectLimiter.new()
	limiter.ceiling_db=-2.6
	limiter.threshold_db=-2.6
	AudioServer.add_bus_effect(main_bus,limiter)
	for id in ['wind','hub','chain','gravel','planks','rain','pines','brake','skid','assist','overture','timberline','overdrive']:
		var p:=AudioStreamPlayer.new()
		p.stream=load('res://audio/lp_'+id+'.ogg')
		p.name=id
		p.volume_db=-72.
		add_child(p)
		loops[id]=p
		gain[id]=.0
		p.play()
	for id in ['packwheel','draft']:
		var p:=AudioStreamPlayer.new()
		p.stream=loops.hub.stream if id=='packwheel' else loops.wind.stream
		p.name=id;p.volume_db=-72.;add_child(p)
		loops[id]=p;gain[id]=0.;p.play(.38)
	for id in ['tick','green','line','finish','shift','land','wipe','hit','rush','flow','fall_l','fall_r','impact_l','impact_r','gust_l','gust_r','wings','spring','splash']:
		var p:=AudioStreamPlayer.new()
		p.stream=load('res://audio/'+id+'.ogg')
		p.max_polyphony=4
		p.name=id
		add_child(p)
		sounds[id]=p

func cue(id: String, amount:=.46, rate:=1.) -> void:
	if sounds.is_empty() or not active or sfx<=0.:return
	var p: AudioStreamPlayer=sounds[id]
	p.volume_db=linear_to_db(maxf(.0001,amount*sfx))
	p.pitch_scale=rate
	p.play()

func transitions(paused: bool, reset: bool) -> void:
	for tag in sounds:
		if tag in ['tick','green','shift','finish']:continue
		var player: AudioStreamPlayer=sounds[tag]
		if reset:player.stop()
		player.stream_paused=paused

func go() -> void:
	if loops.is_empty():return
	loops.timberline.play(0.)
	loops.overdrive.play(0.)

func _fade(id: String, level: float, dt: float, pitch:=1., music_stem:=false) -> void:
	var p: AudioStreamPlayer=loops[id]
	var target:=level*(music if music_stem else sfx) if active else 0.
	gain[id]=lerpf(gain[id],target,1.-exp(-dt*(3.44 if music_stem else 12.)))
	p.volume_db=linear_to_db(maxf(.0001,gain[id]))
	p.pitch_scale=pitch

func mix_all(dt: float, r: RefCounted, ride: bool, menu: bool, wet: float, pack=null) -> void:
	if loops.is_empty():return
	var speed:=clampf(r.v/26.,0.,1.2) if ride else 0.
	var contact:=float(r.airtime==0. and ride)
	var ch=r.frame
	var con:float=float(ride and r.crash_timer<=0.)
	var hub:float=con*(1.-ch.delivery*.88)*ch.ring_rate
	var tyre:float=ch.stroke_energy
	var skin:float=1.-r.stance*.39
	var push:=float(ride and r.surge>0.)
	var slow: float=r.brake if ride else 0.
	var focus:=.67 if menu else .28
	var fade:=1.0 if ride else .0
	if r.crash_timer>0.:fade*=.42
	mix_sprint=lerpf(mix_sprint,clampf((speed-.31)*1.44+push*.38,.12,1.22),1.-exp(-dt*2.2))
	var nearby:float=(1.-smoothstep(1.2,11.,pack.nearest)) if pack!=null and ride else 0.
	_fade('packwheel',nearby*.41,dt,.73+(.031*pack.near_speed if pack!=null else .0))
	_fade('draft',r.draft*.38 if ride else 0.,dt,1.3+speed*.27)
	_fade('wind',pow(speed,1.56)*.53*skin+.073*push,dt,.68+.46*speed*skin)
	var alpine:bool=r.road.snow
	_fade('pines',(.28*focus+.089)*(.32 if r.road.zone==3 else 1.),dt,.8 if alpine else 1.)
	_fade('rain',wet*(.43 if ride else .21)*(.39 if alpine else 1.),dt,.55 if alpine else 1.)
	_fade('brake',maxf(slow,r.rear_brake*.44)*speed*contact*.66,dt,.72+speed*.52)
	_fade('skid',ch.slip*speed*contact*(.91-.33*wet),dt,.64+speed*.58)
	_fade('assist',ch.delivery*contact*maxf(0.,1.-speed)*.116 if r.bike_id==4 else 0.,dt,.58+speed*1.59)
	_fade('hub',hub*.56,dt,clampf((.39+ch.ring_rate*.84)*r.spec.hub,.39,2.14))
	_fade('chain',contact*(.052+ch.delivery*.41+tyre*.29)*speed,dt,.58+.48*ch.cadence/116.)
	_fade('gravel',(.034 if r.deck else .44+tyre*.38)*contact*speed,dt,(.53+.63*speed)*(.67 if alpine else 1.))
	_fade('planks',(.61 if r.deck else 0.)*contact*speed,dt,.55+.72*speed)
	_fade('overture',.36 if menu else .0,dt,1.,true)
	_fade('timberline',.413*fade,dt,1.,true)
	_fade('overdrive',.61*fade*mix_sprint,dt,1.,true)

func shutdown() -> void:
	for player in get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	loops.clear()
	sounds.clear()
