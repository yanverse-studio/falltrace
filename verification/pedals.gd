## Verify the actual exported mesh pivots as well as the signs in the physics.
## No input or player save is needed.
extends SceneTree
const Heat=preload('res://game/run.gd')
const Bike=preload('res://game/bicycle.gd')
const Racers=preload('res://game/competition.gd')
const Chassis=preload('res://game/chassis.gd')
const Forest=preload('res://game/forest.gd')
const STEP:=1./120.
const EPS:=.0001
var failed:=0
var checked:=0

func expect(ok:bool,reason:String)->void:
	checked+=1
	if not ok:
		failed+=1
		if failed<=10:printerr('FAILED: ',reason)

func pose_checks(bike:Bike,field:Racers,r:Heat)->void:
	var id:=r.bike_id
	var rig:Dictionary=field.racers[id]
	bike.select(id)
	expect(bike.showroom.has_node('crank'),'showroom crank')
	var previous:=Vector3.ZERO
	for k in range(33):
		r.frame.crank=fmod(k*TAU/32.,TAU)
		r.frame.cadence=112.
		r.spin=.83*k
		r.rear_spin=.59*k
		field.pose(r,2.,2)
		bike.silhouette.ride(r)
		var right:Vector3=rig.legs[1].pedal.position-rig.bracket
		var left:Vector3=rig.legs[0].pedal.position-rig.bracket
		expect((right+left).length()<EPS,'opposed spindles')
		var radial:=right-Vector3.RIGHT*.162
		expect(absf(radial.length()-.17)<EPS,'170 mm crank')
		if k>0:expect(previous.cross(radial).x<0.,'backwards pedal stroke')
		if k%8==0:
			expect(radial.distance_to([Vector3.UP,Vector3.FORWARD,Vector3.DOWN,Vector3.BACK,Vector3.UP][k/8]*.17)<EPS,'top, forward, down, back')
		previous=radial
		for i in range(2):
			var leg:Dictionary=rig.legs[i]
			var pin:Vector3=rig.crank.transform*(Chassis.SPINDLE*leg.side)
			expect(pin.distance_to(leg.pedal.position)<EPS,'crank and platform separated')
			var ankle:Vector3=leg.pedal.transform*Chassis.ANKLE
			expect(ankle.distance_to(leg.near[2].transform*leg.ankle)<EPS,'shoe slipped')
			expect(ankle.distance_to(leg.near[1].transform*leg.ankle)<EPS,'shin slipped')
			expect(leg.pedal.basis.y.y>.99,'platform flipped')
			var shadow:Vector3=bike.silhouette.limbs[13+5*i].position
			expect(shadow.distance_to(leg.pedal.transform*Vector3(0.,.042,0.))<EPS,'shadow out of phase')
		for i in range(2):
			var wheel:MeshInstance3D=rig.wheels[i]
			var phase:=-(r.spin if i==0 else r.rear_spin)/wheel.position.y
			expect(wheel.basis.y.normalized().distance_to(Basis(Vector3.RIGHT,phase).y)<EPS,'wheel spin mismatch')
		field.pose(r,34.,2)
		expect(rig.low.visible and not rig.high.visible,'distance rig')
		for leg in rig.legs:
			var ankle:Vector3=leg.near[2].transform*leg.ankle
			expect(ankle.distance_to(leg.far[2].transform*leg.ankle)<EPS,'frozen or jumping feet across LOD')

func drive_checks(r:Heat)->void:
	var c:=r.frame
	var forward:=true
	for k in range(200):
		var before:=c.crank
		r.step(STEP,0.,1.,0.,false,false)
		var delta:=angle_difference(before,c.crank)
		forward=forward and delta>=0. and absf(delta-STEP*c.cadence*TAU/60.)<EPS
	expect(forward,'crank must advance by measured rpm including wrap')
	expect(c.watts>0. and c.cadence>0. and c.cadence<=133.,'live power and cadence')
	expect(c.gear==0 if r.bike_id==3 else c.gear>0,'gear selection')
	for k in range(70):r.step(STEP,0.,0.,0.,false,false)
	var stopped:=c.crank
	var rear:=r.rear_spin
	for k in range(20):r.step(STEP,0.,0.,0.,false,false)
	expect(c.watts==0. and c.cadence==0. and c.crank==stopped and r.rear_spin>rear,'freewheel')
	for k in range(45):r.step(STEP,0.,1.,0.,false,false,1.)
	expect(c.watts==0. and c.wheel_front>c.wheel_rear,'rear braking')
	for k in range(75):r.step(STEP,0.,1.,0.,false,false)
	r._launch(4.,1)
	expect(c.watts==0. and c.delivery==0.,'take-off')
	for k in range(50):r.step(STEP,0.,1.,0.,false,false)
	expect(r.airtime>0. and c.watts==0. and c.cadence==0.,'airborne clutch')
	r.to_center()
	expect(r.frame.watts==0. and r.frame.cadence==0.,'stopped after crash')
	for k in range(151):r.step(STEP,0.,0.,0.,false,false)
	expect(r.crash_timer==0. and r.frame.watts==0. and r.frame.cadence==0.,'no stale power on reset')

func _init()->void:
	call_deferred('check')

func check()->void:
	var forest:=Forest.new()
	var bike:=Bike.new()
	var camera:=Camera3D.new()
	var field:=Racers.new()
	for child in [forest,bike,camera,field]:root.add_child(child)
	forest.build(0)
	bike.build(camera)
	field.build(bike)
	for i in range(6):
		pose_checks(bike,field,Heat.new(forest.course,i,1,true))
		drive_checks(Heat.new(forest.course,i,1,true))
	print('PEDAL TEST: 6 rigs | ',checked,' assertions | ',failed,' failures')
	quit(1 if failed>0 else 0)
