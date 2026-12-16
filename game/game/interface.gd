## In-world broadcast graphics. Layout is authored at 1920x1080 with a protected TV-safe area.
extends Control
const Bike = preload('res://game/bicycle.gd')
const League=preload('res://game/pack.gd')
const Heat = preload('res://game/run.gd')
const LIM := Color('ddfc39')
const WHITE := Color('f7f9f2')
const TEAL := Color('78ebdd')
const MUTE := Color('a8bfbc')
const ORANGE := Color('ff7141')
const GREY := Color('47625f')
const BLACK := Color('0a1719')
const INK := Color('071416')
const PANEL := Color('071416db')
const BOLD = preload('res://ui/BarlowCondensed-Bold.ttf')
const FAST = preload('res://ui/BarlowCondensed-BlackItalic.ttf')
const TITLE = preload('res://ui/title.png')
const WORDMARK = preload('res://ui/title_en.png')
const MARK = preload('res://ui/mark.png')
const PAGE = preload('res://ui/page.png')
const SHADE = preload('res://ui/shade.png')
const EDGE = preload('res://ui/edges.png')
const TOPO = preload('res://ui/topo.png')
const BLOB = preload('res://ui/shadow.png')

const MENU_LABELS := {'choose':'选择这条赛道','start':'开始速降','bikes':'车库','guide':'玩法指南','settings':'设置','exit':'退出游戏','resume':'继续骑行','restart':'重新挑战','home':'返回起点','confirm':'选择这辆车','back':'返回'}
const OPTION_TEXT := {'climate':'赛道天气','steering':'转向辅助','graphics':'画质','steady':'舒适镜头','ghost':'个人最佳幽灵','hint':'骑行提示','music':'音乐','fx':'音效','full':'全屏'}
const OPTION_HELP := {'climate':'动态天气：接近第三段时转阴，第二座悬桥前后转晴。雪岭的降水是雪。','steering':'辅助会轻微回正并减弱弯道侧滑。不同天气与辅助模式分开计时。','graphics':'流畅会降低内部渲染分辨率和远景细节。清晰会加大阴影距离。','steady':'减弱摇晃、视角倾斜、飞溅与视野变化，关闭速度模糊和手柄震动。','ghost':'单人计时模式中，可追逐同条件下的个人最佳轨迹。六人赛用实时对手替代幽灵。','hint':'显示起步、跳跃和走线建议。保留岔路及险情预警。','music':'调整音乐大小，不影响轮胎、风噪和其他环境音。','fx':'调整轮胎、风噪、比赛提示等音效。','full':'也可以随时按 F 切换全屏和窗口。'}

var g
var body: Font
var strong: Font
var heavy: Font
var mouse_id := ''
var boxes: Array=[]
var origin := Vector2.ZERO
var r: Heat
var scheme: Dictionary
var pad:=false

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	body=chinese(470)
	strong=chinese(670)
	heavy=chinese(850)

func chinese(weight: int) -> Font:
	var font:=FontVariation.new()
	font.base_font=preload('res://ui/TrailSC.ttf')
	font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag('wght'):weight}
	return font

func _p(x: float,y: float) -> Vector2: return Vector2(x,y)
func color(c: Color,a: float) -> Color:return Color(c,a)
func block(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)
func line(x: float,y: float,x2: float,y2: float,c: Color,w:=2.) -> void:
	draw_line(Vector2(x,y),Vector2(x2,y2),c,w,true)
func slant(x: float,y: float,w: float,h: float,c: Color,k: float=.16) -> void:
	if w<.08 or h<.08:return
	var v:=h*k
	draw_colored_polygon(PackedVector2Array([Vector2(x+v,y),Vector2(x+w+v,y),Vector2(x+w,y+h),Vector2(x,y+h)]),c)
func img(tex: Texture2D,x: float,y: float,w: float,h: float,c:=Color.WHITE) -> void:
	draw_texture_rect(tex,Rect2(x,y,w,h),false,c)
func shade(x: float,y: float,w: float,h: float,a:=.65) -> void:
	img(BLOB,x-w*.5,y-h*.5,w,h,color(Color.WHITE,a))
func wash(tex: Texture2D) -> void:
	img(tex,-origin.x,-origin.y,size.x,size.y)
