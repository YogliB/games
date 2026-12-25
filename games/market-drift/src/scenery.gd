extends Node3D

const Circuit = preload("res://circuit.gd")
const INK := Color("252033")
const LIGHT := Color("ffe7b6")
const OCHRE := Color("efa345")
const ROCK := [Color("9d6483"), Color("be7a8b"), Color("e19b90"), Color("705179"), Color("875578")]
const FABRIC := [Color("ed654d"), Color("f5b34e"), Color("409896"), Color("9274ba")]
const STRIPE := [Color("ffb077"), Color("ffe0a4"), Color("88d1c2"), Color("c6a8dd")]
var materials := {}
var rng := RandomNumberGenerator.new()
var route: Circuit

func build(circuit: Circuit) -> void:
	route = circuit
	rng.seed = 91802
	_build_sky()
	_build_cliff()
	_build_ribbon()
	_build_market()
	_build_background()
	_batch_props(self)

func material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = color
		materials[color] = mat
	return materials[color]

func block(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, at, color)

func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color)
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	for vertex in [a, b, c, a, c, d]:
		st.set_color(color)
		st.add_vertex(vertex)

func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _commit(parent: Node3D, st: SurfaceTool) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func _build_sky() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type sky;
void sky() {
	float y = EYEDIR.y;
	vec3 peach = vec3(.99,.53,.37);
	vec3 mauve = vec3(.64,.39,.58);
	vec3 violet = vec3(.23,.21,.46);
	vec3 sky_color = mix(mix(peach, mauve, smoothstep(-.035,.19,y)), violet, smoothstep(.08,.60,y));
	float phase = atan(EYEDIR.x,EYEDIR.z);
	float patch = smoothstep(.38,.91,cos(phase*9.0 + y*81.0)) * smoothstep(-.33,.35,cos(phase*4.0 - y*17.0));
	float band = sin(y*170.0 + sin(phase*13.0)*1.15 + cos(phase*3.0)*2.0);
	float strands = smoothstep(.63,.95,band) * patch * smoothstep(.05,.11,y) * (1.-smoothstep(.18,.35,y));
	sky_color = mix(sky_color, vec3(.98,.60,.55), strands*.64);
	vec3 sun_direction = normalize(vec3(.68,.168,.61));
	float sun = smoothstep(.9981,.99825,dot(EYEDIR,sun_direction));
	sky_color = mix(sky_color,vec3(1.,.70,.49),sun);
	COLOR = sky_color;
} """
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = shader
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	var dome := WorldEnvironment.new()
	dome.environment = env
	add_child(dome)

func _strip(st: SurfaceTool, start: float, end: float, left: float, right: float, up: float, color: Color) -> void:
	_quad(st, route.point(start, left) + Vector3.UP * up, route.point(end, left) + Vector3.UP * up, route.point(end, right) + Vector3.UP * up, route.point(start, right) + Vector3.UP * up, color)

func _build_ribbon() -> void:
	var st := _begin()
	var steps := ceili(route.length * 1.5)
	for i in steps:
		var s := i * route.length / steps
		var t := (i + 1) * route.length / steps
		_strip(st,s,t,-Circuit.ROAD-.35,Circuit.ROAD+.35,-.01,INK)
		_strip(st,s,t,-Circuit.ROAD,Circuit.ROAD,0.01,Color("4c4568"))
		_strip(st,s,t,-Circuit.ROAD+.45,Circuit.ROAD-.45,.016,Color("655576"))
		for side in [-1.0,1.0]:
			_strip(st,s,t,side*5.43,side*5.35,.026,OCHRE)
			_strip(st,s,t,side*5.79,side*5.56,.026,LIGHT if int(i / 3.0) % 2 == 0 else Color("dc775c"))
		if i % 12 < 5:
			_strip(st,s,t,-.045,.045,.021,Color("b99d99"))
		if i % 7 < 5:
			var track_offset := 3.72 + sin(s*.15)*.45
			_strip(st,s,t,track_offset,track_offset+.065,.028,Color("574b6a"))
			_strip(st,s,t,track_offset+.16,track_offset+.2,.028,Color("574b6a"))
			_strip(st,s,t,-track_offset,-track_offset-.06,.028,Color("574b6a"))
	for i in 18:
		for j in 2:
			_strip(st,(j-1)*.52,j*.52,-5.4+i*.6,-4.8+i*.6,.037,LIGHT if (i+j)%2==0 else INK)
	_commit(self,st)
	_build_rails()

func _build_rails() -> void:
	var st := _begin()
	var chunks := ceili(route.length / 2.3)
	for i in chunks:
		var s := i * route.length / chunks
		var t := (i+1) * route.length / chunks
		for side in [-1.0,1.0]:
			var a := route.point(s,side*6.02)
			var b := route.point(t,side*6.02)
			var out_a := route.point(s,side*6.37)
			var out_b := route.point(t,side*6.37)
			var top := Vector3.UP * (1.03 if side > 0 else .76)
			_quad(st,a,b,b+top,a+top,INK)
			_quad(st,a+top,b+top,out_b+top,out_a+top,Color("e4ae93"))
			_quad(st,out_a,out_b,out_b+top,out_a+top,Color("55405a"))
			var lift := route.point(s,side*6.008)-a
			var lo := Vector3.UP*.13
			var hi := top-Vector3.UP*.12
			_quad(st,a.lerp(b,.10)+hi+lift,a.lerp(b,.42)+hi+lift,a.lerp(b,.69)+top*.50+lift,a.lerp(b,.38)+top*.50+lift,OCHRE)
			_quad(st,a.lerp(b,.38)+top*.50+lift,a.lerp(b,.69)+top*.50+lift,a.lerp(b,.42)+lo+lift,a.lerp(b,.10)+lo+lift,OCHRE)
	_commit(self,st)

func _build_cliff() -> void:
	var st := _begin()
	var vertices := PackedVector2Array()
	var inside := PackedVector3Array()
	var outer := PackedVector3Array()
	var chunks := ceili(route.length / 2.7)
	for i in chunks:
		var s := i * route.length / chunks
		var p := route.point(s,-7.15) - Vector3.UP*.16
		inside.append(p)
		vertices.append(Vector2(p.x,p.z))
		var projection := 8.1 + sin(s*.14)*.61 + sin(s*.73)*.21
		outer.append(route.point(s,projection) - Vector3.UP*.21)
	var indices := Geometry2D.triangulate_polygon(vertices)
	for i in range(0, indices.size(), 3):
		for j in range(3):
			st.set_color(Color("d6a094"))
			st.add_vertex(inside[indices[i+j]])
	for i in chunks:
		var j := (i+1)%chunks
		var a := outer[i]
		var b := outer[j]
		var s := i*route.length/chunks
		var t := (i+1)*route.length/chunks
		_quad(st,route.point(s,5.55)-Vector3.UP*.09,route.point(t,5.55)-Vector3.UP*.09,b,a,Color("cf897e"))
		_quad(st,route.point(s,-5.55)-Vector3.UP*.09,route.point(t,-5.55)-Vector3.UP*.09,inside[j],inside[i],Color("e4a184"))
		var push_a := -route.direction(s).cross(Vector3.UP) * (0.65 + sin(i * 1.3) * 0.26)
		var push_b := -route.direction(t).cross(Vector3.UP) * (0.65 + sin(j * 1.3) * 0.26)
		var mid_a := a + push_a - Vector3.UP*(7.3 + sin(i*.42)*1.6)
		var mid_b := b + push_b - Vector3.UP*(7.3 + sin(j*.42)*1.6)
		var foot_a := Vector3(a.x,-20,a.z) + push_a*5
		var foot_b := Vector3(b.x,-20,b.z) + push_b*5
		_quad(st,a,b,mid_b,mid_a,ROCK[i%ROCK.size()])
		_quad(st,mid_a,mid_b,foot_b,foot_a,ROCK[(i+2)%ROCK.size()].darkened(.13))
		var nudge_a := push_a.normalized() * .025
		var nudge_b := push_b.normalized() * .025
		_quad(st,a+nudge_a,a.lerp(b,.07)+nudge_a,mid_a.lerp(mid_b,.05)+nudge_a,mid_a+nudge_a,Color("624761"))
		_quad(st,mid_a+nudge_a,mid_a.lerp(mid_b,.05)+nudge_a,foot_a.lerp(foot_b,.045)+nudge_a,foot_a+nudge_a,Color("694966"))
	_commit(self,st)

func _build_market() -> void:
	var town_steps := [7.0, 13.5, 19.0, 27.0, 33.0, 42.5, 49.0, 76.0, 82.0, 89.0, 97.5, 105.0, 121.0, 131.0, 143.0, 156.0, 166.0, 189.0, 196.0, 207.0, 216.0, 231.0, 255.0, 269.0, 282.0]
	for i in town_steps.size():
		var s: float = town_steps[i]
		var anchor := Node3D.new()
		add_child(anchor)
		anchor.position = route.point(s,-8.8) - Vector3.UP*.09
		anchor.look_at(anchor.position + route.direction(s),Vector3.UP)
		_stall(anchor,i)
		if i % 3 != 1:
			_building(anchor,i)
	for i in [0,3,5,8,11,15,20,23]:
		var s: float = town_steps[i] + 2.8
		var p := route.point(s,-11.5)
		_palm(p,4.0 + rng.randf()*2.1)
	_start_gate()

func _stall(parent: Node3D, index: int) -> void:
	var variant := index%FABRIC.size()
	var fabric: Color = FABRIC[variant]
	var stripe: Color = STRIPE[variant]
	var span := 4.6 + rng.randf()*.6
	block(parent,Vector3(.2,-.25,0),Vector3(5.1,.48,span+.65),Color("b77876"))
	block(parent,Vector3(.2,0,0),Vector3(5.1,.15,span+.65),Color("efbb90"))
	for z in [-span*.46,span*.46]:
		for x in [-1.8,1.85]:
			block(parent,Vector3(x,1.34,z),Vector3(.135,2.7,.14),INK)
		block(parent,Vector3(1.17,.75,z),Vector3(.53,1.1,.39),Color("935650"))
	block(parent,Vector3(1.17,.78,0),Vector3(.85,.21,span*.82),INK)
	block(parent,Vector3(1.17,.9,0),Vector3(.83,.11,span*.82),Color("e9a86f"))
	for j in 4:
		var box_z := -span*.3 + j*span*.2
		block(parent,Vector3(1.2,.99,box_z),Vector3(.54,.16,.50),Color("8c594d"))
		for k in 3:
			block(parent,Vector3(1.2,1.09,box_z+(k-1)*.135),Vector3(.105,.105,.102),FABRIC[(j+k+index)%FABRIC.size()])
	var awning := _begin()
	for row in 9:
		var z := -span/2.0 + row*span/9.0
		var edge := z + span/9.0
		var face := fabric if row%2 == 0 else stripe
		_quad(awning,Vector3(-2.1,3.07,z),Vector3(-2.1,3.07,edge),Vector3(.3,2.91,edge),Vector3(.3,2.91,z),face)
		_quad(awning,Vector3(.3,2.91,z),Vector3(.3,2.91,edge),Vector3(2.12,2.55,edge),Vector3(2.12,2.55,z),face.darkened(.09))
		_quad(awning,Vector3(2.12,2.55,z),Vector3(2.12,2.55,edge),Vector3(2.12,2.23,edge),Vector3(2.12,2.23,z),face.darkened(.18))
	_commit(parent,awning)
	for z in [-span/2.0,span/2.0]:
		_rod(parent,Vector3(-2.1,3.07,z),Vector3(.3,2.91,z),.055,INK)
		_rod(parent,Vector3(.3,2.91,z),Vector3(2.13,2.55,z),.055,INK)
	block(parent,Vector3(2.14,2.22,0),Vector3(.035,.035,span),INK)

func _rod(parent: Node3D, start: Vector3, end: Vector3, width: float, color: Color) -> void:
	var item := block(parent,(start+end)*.5,Vector3(width,width,start.distance_to(end)),color)
	var heading := (end-start).normalized()
	item.rotation.y = atan2(heading.x,heading.z)
	item.rotation.x = -asin(heading.y)

func _building(parent: Node3D, index: int) -> void:
	var sandstone := Color("eeae81") if index%2 else Color("e7a17a")
	var height := 3.6 + rng.randf()*4.1
	var x := -6.3 - rng.randf()*1.8
	block(parent,Vector3(x,height*.5-.05,1),Vector3(5.9,height,6.9),sandstone)
	block(parent,Vector3(x,height*.69,-2.46),Vector3(5.9,height*.63,.1),sandstone.darkened(.26))
	block(parent,Vector3(x,height+.03,1),Vector3(6.05,.18,7.06),INK)
	block(parent,Vector3(x,height+.16,1),Vector3(6.17,.14,7.16),Color("f6c28f"))
	block(parent,Vector3(x+2.97,height*.55,1),Vector3(.07,.075,6.9),Color("996271"))
	for z in [-1.2,.6,2.4]:
		for y in [1.6,height-.96]:
			block(parent,Vector3(x+2.96,y,z),Vector3(.075,.67,.39),INK)
			block(parent,Vector3(x+3.01,y-.33,z),Vector3(.16,.05,.57),Color("f4c394"))
	for row in 6:
		var y := .86 + row * (height-.94)/7
		for col in 6:
			var z := -2.13 + col*.96 + rng.randf_range(-.17,.17)
			if rng.randf() > .49:
				var ink := Color("a77580") if rng.randf() > .49 else Color("ffc08b")
				block(parent,Vector3(x+2.955,y,z),Vector3(.10,.023,rng.randf_range(.17,.49)),ink)
	for z in [-2.45,4.45]:
		block(parent,Vector3(x+2.96,height*.48,z),Vector3(.08,height*.96,.06),Color("9d696c"))
	if index%4 == 0:
		block(parent,Vector3(x-.88,height+1.6,1),Vector3(2.5,2.82,2.4),sandstone.darkened(.10))
		block(parent,Vector3(x-.88,height+3.0,1),Vector3(2.7,.19,2.57),INK)
		var dome := SphereMesh.new()
		dome.radius = 1.22
		dome.height = 1.67
		dome.radial_segments = 12
		dome.rings = 5
		_mesh(parent,dome,Vector3(x-.88,height+3.34,1),Color("ec984d"))

func _palm(p: Vector3, height: float) -> void:
	var offset := Vector3(.68,height,-.36)
	_rod(self,p,p+offset,.21,Color("533751"))
	var leaves := _begin()
	for i in 8:
		var angle := i * TAU/8.0
		var along := Vector3(cos(angle),0,sin(angle))
		var side := Vector3(-along.z,0,along.x)
		var base := p+offset
		var end := base+along*(1.47+rng.randf()*.7)-Vector3.UP*.54
		var middle := base+along*.9+Vector3.UP*.32
		_quad(leaves,base,middle+side*.36,end,middle-side*.36,Color("363748"))
		_quad(leaves,base+Vector3.UP*.02,middle+side*.25+Vector3.UP*.02,end+Vector3.UP*.02,middle+Vector3.UP*.06,Color("698679"))
	_commit(self,leaves)

func _start_gate() -> void:
	var at := route.point(0.0)
	var gate := Node3D.new()
	add_child(gate)
	gate.position = at
	gate.look_at(at+route.direction(0.0),Vector3.UP)
	for x in [-6.53,6.53]:
		block(gate,Vector3(x,2.75,0),Vector3(.31,5.5,.42),INK)
	block(gate,Vector3(0,5.1,0),Vector3(13.2,.36,.45),INK)
	block(gate,Vector3(0,5.03,.24),Vector3(7.50,1.23,.2),INK)
	block(gate,Vector3(0,5.03,.36),Vector3(7.32,1.07,.06),Color("cc5e59"))
	var label := Label3D.new()
	label.text = "C L I F F   M A R K E T"
	label.font_size = 78
	label.pixel_size = .007
	label.outline_size = 8
	label.outline_modulate = INK
	label.modulate = LIGHT
	label.position = Vector3(0,5.03,.41)
	gate.add_child(label)

func _build_background() -> void:
	block(self,Vector3(58,-22,44),Vector3(1400,.40,1400),Color("529294"))
	for i in 22:
		var angle := i*TAU/22.0
		var r := 112.0 + rng.randf()*84
		var p := Vector3(63.0+cos(angle)*r,-21.5,40.0+sin(angle)*r)
		_mesa(p,8.5+rng.randf()*22,13.0+rng.randf()*28,i)
	for i in 12:
		var x := 41.0 + rng.randf()*151.0
		var z := 105.0 + rng.randf()*155.0
		_mesa(Vector3(x,-22,z),4.0+rng.randf()*10,13+rng.randf()*20,i+7)
	var bridge_height := -1.0
	for i in 8:
		var x := 103.0+i*9.3
		block(self,Vector3(x,bridge_height,91),Vector3(9.4,.63,3.6),Color("a07890"))
		block(self,Vector3(x,bridge_height-10,91),Vector3(1.12,20,2.3),Color("785d86"))
		_rod(self,Vector3(x,bridge_height-5.3,91),Vector3(x+4.6,bridge_height-.4,91),.9,Color("785d86"))
	for i in 50:
		var x := rng.randf_range(-75,210)
		var z := rng.randf_range(-56,165)
		block(self,Vector3(x,-21.77,z),Vector3(rng.randf_range(1.5,11.0),.028,.10),Color("7ba8a3"))

func _mesa(base: Vector3, width: float, height: float, seed: int) -> void:
	var st := _begin()
	var bottom: Array[Vector3] = []
	var top: Array[Vector3] = []
	for i in 7:
		var angle := i*TAU/7.0
		var out := Vector3(cos(angle),0,sin(angle))
		bottom.append(base+out*width*(1+sin(i*3.1+seed)*.14))
		top.append(base+out*width*.72+Vector3.UP*(height+sin(i*1.75+seed)*1.8))
	for i in 7:
		var j := (i+1)%7
		_quad(st,bottom[i],bottom[j],top[j],top[i],Color("755f88").lightened(float((i+seed)%4)*.055))
		_quad(st,top[i],top[j],base+Vector3.UP*height,base+Vector3.UP*height,Color("c18b9a"))
	_commit(self,st)
	if seed%3 == 1:
		for i in 3:
			var rise := 3.5 + rng.randf()*8.5
			var p := base + Vector3((i-1)*2.5,height+rise/2.0,0)
			block(self,p,Vector3(1.8,rise,2.2),Color("986d87"))
			block(self,p+Vector3.UP*(rise*.53),Vector3(1.34,rise*.12,1.7),Color("d7948f"))

func _car_shell(parent: Node3D, rows: Array, shade: Color) -> void:
	var st := _begin()
	var slices := []
	for row in rows:
		slices.append([Vector3(-row[1],row[2],row[0]),Vector3(row[1],row[2],row[0]),Vector3(row[1]*.93,row[3],row[0]),Vector3(-row[1]*.93,row[3],row[0])])
	for i in range(slices.size()-1):
		var a: Array = slices[i]
		var b: Array = slices[i+1]
		for j in 4:
			var k := (j+1)%4
			var face := shade.lightened(.10) if j == 2 else shade.darkened(.26 if j == 1 else .06)
			_quad(st,a[j],b[j],b[k],a[k],face)
			_rod(parent,a[j],b[j],.040,INK)
	for i in [0,slices.size()-1]:
		var a: Array = slices[i]
		_quad(st,a[0],a[1],a[2],a[3],shade.darkened(.16))
	for a in slices:
		for j in range(1,4):
			_rod(parent,a[j],a[(j+1)%4],.037,INK)
	_commit(parent,st)

func car(id: int) -> Node3D:
	var shell := Node3D.new()
	var paint := Color(Circuit.PAINT[id])
	add_child(shell)
	var shadow := CylinderMesh.new()
	shadow.top_radius = 1
	shadow.bottom_radius = 1
	shadow.height = .013
	shadow.radial_segments = 12
	_mesh(shell,shadow,Vector3(0,.027,.08),Color("30283d")).scale = Vector3(1.29,1,2.37)
	_car_shell(shell,[[-2.03,.82,.38,.66],[-1.63,1.02,.30,.79],[.97,1.04,.30,.84],[1.84,1.01,.30,.75],[2.01,.89,.37,.62]],paint)
	_car_shell(shell,[[-.99,.85,.78,.82],[-.41,.73,.80,1.37],[.57,.71,.81,1.40],[1.10,.83,.82,.90]],Color("46566a"))
	block(shell,Vector3(0,1.406,.11),Vector3(1.34,.062,.972),paint.lightened(.07))
	for x in [-.63,.63]:
		_rod(shell,Vector3(x,1.40,.59),Vector3(x*1.23,.90,1.101),.055,paint)
		_rod(shell,Vector3(x,1.38,-.42),Vector3(x*1.24,.83,-1.0),.06,paint)
	for x in [-1.01,1.01]:
		for z in [-1.22,1.17]:
			var tire := CylinderMesh.new()
			tire.top_radius = .36
			tire.bottom_radius = .36
			tire.radial_segments = 14
			tire.height = .29
			_mesh(shell,tire,Vector3(x,.37,z),INK).rotation.z = PI/2
			var cap := CylinderMesh.new()
			cap.top_radius = .205
			cap.bottom_radius = .205
			cap.radial_segments = 12
			cap.height = .04
			_mesh(shell,cap,Vector3(x*1.154,.37,z),Color("747182")).rotation.z = PI/2
		block(shell,Vector3(x*.77,.94,1.5),Vector3(.11,.28,.12),INK)
		block(shell,Vector3(x*.60,.58,2.008),Vector3(.43,.24,.07),INK)
		block(shell,Vector3(x*.60,.596,2.053),Vector3(.35,.17,.024),Color("e5474d"))
		block(shell,Vector3(x*.73,.598,2.068),Vector3(.10,.167,.021),Color("ffb452"))
		block(shell,Vector3(x*.67,.593,-2.032),Vector3(.33,.15,.06),LIGHT)
		block(shell,Vector3(x*1.014,.63,-.1),Vector3(.024,.16,.74),Color("373445"))
	block(shell,Vector3(0,1.08,1.53),Vector3(1.92,.083,.38),INK)
	block(shell,Vector3(0,1.125,1.54),Vector3(1.89,.043,.33),paint)
	block(shell,Vector3(0,.38,2.035),Vector3(1.73,.11,.19),INK)
	block(shell,Vector3(0,.55,2.051),Vector3(.39,.125,.032),Color("f5d59e"))
	for x in [-.2,.2]:
		_rod(shell,Vector3(x,.91,1.106),Vector3(-x,1.39,.585),.034,INK)
	_batch_props(shell)
	return shell

func puff(parent: Node3D, size: float) -> MeshInstance3D:
	var cloud := SphereMesh.new()
	cloud.radius = size
	cloud.height = size*2.0
	cloud.radial_segments = 8
	cloud.rings = 4
	return _mesh(parent,cloud,Vector3.ZERO,Color("f8d9b5"))

func _batch_props(root: Node3D) -> void:
	var st := _begin()
	var to_remove: Array[MeshInstance3D] = []
	var world_to_local := root.global_transform.affine_inverse()
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var item := child as MeshInstance3D
		var mat := item.material_override as StandardMaterial3D
		if mat == null or mat.vertex_color_use_as_albedo:
			continue
		var pose := world_to_local * item.global_transform
		for v in item.mesh.get_faces():
			st.set_color(mat.albedo_color)
			st.add_vertex(pose * v)
		to_remove.append(item)
	for item in to_remove:
		item.free()
	if not to_remove.is_empty():
		_commit(root,st)
