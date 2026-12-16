## A personal best and its ghost are committed together. Records are per route, weather and steering assist.
extends RefCounted
const Heat=preload('res://game/run.gd')
const FIELDS=Heat.GHOST_FIELDS
const SETTINGS='rider-v3.ini'
var folder := 'user://'
var results := {}
var ghost := PackedFloat32Array()
var best := 0.0
var name := ''
var current_key := ''
var best_score := 0
var session_best := false
var disk_ok := true
var prefs:={"race":2,"route":0,"bike":0,"climate":0,"steering":1,"graphics":1,"steady":0,"music":6,"fx":8,"ghost":1,"full":0,"hud":1,"hint":1}

func _init(test_location:='') -> void:
	if test_location!='':
		folder=test_location
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var settings:=ConfigFile.new()
	# Import prior controls only on first launch; never write back to the old game.
	var keyfile:=SETTINGS if FileAccess.file_exists(folder+SETTINGS) else ('rider-v2.ini' if FileAccess.file_exists(folder+'rider-v2.ini') else 'rider.ini')
	if settings.load(folder+keyfile)==OK:
		for key in prefs:
			var val: Variant=settings.get_value('controls',key,prefs[key])
			if val is int:prefs[key]=clampi(val,0,{"race":3,"route":31,"bike":5,"climate":2,"graphics":2,"music":10,"fx":10}.get(key,1))
	refresh()

func save_settings() -> void:
	var settings:=ConfigFile.new()
	for key in prefs:settings.set_value('controls',key,prefs[key])
	disk_ok=settings.save(folder+SETTINGS)==OK

func refresh() -> void:
	var new_key:='ridge-v2-%d-%d.pbr' % [prefs.climate,prefs.steering]
	if prefs.route>0:new_key='tour-%02d-%d-%d.pbr'%[prefs.route+1,prefs.climate,prefs.steering]
	if prefs.race>0:new_key='pack-%d-%02d-%d-%d.pbr'%[prefs.race,prefs.route+1,prefs.climate,prefs.steering]
	if current_key==new_key:return
	current_key=new_key
	results={}
	ghost=PackedFloat32Array()
	best=0.
	best_score=0
	name=''
	if not FileAccess.file_exists(folder+new_key):return
	var file:=FileAccess.open(folder+new_key,FileAccess.READ)
	if file==null or file.get_length()<100 or file.get_length()>8388608:return
	if file.get_line()!='FALLTRACE 1':return
	var text:=file.get_line()
	var meta: Variant=JSON.parse_string(text)
	if not meta is Dictionary or not meta.has_all(['time','bike','splits','rank','points']):return
	if not meta.time is float or meta.time<=0. or not meta.bike is String or not meta.splits is Array or meta.splits.size()!=5:return
	var bytes:=file.get_buffer(file.get_length()-file.get_position())
	if bytes.size()%(4*FIELDS)!=0 or bytes.size()<8*FIELDS:return
	var samples:=bytes.to_float32_array()
	var prior:=-1.
	for i in range(0,samples.size(),FIELDS):
		if not is_finite(samples[i]) or samples[i]<prior:return
		prior=samples[i]
	if absf(prior-meta.time)>.1:return
	results=meta
	best=float(meta.time)
	name=meta.bike
	best_score=int(meta.points)
	ghost=samples

func commit(heat: Heat, medal: String) -> void:
	session_best=best<=0. or heat.clock<best
	var new_score:=maxi(heat.points,best_score)
	if not session_best and new_score==best_score:return
	if session_best:
		best=heat.clock
		name=heat.spec.name
		results={"time":heat.clock,"bike":name,"splits":heat.split_times,"rank":medal}
		ghost=heat.trail_log.duplicate()
	best_score=new_score
	results.points=best_score
	var path:=folder+current_key
	var f:=FileAccess.open(path+'.new',FileAccess.WRITE)
	if f==null:
		disk_ok=false
		return
	f.store_line('FALLTRACE 1')
	f.store_line(JSON.stringify(results))
	f.store_buffer(ghost.to_byte_array())
	f.flush()
	disk_ok=f.get_error()==OK
	f.close()
	if disk_ok:disk_ok=DirAccess.rename_absolute(ProjectSettings.globalize_path(path+'.new'),ProjectSettings.globalize_path(path))==OK

func _interval(value: float, column: int) -> int:
	var lo:=0
	var hi: int=ghost.size()/FIELDS-1
	while lo+1<hi:
		var mid: int=(lo+hi)/2
		if ghost[mid*FIELDS+column]<=value:lo=mid
		else:hi=mid
	return lo*FIELDS

func time_at(s: float) -> float:
	if best<=0.:return -1.
	var i:=_interval(s,1)
	var f:=clampf((s-ghost[i+1])/maxf(.00001,ghost[i+1+FIELDS]-ghost[i+1]),0.,1.)
	return lerpf(ghost[i],ghost[i+FIELDS],f)

func replay(t: float, obj: MeshInstance3D, origin: Vector3, heading: float) -> void:
	if best<=0. or t>=best or prefs.ghost==0:
		obj.hide()
		return
	var i:=_interval(t,0)
	var f:=clampf((t-ghost[i])/maxf(.001,ghost[i+FIELDS]-ghost[i]),0.,1.)
	var j:=i+FIELDS
	var a:=Vector3(ghost[i+2],ghost[i+3],ghost[i+4])
	var b:=Vector3(ghost[j+2],ghost[j+3],ghost[j+4])
	var pos:=a.lerp(b,f)
	var dist:=origin.distance_to(pos)
	var fade:=smoothstep(1.54,4.,dist)*(1.-smoothstep(49.,73.,dist))
	var ahead:=(pos-origin).dot(Vector3(sin(heading),0.,-cos(heading)))
	obj.visible=fade>.01 and ahead>.38 and a.distance_to(b)<3.
	if obj.visible:
		obj.position=pos
		obj.rotation=Vector3(-.156,-lerpf(ghost[i+5],ghost[j+5],f),-lerpf(ghost[i+6],ghost[j+6],f)*.256)
		obj.material_override.set_shader_parameter('strength',.81*fade)