func label(text: String, x: float, y: float, fs: int, c:=WHITE, font: Font=null, align:=0, shadow:=false) -> void:
	# Coordinates refer to the visual centreline, not the font baseline.
	if font==null:font=body
	var y0:=floorf(y+(font.get_ascent(fs)-font.get_descent(fs))*.5)
	var xx:=floorf(x-font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x*(.5*align)) if align>0 else floorf(x)
	if shadow:
		draw_string_outline(font,_p(xx,y0+2),text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,6,Color(0.,.024,.025,.34))
	draw_string(font,_p(xx,y0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)
func center(text:String,x:float,y:float,fs:int,c:=WHITE,f:Font=null,shadow:=false)->void:label(text,x,y,fs,c,f,1,shadow)
func right(text:String,x:float,y:float,fs:int,c:=WHITE,f:Font=null,shadow:=false)->void:label(text,x,y,fs,c,f,2,shadow)
func arrow(x: float,y: float,d: int,c: Color,w: float=10.,stroke:=3.) -> void:
	draw_polyline(PackedVector2Array([_p(x-d*w*.47,y-w),_p(x+d*w*.47,y),_p(x-d*w*.47,y+w)]),c,stroke,true)
func keycap(t: String,x: float,y: float,w:=53.,fs:=20,c:=WHITE,fill:=false) -> void:
	if fill:block(x,y-16,w,32,color(c,.14))
	draw_rect(Rect2(x,y-16,w,32),color(c,.69),false,1.66,true)
	center(t,x+w*.5,y-1,fs,c,BOLD)
func slash(x: float,y: float,n: int,c: Color,h:=27.,w:=7.) -> void:
	for j in range(n):slant(x+j*(w+5.),y,w,h,c,.34)
func line_art(points: Array,x: float,y: float,k: float,c: Color,width:=2.) -> void:
	var p:=PackedVector2Array()
	for q in points:p.append(Vector2(q[0],q[1])*k+Vector2(x,y))
	draw_polyline(p,c,width,true)
func glyph(id: String,x: float,y: float,c:=WHITE,k:=1.) -> void:
	var pos:=_p(x,y)
	match id:
		'gear':
			draw_arc(pos,k*11.,0.,TAU,40,c,2.82*k,true)
			draw_arc(pos,k*4.33,0.,TAU,26,c,2.67*k,true)
			for j in range(8):
				var n:=Vector2.from_angle(float(j)*PI/4.)*k
				draw_line(pos+n*9.63,pos+n*15.52,c,4.02*k,true)
		'sound':
			line_art([[-1,-12],[-9,-5],[-15,-5],[-15,5],[-9,5],[-1,12],[-1,-12]],x,y,k,c,2.34*k)
			if g.mixer.active:
				for j in range(2):draw_arc(pos,(8.+j*6.)*k,-.77,.77,28,c,k*2.43,true)
			else:
				line_art([[5,-4],[14,5]],x,y,k,c,2.63*k);line_art([[5,5],[14,-4]],x,y,k,c,2.63*k)
		'weather':
			var v:bool=scheme.climate==1
			if scheme.climate!=2:
				var sun:=pos+(_p(0,0) if v else _p(-7,-6)*k)
				draw_arc(sun,(6.5 if v else 5.)*k,0.,TAU,33,c,2.26*k,true)
				for j in range(8):
					var n:=Vector2.from_angle(float(j)*PI*.25)*k
					if v or not j in [0,1,2]:draw_line(sun+n*9.,sun+n*13.,c,k*2.42,true)
			if not v:
				var pts:=PackedVector2Array()
				for poly in [[-4,2,4,1.57,4.59],[3,.0,7,3.64,6.28],[10,3,3,-1.58,1.57]]:
					for i in range(12):pts.append(pos+k*(_p(poly[0],poly[1])+Vector2.from_angle(lerpf(poly[3],poly[4],i/11.))*float(poly[2])))
				pts.append(pos+_p(-4,6)*k)
				draw_polyline(pts,c,2.1*k,true)
				for j in [0,1,2]:line_art([[-2+j*5,9],[-4+j*5,13]],x,y,k,c,2.15*k)
		'bike':
			for side in [-1,1]:draw_arc(pos+_p(12*side,5)*k,k*8.,0.,TAU,35,c,2.51*k,true)
			line_art([[-12,5],[-5,-6],[2,5],[-12,5],[-6,-6],[8,-6],[2,5],[8,-6],[6,-11],[13,-11]],x,y,k,c,2.49*k)
			line_art([[12,5],[8,-6]],x,y,k,c,2.33*k)
			line_art([[-12,-9],[-4,-9]],x,y,k,c,2.48*k)
		'book':
			line_art([[-14,-11],[-4,-11],[0,-7],[4,-11],[14,-11],[14,9],[4,9],[0,13],[-4,9],[-14,9],[-14,-11]],x,y,k,c,2.37*k)
			line_art([[0,-6],[0,12]],x,y,k,c,2.35*k)
		'mountain':
			line_art([[-17,10],[-4,-12],[2,-3],[7,-10],[19,10],[-17,10],[-10,-1]],x,y,k,c,2.45*k)
			line_art([[-10,-2],[-5,1],[-1,-4],[3,0]],x,y,k,c,2.1*k)
		'flag':
			line_art([[-9,15],[-9,-13],[12,-13],[6,-5],[12,2],[-9,2]],x,y,k,c,2.8*k)
		'clock':
			draw_arc(pos,13.*k,0.,TAU,40,c,2.7*k,true);line_art([[0,-9],[0,0],[6,3]],x,y,k,c,2.65*k)
		'exit':
			line_art([[-2,12],[-12,12],[-12,-12],[-2,-12]],x,y,k,c,2.57*k);arrow(x+9*k,y,1,c,7*k,2.57*k);line(x-5*k,y,x+11*k,y,c,2.57*k)
		'lightning':
			var q:=PackedVector2Array()
			for v in [[1,-16],[-12,3],[-2,3],[-5,16],[12,-4],[2,-4],[6,-16]]:q.append(pos+Vector2(v[0],v[1])*k)
			draw_colored_polygon(q,c)

func button(id: String,x: float,y: float,w: float,h: float,step:=0,alias:='') -> bool:
	var k:=id+str(step)
	var action:=id if alias=='' else alias
	boxes.append([Rect2(x,y,w,h),k,id,step,action])
	return mouse_id==k or (mouse_id=='' and g.focus<g.choice.size() and g.choice[g.focus]==action)
func hover_at(pos: Vector2) -> void:
	mouse_id=''
	for i in range(boxes.size()-1,-1,-1):
		var b: Array=boxes[i]
		if b[0].has_point(pos-origin):
			mouse_id=b[1]
			var k:int=g.choice.find(b[4])
			if k>=0:g.focus=k
			break
	Input.set_default_cursor_shape(Input.CURSOR_ARROW if mouse_id=='' else Input.CURSOR_POINTING_HAND)
func click_at(pos: Vector2) -> bool:
	for i in range(boxes.size()-1,-1,-1):
		var b: Array=boxes[i]
		if b[0].has_point(pos-origin):
			g.action(b[2],b[3]);return true
	return false
func start_button(id: String,x: float,y: float,w:=540.,h:=94.) -> void:
	var active:=button(id,x,y,w+12,h)
	var bg:=LIM if active else Color('c6e82e')
	if active:slant(x-7,y+8,w,h,color(BLACK,.58))
	slant(x,y,w,h,bg)
	label(MENU_LABELS[id],x+39,y+h*.5-1,39,INK,heavy)
	keycap('A' if pad else 'ENTER',x+w-174,y+h*.5,73,22,INK)
	for j in range(2):arrow(x+w-52+j*15,y+h*.5,1,INK,15.,5.6)
func short_action(id: String,title: String,icon: String,x: float,y: float,w: float,key: String) -> void:
	var active:=button(id,x-12,y-31,w+15,62.)
	var c:=LIM if active else WHITE
	glyph(icon,x+18,y,c,.93)
	label(title,x+54,y,27,c,strong)
	keycap(key,x+w-48,y,46,20,c)
func mini_header(tag: String,x: float=91.,y: float=63.) -> void:
	img(WORDMARK,x,y-18,222,36)
	if not tag.is_empty():
		line(x+251,y-12,x+251,y+13,color(MUTE,.52),1.7)
		label(tag,x+278,y,21,MUTE,strong)
func nav_back() -> void:
	var on:=button('back',1665,35,170,63)
	var c:=LIM if on else WHITE
	arrow(1686,67,-1,c,10.,3.)
	label('返回',1708,66,23,c,strong)
	keycap('B' if pad else 'ESC',1780,66,52,19,c)
func stamp(seconds: float, precise:=true) -> String:
	if seconds<0.:return '--:--.---' if precise else '--:--'
	var ms:=int(seconds*1000.)
	var base: String='%02d:%02d' % [ms/60000,ms/1000%60]
	return base+('.%03d'%(ms%1000)) if precise else base
func diff(dt: float) -> String: return ('+' if dt>0 else '−')+'%.2f'%absf(dt)
func _draw() -> void:
	if not g or not g.ready_done:return
	origin=(size-_p(1920.,1080.))*.5
	draw_set_transform(origin)
	boxes.clear()
	r=g.run
	scheme=g.profile
	pad=g.gamepad
	match g.mode:
		'home':home()
		'routes':routes()
		'garage':garage()
		'count':countdown()
		'ride':hud()
		'finish':finish()
		'pause':pause()
		'guide':guide()
		'settings':settings()
	if not g.mixer.active and g.mode not in ['home','settings']:
		glyph('sound',1849,1022,ORANGE,.85)

func home() -> void:
	wash(SHADE)
	img(TOPO,-origin.x,-origin.y,865,1080+2*origin.y,color(WHITE,.8))
	mini_header('山地速降   /   0.3')
	# Compact top right console, signalled by a single weather switch and two icons.
	var switch_on:=button('race',1101,34,362,60)
	slant(1104,34,342,60,LIM if switch_on else color(INK,.87))
	var fg:=INK if switch_on else LIM
	glyph('flag',1138,64,fg,.9)
	label(League.MODES[scheme.race],1167,63,25,fg,strong)
	for j in range(3):slant(1299.+13.*j,69.-j*5.,8.,9.+5.*j,color(fg,1. if j<scheme.race else .28),.29)
	keycap('R3' if pad else 'P',1373,64,41,19,fg)
	var active:=button('weather',1470,34,223,60)
	var c:=LIM if active else WHITE
	slant(1472,34,205,60,color(INK,.83))
	glyph('weather',1509,64,c,1.1)
	label(g.course.conditions()[scheme.climate],1541,64,22,c,strong)
	keycap('C' if not pad else '>',1626,64,32,19,c)
	for i in range(2):
		active=button(['mute','settings'][i],1695+74*i,34,67,60)
		slant(1695+74*i,34,61,60,LIM if active else color(INK,.82))
		glyph(['sound','gear'][i],1731+74*i,64,BLACK if active else WHITE)
	img(TITLE,59,162,598,194)
	slash(97,395,3,LIM,19.,5.)
	label(g.course.area.name,145,405,23,LIM,strong)
	label('%02d   /   %s'%[scheme.route%8+1,g.course.area.code],276,403,25,MUTE,BOLD)
	label(g.course.info.name,91,477,65,WHITE,heavy)
	var pick:=button('routes',409,441,205,68)
	slant(417,445,182,59,LIM if pick else color(INK,.85))
	keycap('VIEW' if pad else 'T',440,474,49,20,INK if pick else LIM)
	label('换赛道',505,475,23,INK if pick else LIM,strong)
	var row:=565.
	for k in range(3):
		var xx:float=[98.,290.,463.][k]
		label(['2.40',str(int(g.course.info.drop)),'05'][k],xx,row-2,49,WHITE,FAST)
		label(['公里','米落差','分段'][k],xx+[101,79,60][k],row+3,22,WHITE,strong,0,true)
		if k<2:line(xx+[164.,146.][k],row-13,xx+[164.,146.][k],row+13,color(MUTE,.52),2.)
	# The vertical profile is sampled directly from the playable trail.
	profile_plot(98,618,510,65)
	if g.book.best>0.:
		label('个人最佳',99,724,21,MUTE,strong)
		label(stamp(g.book.best),218,722,32,LIM,BOLD)
	else:
		label('S 级目标',98,725,22,MUTE,strong)
		label('01:34',217,723,33,LIM,FAST)
		line(296,712,296,736,color(MUTE,.4),2.)
		label('挑战个人幽灵' if scheme.race==0 else '同场对手  ×  5',322,724,22,WHITE,strong)
	start_button('start',89,785,510,86)
	short_action('bikes','车库','bike',97,925,189,'X' if pad else 'G')
	line(326,913,326,939,color(MUTE,.34),2.)
	short_action('guide','玩法指南','book',361,925,236,'Y' if pad else 'TAB')
	var id:int=scheme.bike
	var spec:Dictionary=Bike.SPECS[id]
	var col:=Color(spec.paint)
	var y:=925.
	var x:=1318.
	shade(x+40,y,1070.,284.,.78)
	var on:=button('bikes',x-190,y-49,377,102,0,'bikes')
	center('0%d   /   %s     •     %s'%[id+1,spec.code,spec.class],x,y+47,22,WHITE,strong,true)
	center(spec.name,x,y-4,49,LIM if on else WHITE,heavy,true)
	for sg in [-1,1]:
		var xx:float=x+sg*242.
		on=button('bike',xx-35,y-32,70,66,sg)
		slant(xx-31,y-25,56,53,LIM if on else color(BLACK,.68),.14)
		arrow(xx,y+1,sg,INK if on else WHITE,10,3.1)
	for j in range(6):slant(x-112+j*38,y+80,31,5,col if id==j else color(WHITE,.31),.54)
	var leave:=button('exit',1686,986,172,60)
	glyph('exit',1712,1016,LIM if leave else MUTE,.85)
	label('退出游戏',1740,1015,21,LIM if leave else MUTE,strong)

func profile_plot(x: float,y: float,w: float,h: float) -> void:
	var pts:=PackedVector2Array()
	var poly:=PackedVector2Array()
	for i in range(81):
		var f:=float(i)/80.
		var pt:=_p(x+w*f,y-h*g.course.value(f*2400.,1)/float(g.course.info.drop))
		pts.append(pt);poly.append(pt)
	poly.append(_p(x+w,y+h+3.));poly.append(_p(x,y+h+3.))
	draw_colored_polygon(poly,color(LIM,.071))
	draw_polyline(pts,color(LIM,.86),2.42,true)
	for j in range(6):
		var p:=pts[16*j]
		line(p.x,y-4.,p.x,y+h+3.,color(MUTE,.21),1.)
		draw_circle(p,4.7,LIM,true,-1,true)

func cockpit_switch() -> void:
	var on:=button('preview',1037,35,270,65)
	var paper:=LIM if on else WHITE
	slant(1048,37,241,58,LIM if on else color(INK,.86))
	keycap('Y' if pad else 'V',1077,66,40,21,INK if on else paper)
	label('查看整车' if g.cockpit else '试握车把',1141,65,24,INK if on else paper,strong)

func cockpit_card() -> void:
	wash(EDGE)
	shade(120,177,1393,694,.72)
	mini_header('车库   /   第一人称')
	nav_back()
	cockpit_switch()
	var id:int=scheme.bike
	var b:Dictionary=Bike.SPECS[id]
	var tint:=Color(b.paint)
	label(b.name,88,168,62,WHITE,heavy,0,true)
	label('0%d    %s'%[id+1,b.code],259,169,37,tint,FAST,0,true)
	label(b.kit,96,247,24,WHITE,strong,0,true)
	for j in range(6):
		var x:=99.+j*81.
		var on:=button('bike_id',x-5,302.,81,64,j)
		var c:=Color(Bike.SPECS[j].paint)
		slant(x,304,68,56,c if on or j==id else color(INK,.84))
		center('0%d'%(j+1),x+38.,328,33,INK if on or j==id else WHITE,FAST)
	start_button('confirm',91,405,472,73)
	if id in [2,4]:
		slant(94.,498.,379.,49.,color(INK,.86))
		label('中置表显示实时速度  /  km/h' if id==2 else '圆表显示动能，破风时显示余量',112,523,21,tint,strong)

func garage() -> void:
	if g.cockpit:
		cockpit_card()
		return
	wash(SHADE)
	img(TOPO,-origin.x,-origin.y,715,1080+origin.y*2,color(WHITE,.6))
	mini_header('车库')
	nav_back()
	cockpit_switch()
	var id: int=scheme.bike
	var b:Dictionary=Bike.SPECS[id]
	var tint:=Color(b.paint)
	slant(91,172,76,49,tint)
	center('0%d'%(id+1),132,194,38,INK,FAST)
	label(b.code,199,192,43,tint,FAST)
	label(b.name,88,293,82,WHITE,heavy)
	slant(304,275,83,40,color(tint,.18))
	center(b.class,348,294,23,tint,strong)
	label(b.kit,94,368,24,tint,strong)
	label(b.feel,94,412,22,WHITE,body)
	var stats: Array=[(b.speed-17.)/13.,(b.turn-.47)/.84,(b.grip-.52)/.72,(b.travel-.3)/1.06,(b.drive-.51)/.78]
	for i in range(5):
		var y:=487+i*48
		label(['极速','转向','抓地','避震','加速'][i],94,y,24,MUTE,strong)
		for k in range(18):slant(180+k*19,y-8,14,15,tint if k<round(stats[i]*18) else color(MUTE,.23),.31)
		right('%02d'%roundi(stats[i]*100),577,y-2,29,WHITE,BOLD)
	line(96,718,581,718,color(MUTE,.28),1.3)
	label('%.1f kg'%b.kg,94,756,31,tint,BOLD)
	label('轴距',226,757,19,MUTE,strong)
	label('%d mm'%int(b.base),275,756,26,WHITE,BOLD)
	label('行程',403,757,19,MUTE,strong)
	label('%d / %d'%[int(b.fork),int(b.shock)],456,756,26,WHITE,BOLD)
	start_button('confirm',87,817,478,88)
	label('选择后返回起点',95,949,22,MUTE,body)
	for j in range(6):
		var xx:=890.+j*140.
		var over:=button('bike_id',xx-8,887,133,101,j)
		var c:=Color(Bike.SPECS[j].paint)
		var active:=(id==j or over)
		slant(xx-5,895,118,65,c if active else color(INK,.78))
		center('0%d'%(j+1),xx+60,924,40,INK if active else WHITE,FAST)
		slant(xx-5,967,118,5,c)
	for sg in [-1,1]:
		var x:float=1300.+sg*472.
		var a:=button('bike',x-36.,889.,72.,84.,sg)
		arrow(x,931,sg,LIM if a else WHITE,16.,4.)
	center('右摇杆旋转  ·  LB / RB 切换' if pad else '拖动旋转   /   方向键切换   /   数字键 1–6 直选',1303,1022,22,WHITE,strong,true)

func page(title: String,sub: String) -> void:
	wash(PAGE)
	img(TOPO,-origin.x,-origin.y,985,1080+origin.y*2,color(WHITE,.83))
	mini_header(sub)
	nav_back()
	label(title,89,162,64,WHITE,heavy)
	line(94,230,1823,230,color(MUTE,.41),2.)

func guide() -> void:
	page('骑行指南','操作与技巧')
	var keys: Array=[
		['A  /  D','左摇杆','控制走线','向弯内压车，松开后逐渐回正。'],
		['W','RT','踩踏','松开后听飞轮，靠坡度和惯性滑行。'],
		['S','LT','双轮制动','刹车时重心前移。湿木桥上要早点刹。'],
		['Q  /  E','LB','单独后刹','入弯轻点让车尾滑出，松开恢复抓地。'],
		['C','RB','低趴滑行','按住减风阻、抗侧风，松开不会起跳。'],
		['SPACE','A','蓄力跳跃','按住压车，松开起跳。跳台自动起飞。'],
		['SHIFT','X','破风冲刺','每次消耗 50 动能，持续约 2.4 秒。'],
		['BKSP','Y','回到主线','卡住或失速时使用，会损失时间。'],
		['ESC','START','暂停','查看指南、更改设置或重新挑战。']]
	for i in range(keys.size()):
		var y:=296.+i*74.
		var item:Array=keys[i]
		var code:String=item[1] if pad else item[0]
		if pad and i==0:center('左摇杆',161,y,22,LIM,strong)
		else:keycap(code,102.,y,112,25,LIM,true)
		label(item[2],250,y,26,WHITE,strong)
		label(item[3],440,y,22,MUTE)
		line(100,y+35,946,y+35,color(MUTE,.145),1.4)
	line(995,267,995,938,color(MUTE,.21),1.6)
	var lessons:=[
		['抓住落地瞬间','过荧光门攒动能，擦身、控滑出弯也能加分。','下落末段再按一次跳跃键压车，着陆时就能提速。'],
		['读懂路况','落石往箭头方向躲，积水绕行或蓄力跳过。','看风袋辨风向，低趴，向来风一侧轻压车。'],
		['竞速与飞跃线','跟车降低风阻并蓄能，拉开一辆车身再变线。','断桥：先左后右，居中，保持 50 km/h 以上。']]
	for j in range(3):
		var y:=300.+210*j
		slant(1054,y-20,48,41,LIM)
		center('0%d'%(j+1),1080,y-2,27,BLACK,FAST)
		label(lessons[j][0],1130,y,32,WHITE,strong)
		label(lessons[j][1],1058,y+63.,24,MUTE)
		label(lessons[j][2],1058,y+105.,24,MUTE)
	label('空中微调车头：RT 下压 / LT 抬起' if pad else '空中微调车头：W 下压 / S 抬起',1056,921,23,LIM,strong)
	label('起点 VIEW 选赛道，R3 切模式。车库按 Y 试握，LB / RB 换车。' if pad else 'R  重来     F  全屏     M  静音     H  仪表     起点 T 选赛道、P 切换六人赛和单人计时     车库 V 试握',99,997,22,WHITE,strong)

func settings() -> void:
	page('骑行设置','偏好设置')
	var values:={ 'climate':g.course.conditions(),'steering':['关','开'],'graphics':['流畅','均衡','清晰'],'steady':['关','开'],'ghost':['关','开'],'hint':['关','开'],'full':['窗口','全屏'] }
	var focus_key: String=g.choice[g.focus]
	for j in range(g.choice.size()-1):
		var key:String=g.choice[j]
		var y:=288.+j*76.
		var active:=button(key,91,y-32,887,68)
		if active or key==focus_key:
			slant(92,y-33,876,65,color(LIM,.133))
			slant(92,y-33,7,65,LIM)
		label(OPTION_TEXT[key],130,y,26,WHITE,strong)
		var value: int=scheme[key]
		if key in ['music','fx']:
			for i in range(10):slant(614.+i*21.,y-10.,16,20,LIM if i<value else GREY)
			right(str(value),881,y-2.,30,WHITE,BOLD)
		else:center(values[key][value],739.,y,26,LIM if key==focus_key else WHITE,strong)
		for sg in [-1,1]:
			var x:float=737.+sg*187.
			var hit:=button(key,x-34,y-30,68,65,sg)
			arrow(x,y,sg,LIM if hit else MUTE,10,3.1)
		line(96,y+39,970,y+39,color(MUTE,.17),1.)
	if OPTION_HELP.has(focus_key):
		slash(1073,353,3,LIM)
		label(OPTION_TEXT[focus_key],1129,365,39,WHITE,heavy)
		var text:String=OPTION_HELP[focus_key]
		for k in range(3):label(text.substr(23*k,23),1072,452.+k*46,27,MUTE,body)
	label('使用方向键调整，改动自动保存。' if g.book.disk_ok else '无法写入本机存档，本次修改仅临时生效。',1070,853,23,MUTE if g.book.disk_ok else ORANGE,strong)
	if g.origin=='pause':label('天气和转向辅助只能在起点设置。',1070,906,22,ORANGE,strong)
	line(96,981,1824,981,color(MUTE,.22),1.)
	label('上下选择  /  左右调整  /  返回生效',96,1023,21,MUTE,strong)

func pause() -> void:
	wash(SHADE)
	block(-origin.x,-origin.y,size.x,size.y,color(INK,.43))
	img(TOPO,-origin.x,-origin.y,956,1080+2*origin.y,color(WHITE,.64))
	mini_header(g.course.title)
	label('已暂停',90,234,81,WHITE,heavy)
	label(stamp(r.clock),95,336,57,LIM,FAST)
	label('%.2f  /  2.40 KM'%(r.s/1000.),362,340,31,MUTE,BOLD)
	for i in range(g.choice.size()):
		var y:=457.+i*101.
		var hit:=button(g.choice[i],92.,y-40.,493.,84.)
		if hit:slant(92.,y-40.,479,83,LIM)
		label(MENU_LABELS[g.choice[i]],134,y,34,BLACK if hit else WHITE,strong)
		if hit:arrow(518,y,1,BLACK,11.,4.)
	label(League.MODES[scheme.race],94.,903.,25,LIM,strong)
	label('按 B 继续' if pad else 'ESC  继续骑行     /     R  重来',94,997,21,MUTE,strong)

func countdown() -> void:
	wash(EDGE)
	img(WORDMARK,65,55,204,33)
	label(g.course.title,64,125,25,WHITE,strong,0,true)
	var num:=maxi(ceili(g.count),1)
	var pulse:=1.-float(num-g.count)
	shade(960,434,752.,708.,.62)
	for side in [-1,1]:
		for k in range(3):slant(960+side*(141+24*k)-10,412,11.,51.,LIM if k<num else color(WHITE,.32),.3)
	center(str(num),959,413,int(235.+pow(pulse,3.)*37.),LIM,FAST,true)
	center('准备出发' if not g.contest else League.MODES[scheme.race]+'    /    末排起步',960,576,30,WHITE,strong,true)
	var tips:= '左摇杆 转向     RT 踩踏     LT 刹车     A 跳跃     X 破风' if pad else 'A / D   转向       W   踩踏       S   刹车       空格   跳跃       Shift   破风'
	if scheme.hint:
		slant(516,953,878,68,color(INK,.81));center(tips,960,986,24,WHITE,strong)
	right('按 A 出发' if pad else '回车直接出发',1854,70,24,WHITE,strong,true)

static func distance_label(meters:float) -> String:
	return '%.1f m'%absf(meters) if absf(meters)<10. else '%d m'%roundi(absf(meters))

func race_tower() -> void:
	# A sliding window on the live classification. Gaps refer to the player's
	# course station, so adjacent lines stay comparable on a split route.
	var order:Array=g.contest.standings()
	var first:=clampi(order.find(r)-1,0,order.size()-3)
	for row in range(3):
		var i:=first+row
		var rider:Heat=order[i]
		var me:=rider==r
		var y:=274.+row*37.
		var x:=63.-row*3.
		var text:=INK if me else WHITE
		slant(x,y-18.,242.,35.,LIM if me else color(INK,.72),.08)
		center('%02d'%(i+1),x+25.,y-1.,26,text,FAST)
		slant(x+47,y-11,6.,22.,INK if me else Color(rider.spec.paint),.08)
		label('你' if me else League.NAMES[rider.bike_id],x+66.,y-1.,21,text,strong)
		if me:
			right(r.spec.code,x+228.,y-1.,22,text,BOLD)
		elif rider.done:
			right('已冲线',x+228.,y-1.,19,TEAL,strong)
		else:
			var d:=rider.s-r.s
			label('前' if d>0. else '后',x+136.,y-1.,17,MUTE,strong)
			right(distance_label(d),x+228.,y-1.,24,text,BOLD)

func drive_panel() -> void:
	var ch:=r.frame
	slant(1484.,819.,353.,93.,color(INK,.77),.11)
	for i in range(3):
		var x:=1509.+i*129.
		var single:=r.bike_id==3 and i==2
		label(['踏频','功率','挡位'][i],x,839.,18,MUTE,strong)
		if i<2:
			var value:=roundi(ch.cadence if i==0 else ch.watts)
			label(str(value),x-5.,875.,46,WHITE,FAST)
			label('RPM' if i==0 else 'W',x+67.,882.,22,TEAL,BOLD)
			line(x+114.,837.,x+109.,885.,color(MUTE,.38),1.5)
		elif single:
			label('单速',x-4.,879.,23,WHITE,strong)
		else:
			label('%02d'%(ch.gear+1),x-4.,875.,46,WHITE,FAST)
	# Actual applied effort, not raw input: cuts out when braking and airborne.
	for k in range(20):
		slant(1499.+k*16.25,900.,13.,6.,TEAL if ch.delivery*20.>k else color(WHITE,.24))
	var q:=r.flow
	var hot:=r.surge>0.
	var tc:=LIM if q>=50. or hot else WHITE
	glyph('lightning',1506,962,tc,1.16)
	label('破风' if hot else '动能',1531,961,25,tc,strong,0,true)
	right('%.1f s'%r.surge if hot else '%d'%roundi(q),1842,953,56,tc,FAST,true)
	for i in range(2):
		var xx:=1488.+i*181.
		var f:=clampf((r.surge/2.44 if hot else q/100.)*2.-i,.0,1.)
		slant(xx,997.,169.,13.,color(WHITE,.31))
		if f>.003:slant(xx,997.,169.*f,13.,tc)
	if q>=50. and not hot:
		keycap('X' if pad else 'SHIFT',1609,962,66,22,LIM,true)
		label('可破风',1684,962,19,LIM,strong,0,true)
	elif not hot and scheme.hint and r.s<475.:
		right('穿过荧光门积攒动能',1840.,1039.,18,WHITE,body,true)

func dashboard() -> void:
	# Limited guard rails: no UI crosses the rider's vanishing point.
	var heading:=r.road.elapsed_sector(r.s)
	shade(107,76,641.,401.,.45)
	img(MARK,67.,45.,48.,37.,LIM)
	label('0%d  /  %s'%[heading+1,g.course.area.sectors[heading]],130,63,24,WHITE,strong,0,true)
	label(stamp(r.clock),61.,126.,61,WHITE,FAST,0,true)
	if g.contest!=null:
		var place:int=g.contest.rank
		var hue:=LIM if place<4 else WHITE
		slant(59,173,160,66,PANEL)
		label('%d'%place,81,201,55,hue,FAST)
		label('/ 6',120,207,29,WHITE,BOLD)
		label('名次',159,208,19,MUTE,strong)
		var meta: String='领骑中' if place==1 else '距头名  '+distance_label(g.contest.leader_gap)
		if r.draft>.2:meta='跟车蓄能'
		slant(226,187,176.,46,color(INK,.84))
		center(meta,318,209,20,TEAL if r.draft>.2 else WHITE,strong)
		if r.draft>.12:slant(225,231,170*r.draft,4,TEAL)
		if g.stage_timer<=0.:race_tower()
		# Shoulder checks live at the very edge of the lens, outside the trail sightline.
		if g.contest.nearest<3.4 and absf(g.contest.nearest_x)>.80:
			var flank:=int(signf(g.contest.nearest_x))
			var weight:=.87*(1.-smoothstep(1.48,3.4,g.contest.nearest))
			for n in [0,1]:arrow(960.+flank*(911.-n*17.),579.,-flank,color(ORANGE,weight*(1.-n*.4)),18.-n*4.,4.)
	elif g.book.best>0. and scheme.ghost==1:
		var dt:float=r.clock-g.book.time_at(r.s)
		var c:=TEAL if dt<0. else ORANGE
		slant(63,174,178,39,PANEL)
		label('PB',83,193,22,WHITE,BOLD)
		label(diff(dt),129,192,26,c,BOLD)
	# Five timing sectors. The triangular rider mark is always drawn to true scale.
	var x:=690.
	var p:=r.s/2400.
	shade(960,0.,935.,261.,.45)
	label(r.road.info.name,x+1.,46.,23,WHITE,strong,0,true)
	center('%.2f  /  2.40 KM'%(r.s/1000.),960.,45.,27,WHITE,BOLD,true)
	right('%d%%'%floori(p*100.),1233.,44.,32,LIM,FAST,true)
	for i in range(5):
		var x0:=x+i*110.
		var f:=clampf(p*5.-i,.0,1.)
		slant(x0,78,103,6,color(WHITE,.39))
		slant(x0,78,103*f,6,LIM)
	for seg in r.forks:
		var a:=x+543.*float(seg[0])/2400.
		draw_circle(_p(a,81),5.,ORANGE,true,-1.,true)
	if g.contest!=null:
		for cpu in g.contest.pilots:
			var tp:=_p(x+543.*cpu.rider.s/2400.,82.)
			draw_circle(tp,5.5,BLACK);draw_circle(tp,3.7,Color(cpu.rider.spec.paint))
	var sx:=x+543.*p
	draw_colored_polygon(PackedVector2Array([_p(sx-7.,65.),_p(sx+7.,65.),_p(sx,76.)]),LIM)
	# Score and route map
	shade(1830,92.,639.,485.,.56)
	right(str(r.points),1846,71,53,LIM,FAST,true)
	right('极限积分',1846,126,22,WHITE,strong,true)
	if r.streak>1:right('×%02d  连击'%r.streak,1718,126,22,LIM,strong,true)
	if r.s<2373.:navigation_map()
	# Odometer and kinetic charge hug the outer bars.
	shade(69.,988.,808.,494.,.81)
	var kph:=r.v*3.6
	label('%03d'%roundi(kph),60.,917.,119,WHITE,FAST,0,true)
	label('KM/H',260,942.,32,LIM,FAST,0,true)
	for i in range(23):
		var on:=kph>=float(i)*5.26
		var h:=13.+i*.21
		slant(62.+i*12.3,1000.-h,9.3,h,((ORANGE if kph>104 else LIM) if on else color(WHITE,.39)),.23)
	var status:='踩踏' if r.frame.delivery>.1 else '滑行'
	if r.stance>.41:status='低趴' if r.low_pose else '压车'
	if r.brake>.2:status='制动'
	if r.rear_brake>.22:status='后刹'
	if r.frame.slip>.41:status='控滑' if absf(r.frame.tail)>.042 else '打滑'
	if r.airtime>0.:status='腾空'
	if r.crash_timer>0.:status='摔车'
	var slippery:=maxf(r.brake,r.rear_brake)>.22 or r.frame.slip>.29
	label(status,66.,1032,19,ORANGE if slippery else WHITE,strong,0,true)
	var terrain:='湿木' if r.deck and r.wet>.5 else ('木板' if r.deck else ('泥地' if r.wet>.53 else '砂石'))
	if not r.deck:
		if g.course.snow:terrain='新雪' if r.wet>.5 else '压雪'
		elif g.course.zone==3:terrain='赤砂'
		elif g.course.zone==1:terrain='岩土'
	if r.hazards.depth>.02:terrain='薄冰' if g.course.snow else '积水'
	label(terrain,135,1032,19,TEAL if terrain in ['积水','薄冰'] else MUTE,strong,0,true)
	if r.charge>.1:
		block(205,1028,116.*r.charge,5,LIM)
	else:
		line(207.,1027.,226.,1036.,MUTE,2.)
		line(207.,1036.,226.,1036.,MUTE,2.)
		label('%d%%'%roundi(-r.actual_grade*100.),238,1030,23,WHITE,BOLD,0,true)
	shade(1770.,970.,960.,576.,.84)
	drive_panel()

func navigation_map() -> void:
	var x:=1763.
	var y:=404.
	var meters:=minf(121.,2400.-r.s)
	var points:=PackedVector2Array()
	var other:=PackedVector2Array()
	var here:=r.road.point(r.s,0.,0.,r.alternate)
	var a:=r.road.yaw(r.s,r.alternate)
	var rightward:=Vector3(cos(a),0.,sin(a))
	for i in range(43):
		var d:=i/42.*meters
		var w:=(r.road.point(r.s+d)-here).dot(rightward)
		var q:=(r.road.point(r.s+d,0.,0.,true)-here).dot(rightward)
		var yy:=y-1.76*d
		points.append(_p(x+clampf(w*1.06,-112.,102.),yy))
		if absf(q-w)>.28:other.append(_p(x+clampf(q*1.06,-112.,102.),yy))
	shade(x,y-103.,304.,419.,.42)
	draw_polyline(points,color(BLACK,.77),9.3,true)
	draw_polyline(points,color(WHITE,.88),4.2,true)
	if other.size()>1:
		draw_polyline(other,color(INK,.83),8.,true)
		draw_polyline(other,LIM,4.,true)
	if g.contest!=null:
		for cpu in g.contest.pilots:
			var t:Heat=cpu.rider
			if t.s<r.s-5. or t.s>r.s+meters or t.crash_timer>0.:continue
			var dx:float=(t.position()-here).dot(rightward)
			var tp:=_p(x+clampf(dx*1.06,-112.,102.),y-1.76*(t.s-r.s))
			draw_circle(tp,7.3,INK);draw_circle(tp,5.,Color(t.spec.paint))
	var xx:=x+r.x*1.3
	draw_colored_polygon(PackedVector2Array([_p(xx-11.,y+12.),_p(xx,y-14.),_p(xx+11.,y+12.),_p(xx,y+7.)]),LIM)
	if meters<121.:glyph('flag',points[-1].x+6,points[-1].y-18,LIM,.85)

func tip(text: String,accent:=LIM, y:=711.) -> void:
	var len1:=strong.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
	var w:=len1+71.
	slant(956.-w*.5,y-27.,w,54.,color(INK,.84))
	slant(956.-w*.5,y-27.,6.,54.,accent)
	center(text,960,y,24,WHITE,strong)
func hazard_band(title: String,meters: float,side: int,c: Color) -> void:
	var tag:=('%d m'%ceili(meters)) if meters>.0 else 'NOW'
	var w:=strong.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+179.
	var x:=959.-w*.5
	slant(x,124.,w,57.,color(INK,.9))
	slant(x,124.,6.,57.,c)
	for t in range(2):arrow(x+35.+t*12.,152.,side,c,10.,3.3)
	label(title,x+72.,151.,24,WHITE,strong)
	line(x+w-81,141,x+w-81,164,color(WHITE,.33),1.5)
	center(tag,x+w-39.,150.,26,c,BOLD)

func road_hints() -> bool:
	var hz:=r.hazards
	for st in hz.SLIDES:
		var distance:float=st.x-r.s
		# Do not steer into the previous obstacle when two hazards overlap.
		var sight:=39. if st.x>1800. else 56.
		if distance>0. and distance<sight:
			hazard_band('落石   靠右通过' if st.y<0. else '落石   靠左通过',distance,-int(st.y),ORANGE)
			return true
	for q in hz.POOLS:
		var distance:float=q.x-r.s-q.w*.85
		var sight:=24. if q.x>950. and q.x<980. else 39.
		if distance>0. and distance<sight:
			hazard_band(('薄冰' if g.course.snow else '积水')+('   靠左或跳过' if q.y>0. else '   靠右或跳过'),distance,-int(signf(q.y)),TEAL)
			return true
	for span in hz.WINDS:
		if r.s>span.x-30. and r.s<span.y:
			var title:='横风   向左修正' if span.z>0. else '横风   向右修正'
			if scheme.hint:title+='   '+('RB' if pad else 'C')+' 低趴'
			hazard_band(title,span.x-r.s,-int(signf(span.z)),TEAL)
			return true
	return false

func alert_panel() -> void:
	if r.crash_timer>0.:
		shade(960.,482.,1045.,613.,.82)
		center(g.msg,960,449,43,ORANGE,heavy,true)
		center('重新上车    %.1f s'%r.crash_timer,960,527,29,WHITE,strong,true)
		return
	if not scheme.hud:return
	if g.msg_timer>0. and g.msg_type not in ['crash','status']:
		var ink:=ORANGE if g.msg_type=='miss' else LIM
		var c:String=g.msg
		if g.msg_type=='scored':c+='   +%d'%int(g.event_power)
		var t:=minf(1.,g.msg_timer*5.)
		shade(960,252.,628.,166.,.42*t)
		center(c,960,249-(1.-t)*16.,30,color(ink,t),strong,true)
	if g.stage_timer>0.:
		var i:int=g.last_split
		var x:=57.
		slant(x,265,370,104,PANEL)
		slant(x,265,7,104,LIM)
		label('0%d   %s'%( [i,g.course.area.sectors[i-1]] ),x+37,293,23,LIM,strong)
		var lap:=float(r.split_times[i-1])-(float(r.split_times[i-2]) if i>1 else 0.)
		label(stamp(lap),x+29.,338.,34,WHITE,BOLD)
		if g.best_splits.size()>i-1:
			var delta:=float(r.split_times[i-1])-float(g.best_splits[i-1])
			right(diff(delta),x+328.,339.,29,TEAL if delta<0. else ORANGE,BOLD)
	if r.alternate:
		if not scheme.hint:return
		if r.fork_id<r.forks.size() and r.s<float(r.forks[r.fork_id][0])+float(r.forks[r.fork_id][4]):
			tip('飞跃线    /    车头居中，保持 50 km/h 以上',LIM)
		else:tip('飞跃线    /    保持居中',LIM)
		return
	if r.fork_id<r.forks.size():
		var fork:Array=r.forks[r.fork_id]
		var dist:=float(fork[0])+4.-r.s
		if dist<75. and dist>0.:
			var left:bool=fork[2]<0.
			shade(960.,169.,922.,235.,.67)
			center(('左侧飞跃线' if left else '右侧飞跃线')+'     /    %d m'%ceili(dist),960,158,33,LIM,heavy,true)
			arrow(744 if left else 1176,159,-1 if left else 1,LIM,17,6.)
			if scheme.hint:tip('瞄准绿色箭头走捷径，留在另一侧走主桥',LIM)
			return
	if road_hints():return
	if not scheme.hint:return
	if g.msg_timer>0. and g.msg_type=='status':tip(g.msg);return
	if g.course.exposure(r.s)*r.x>0. and r.margin<.88:
		tip('左侧悬崖    /    向右收线' if r.x<0. else '右侧悬崖    /    向左收线',ORANGE)
	elif g.course.zone==1 and r.s>41. and r.s<76.:
		tip('右侧悬崖    /    橙桩外没有护栏',ORANGE)
	elif g.course.snow and r.s>41. and r.s<82.:
		tip('雪地易滑    /    弯前制动',TEAL)
	elif r.s<41.:
		tip('按住 RT  加速，左摇杆转向' if pad else '按住 W 加速，A / D 转向')
	elif g.contest!=null and r.s<96.:
		tip('跟在对手后方蓄能，变线超车',TEAL)
	elif r.s<81. and r.marks==0:
		tip('穿过两根荧光绿标之间')
	elif r.s>=117. and r.s<=157.:
		tip('跳台自动起飞，落地前按住 '+('A' if pad else '空格')+' 压车')
	elif r.s>=261. and r.s<304. and r.flow>=50.:
		tip(('X' if pad else 'Shift')+'   消耗 50 动能，破风提速')
	elif r.s>425. and r.s<467.:
		tip(('LB' if pad else 'Q')+' 轻点后刹，滑过弯心后松开')
	elif r.s>861. and r.s<930. and r.weather==0:
		tip('前方降雪    /    提前刹车' if g.course.snow else '前方降雨    /    提前刹车',TEAL)
	elif r.s>2288.:
		tip('距离终点   %d m'%ceili(2400.-r.s))

func hud() -> void:
	if scheme.hud:
		wash(EDGE)
		dashboard()
	alert_panel()

func finish() -> void:
	wash(PAGE)
	img(TOPO,-origin.x,-origin.y,1065,1080+origin.y*2,color(WHITE,.68))
	mini_header(g.course.title)
	var award: String=g.award_rank()
	var tint:=LIM if award=='S' else WHITE
	slant(91,160,144,145,LIM)
	center(award,175,218,121,INK,FAST)
	label(('夺冠' if g.contest.rank==1 else '第 %d 名  /  6'%g.contest.rank) if g.contest else '完成速降',288,197,60,WHITE,heavy)
	label(r.spec.name+'   /   '+g.course.conditions()[r.weather]+'   /   '+('辅助转向' if r.assist else '自由转向'),292,278,24,MUTE,strong)
	label(stamp(r.clock),84,400,122,tint,FAST)
	if g.book.session_best:
		slant(93,509,157,44,LIM);center('个人新纪录',174,531,24,INK,strong)
	elif g.personal>0.:
		label('个人最佳',96,530,25,MUTE,strong)
		label(stamp(g.personal),222,528,33,WHITE,BOLD)
	if g.personal>0.:
		right(diff(r.clock-g.personal)+' s',660,526,34,TEAL if g.book.session_best else ORANGE,BOLD)
	for i in range(3):
		var xx:=96.+i*211.
		var c:=LIM if r.clock<=g.MEDALS[i] else MUTE
		label(['S','A','B'][i],xx,618,39,c,FAST)
		label(stamp(g.MEDALS[i],false),xx+38.,619,31,c,BOLD)
	var hz:=r.hazards
	label('落石  %d/2      %s  %d/3      稳过横风  %d/2'%[hz.diverted,'避冰' if g.course.snow else '避水',hz.cleared,hz.crossed],98,709,23,TEAL,strong)
	start_button('restart',89,783,538,88)
	short_action('bikes','换车','bike',98,930,183,'X' if pad else 'G')
	short_action('home','返回起点','flag',368,930,250,'B' if pad else 'ESC')
	line(798,144,798,950,color(WHITE,.17),1.5)
	var x:=883.
	if g.contest!=null:
		label(League.MODES[scheme.race],x,178,39,WHITE,heavy)
		right('冲线瞬间',1380,180,22,MUTE,strong)
		right('用时   /   剩余距离',1810,180,22,MUTE,strong)
		for i in range(6):
			var y:=248.+i*60.7
			var who:Heat=g.contest.podium[i]
			var me:=who==r
			var c:Color=Color(who.spec.paint)
			if me:slant(x-12,y-26.,938.,54.,color(LIM,.169))
			label('0%d'%(i+1),x,y,29,LIM if me else WHITE,FAST)
			slant(x+68,y-11.,10.,24.,c)
			label('你' if me else League.NAMES[who.bike_id],x+102,y,25,LIM if me else WHITE,strong)
			label(who.spec.name,x+323,y,23,c,strong)
			label(who.spec.code,x+412,y-1.,26,MUTE,BOLD)
			right(stamp(who.clock) if who.done else '%d m'%ceili(2400.-who.s),1810.,y-1.,31,LIM if me else (WHITE if who.done else MUTE),BOLD)
	else:
		label('分段计时',x,183,37,WHITE,heavy)
		right('本段',1500,188,22,MUTE,strong)
		right('对比最佳',1810,188,22,MUTE,strong)
		for j in range(5):
			var y:=261.+j*76.
			line(x,y-39.,1816,y-39.,color(MUTE,.23),1.5)
			label('0%d'%(j+1),x,y,32,LIM,FAST)
			label(g.course.area.sectors[j],x+83.,y,26,WHITE,strong)
			var seg:=float(r.split_times[j])-(float(r.split_times[j-1]) if j>0 else 0.)
			right(stamp(seg),1500.,y-1.,32,WHITE,BOLD)
			if g.best_splits.size()==5:
				var old:=float(g.best_splits[j])-(float(g.best_splits[j-1]) if j>0 else 0.)
				right(diff(seg-old),1810.,y,30,TEAL if seg<=old else ORANGE,BOLD)
			else:right('—',1810.,y,25,GREY,strong)
	line(x,616.,1816,616.,color(MUTE,.36),2.)
	var numbers: Array=['%d'%r.points,'%.1f'%(r.top*3.6),'%d / 2'%r.cuts,'%d'%r.grazes,'%d / 31'%r.marks,'%.1f s'%r.total_air,'%d'%r.falls,'%d'%r.peak_streak]
	if g.contest!=null:
		numbers[3]=str(g.contest.passes);numbers[5]='%.1f s'%g.contest.drafted
	for k in range(8):
		var xx:=x+244.*(k%4)
		var yy:=692.+139.*floorf(k/4.)
		label(numbers[k],xx,yy,47,LIM if k==0 else WHITE,FAST)
		label(['极限积分','极速 km/h','飞跃捷径',('超车' if g.contest else '极限擦身'),'穿门',('跟车蓄能' if g.contest else '腾空'),'摔车','最高连击'][k],xx,yy+52.,22,MUTE,strong)
	label(('成绩已存至本机。榜单显示你冲线时的位置。' if g.contest else '个人最佳与幽灵已保存至本机。') if g.book.disk_ok else '未能写入本机。本次结果只保留在游戏中。',884,971.,23,TEAL if g.book.disk_ok else ORANGE,strong)
const TINTS:=[Color('dafa34'),Color('49e5bd'),Color('71dcff'),Color('ff9854')]
var posters: Array[Texture2D]=[]

func routes() -> void:
	if posters.is_empty():
		for i in range(4):posters.append(load('res://ui/district%d.jpg'%i))
	wash(PAGE)
	block(-origin.x,-origin.y,size.x,size.y,color(INK,.62))
	img(TOPO,-origin.x,-origin.y,1050,1080+2*origin.y,color(WHITE,.64))
	mini_header('赛道选择')
	nav_back()
	var zone:int=g.survey/8
	var row:int=g.survey%8
	var book:Dictionary=g.Trail.TOUR[zone]
	var track:Dictionary=book.trails[row]
	var tone:Color=TINTS[zone]
	label('选择赛区',89,154,53,WHITE,heavy)
	slash(348,141,3,LIM,25.)
	label('04',405,151,35,LIM,FAST)
	label('赛区',452,153,22,MUTE,strong)
	label('/',525,151,27,GREY,BOLD)
	label('32',556,151,35,LIM,FAST)
	label('条赛道',603,153,22,MUTE,strong)
	right('左右切换赛区    /    上下选择赛道    /    A 确认' if pad else '左右切换赛区    /    上下或数字键 1–8 选择赛道',1822,155,23,MUTE,strong)
	for i in range(4):
		var x:=94.+436.*i
		var hot:=button('zone',x,218,420,248,i)
		var on:bool=i==zone
		var accent:Color=TINTS[i]
		var target:Dictionary=g.Trail.TOUR[i]
		img(posters[i],x,218,420,236)
		if not on:block(x,218,420,236,color(INK,.11 if hot else .38))
		for v in range(92):block(x,362.+v,420,1.01,color(INK,.85*float(v)/91.))
		slant(x+18.,234,62,38,accent if on or hot else color(INK,.81))
		center('0%d'%(i+1),x+52.,251,30,INK if on or hot else WHITE,FAST)
		label(target.name,x+21.,415,33,WHITE,strong,0,true)
		right(target.code,x+399.,418,24,accent if on else WHITE,BOLD,true)
		if on or hot:
			draw_rect(Rect2(x,218,420,236),accent,false,4. if on else 1.6,true)
			block(x,452.,420.,7.,accent)
	var xx:=96.
	for i in range(8):
		var y:=520.+59.*i
		var t:Dictionary=book.trails[i]
		var hot:=button('row',xx,y-26.,838.,53.,i)
		var on:=i==row
		if on or hot:slant(xx,y-26,822.,52.,tone if on else color(tone,.18))
		else:line(xx+9,y+29.,xx+827.,y+29.,color(MUTE,.16),1.2)
		label('%02d'%(i+1),xx+33.,y-1.,30,INK if on else tone,FAST)
		label(t.name,xx+106.,y,26,INK if on else WHITE,strong)
		if zone*8+i==scheme.route:
			glyph('flag',xx+302.,y,INK if on else tone,.79)
			label('当前',xx+326.,y,18,INK if on else tone,strong)
		for k in range(5):
			slant(xx+499.+k*18.,y+6.-k*3.6,12.,7.+k*3.6,color(INK if on else tone,1. if k<t.difficulty else .21),.26)
		right('%d m'%t.drop,xx+755.,y-1,26,INK if on else MUTE,BOLD)
		if on:arrow(xx+788.,y,1,INK,9.,3.5)
	line(982,510,982,946,color(MUTE,.31),1.5)
	var x:=1041.
	label('%02d'%(row+1),x,536,54,tone,FAST)
	label(track.name,x+96,539,43,WHITE,heavy)
	right('2.40 KM',1620,539,31,WHITE,BOLD)
	glyph('mountain',1671,539,tone,.93)
	right('%d m'%track.drop,1799.,539,31,tone,BOLD)
	var spine: Array=track.plan
	var points:=PackedVector2Array()
	var lo:float=spine.min()
	var hi:float=spine.max()
	for j in range(spine.size()):
		var along:=float(j)/(spine.size()-1.)
		points.append(_p(x+8.+735.*along,645.-(float(spine[j])-.5*(lo+hi))*minf(1.,102./maxf(1.,hi-lo))))
	for p in range(6):line(x+8.+147.*p,586,x+8.+147.*p,706,color(MUTE,.17),1.5)
	draw_polyline(points,color(BLACK,.84),8.,true)
	draw_polyline(points,tone,3.,true)
	for j in range(6):draw_circle(points[j*30],5.2,WHITE,true,-1.,true)
	label('赛道俯视    /    5 段计时',x+5.,737,20,MUTE,strong)
	right('难度   %d / 5'%track.difficulty,x+743.,737,20,tone,strong)
	label(book.hint,x+3.,804,25,WHITE,strong)
	start_button('choose',x,872,741.,81.)
	label('按 B 取消' if pad else '按 ESC 取消，确认后回到起点',100,1016,21,MUTE,strong)
