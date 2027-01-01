@tool
extends Node3D

# Bake the static illustration into two indexed surfaces, in metres.

const WOOD = "965139"
const OAK = "d28a53"
const DARK = "472d32"
const INK = "243341"
const BRASS = "eba855"
const IVORY = "ffdfac"
const PINE = "226163"
const RED = "bd4938"
const COLORS = [RED, "f2b447", "417c80", IVORY, "594461"]
var vertices := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var rng := RandomNumberGenerator.new()
var unit_box := BoxMesh.new()
var frame := Transform3D.IDENTITY
var shadows := []

# First index of each named part of the opaque surface. The test scene
# builds a picking mesh on demand, leaving the normal draw batches intact.
var parts := {}
var model: MeshInstance3D

func mark(label: String) -> void:
	parts[indices.size()] = label

func picking_mesh() -> TriangleMesh:
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, model.mesh.surface_get_arrays(0))
	return surface.generate_triangle_mesh()

func part_at(face: int) -> String:
	var label := ""
	for first in parts:
		if first > face * 3:
			break
		label = parts[first]
	return label

func _ready():
	rng.seed = 731
	unit_box.size = Vector3.ONE
	mark("Sky")
	landscape()
	mark("Floor")
	shell()
	mark("Rug")
	rug()
	mark("Sofa")
	sofa()
	mark("Coffee table")
	table()
	mark("Record cabinet")
	console()
	mark("Lamp")
	lamp(Vector3(-2.34,0,-2.12))
	mark("Plant")
	plant(Vector3(2.36,0,-2.23),1.1)
	monstera()
	back_wall()
	var mesh := ArrayMesh.new()
	flush(mesh, false)
	for s in shadows:
		ellipse(s[0],s[1])
	flush(mesh, true)
	model = MeshInstance3D.new()
	model.mesh = mesh
	add_child(model)

func flush(mesh, alpha):
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_set_material(mesh.get_surface_count()-1,mat)
	vertices = PackedVector3Array()
	indices = PackedInt32Array()
	colors = PackedColorArray()

func shade(p, n, col):
	var light = 0.76 + 0.18*n.y + 0.12*n.x - 0.13*n.z
	light *= 0.72 + 0.28*smoothstep(-0.12,0.38,p.y)
	light *= 1.0 - 0.18*smoothstep(2.25,3.0,p.y)
	var warmth = maxf(0,1.0-p.distance_to(Vector3(-2.34,1.6,-2.12))/1.65)
	return col * Color(light+warmth*0.6,light+warmth*0.35,light+warmth*0.12)

func shape(m,p,size,c,rot=Vector3.ZERO,flat=false):
	var t = frame * Transform3D(Basis.from_euler(rot),p)
	var a = m.get_mesh_arrays()
	var offset = vertices.size()
	var col = Color(c)
	for i in a[Mesh.ARRAY_INDEX]:
		indices.append(i+offset)
	for i in a[0].size():
		var point = t*(a[0][i]*size)
		vertices.append(point)
		colors.append(col if flat else shade(point,t.basis*a[1][i],col))

func box(p,size,c,r=Vector3.ZERO,flat=false):
	shape(unit_box,p,size,c,r,flat)

func tube(p,r,h,c,top=1.0,rot=Vector3.ZERO,flat=false,sides=18):
	var m = CylinderMesh.new()
	m.radial_segments = sides
	m.rings = 0
	m.top_radius = top
	m.bottom_radius = 1
	m.height = 1
	shape(m,p,Vector3(r,h,r),c,rot,flat)

func oval(p,size,c,rot=Vector3.ZERO,flat=false):
	var m = SphereMesh.new()
	m.radial_segments = 14
	m.rings = 7
	shape(m,p,size,c,rot,flat)

func tri(a,b,c,ca,cb,cc):
	var k = vertices.size()
	vertices.append_array([frame*a,frame*b,frame*c])
	indices.append_array([k,k+1,k+2])
	colors.append_array([Color(ca),Color(cb),Color(cc)])

func shadow(p,x,z):
	shadows.append([frame*p, Vector3(x,0,z)])

func ellipse(p,size):
	for i in 32:
		var a = p + size*Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32)
		var b = p + size*Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/32)
		tri(p,a,b,"200f22ab","200f2200","200f2200")

func landscape():
	oval(Vector3.ZERO,Vector3(204,204,204),"ffbd8a",Vector3.ZERO,true)
	var a = Vector3(-72,-6,-52)
	var b = Vector3(72,-6,-52)
	var c = Vector3(72,39,-52)
	var d = Vector3(-72,39,-52)
	tri(a,b,c,"ffbc77","ffbc77","6275ae")
	tri(c,d,a,"6275ae","6275ae","ffbc77")
	mark("Sun")
	tube(Vector3(7,4,-44),3.1,0.1,"fff2bc",1,Vector3(PI/2,0,0),true,64)
	mark("Clouds")
	for i in 23:
		oval(Vector3(rng.randf_range(-38,38),rng.randf_range(5,16),-42),Vector3(rng.randf_range(3,15),0.35,0.5),"ffd397",Vector3.ZERO,true)
	mark("Lake")
	box(Vector3(0,-0.65,-26),Vector3(110,0.1,50),"65a3ac",Vector3.ZERO,true)
	mark("Mountains")
	for layer in 3:
		var z = [-36,-26,-17][layer]
		var tint = ["a47887","645a7a","344964"][layer]
		for i in range(-6,7):
			var x = i*6 + rng.randf_range(-2,2)
			var y = rng.randf_range(3,10) - layer*2.9
			if abs(x-5)<6: y -= 5
			var peak = Vector3(x,y,z)
			var l = Vector3(x-7,-1.65,z)
			var r = Vector3(x+7,-1.65,z)
			var foot = Vector3(x+2,-1.65,z+0.8)
			tri(l,peak,foot,tint,tint,tint)
			var lit = ["ec9a87","ae7581","58627d"][layer]
			tri(foot,peak,r,lit,lit,lit)
			if layer == 0 and y>4:
				tri(peak,peak.lerp(l,0.24),peak.lerp(foot,0.34),"ffe7cb","efb8ae","efb8ae")
				tri(peak,peak.lerp(foot,0.34),peak.lerp(r,0.27),"fff3d5","fff3d5","fff3d5")
	mark("Lake reflections")
	for i in 115:
		var z = rng.randf_range(-16,-4)
		box(Vector3(rng.randf_range(-12,12),-0.59,z),Vector3(rng.randf_range(0.3,3),0.007,0.065),"94c5bb",Vector3.ZERO,true)
		box(Vector3(-z*0.16+rng.randf_range(-0.65,0.65),-0.58,z),Vector3(rng.randf_range(0.2,1),0.008,0.09),"ffe0a0",Vector3.ZERO,true)
	mark("Pines")
	for i in 40:
		var x = rng.randf_range(-11,11)
		var z = rng.randf_range(-11,-4.5)
		var h = rng.randf_range(2,6) if abs(x)>3.1 else rng.randf_range(1,2.1)
		for j in 3:
			tube(Vector3(x,-1.8+h*(0.42+j*0.2),z),h*(0.22-j*0.04),h*0.58,["173844","214855","29605d"][j],0,Vector3.ZERO,true,7)

func shell():
	box(Vector3(0,-0.1,0),Vector3(6.2,0.18,6.2),DARK)
	for i in 30:
		var x = -2.9+i*0.2
		var split = rng.randf_range(-2,2)
		for span in [[-3,split],[split,3]]:
			box(Vector3(x,-0.04,(span[0]+span[1])/2.0),Vector3(0.197,0.08,span[1]-span[0]-0.004),["bd7650","ca8353","d18c60","ce8157"][rng.randi()%4])
	mark("Ceiling")
	box(Vector3(0,3.1,0),Vector3(6.2,0.2,6.2),"dfb685")
	mark("Walls and trim")
	box(Vector3(0,1.5,3.08),Vector3(6,3,0.16),"437271")
	for s in [-1,1]:
		box(Vector3(3.08*s,1.5,0),Vector3(0.16,3,6.2),"477b78")
		box(Vector3(s*2.5,1.5,-3.08),Vector3(1,3,0.16),PINE)
		for i in 25:
			box(Vector3(s*2.994,1.5,i*0.25-3),Vector3(0.013,3,0.012),"345e5e")
		for y in [0.09,2.91]:
			box(Vector3(s*2.967,y,0),Vector3(0.07,0.18,6),WOOD)
			box(Vector3(0,y,2.966*s),Vector3(6,0.18,0.07),WOOD)
		for z in [-2.92,2.92]:
			box(Vector3(2.92*s,1.5,z),Vector3(0.16,3,0.16),WOOD)
	mark("Rafters")
	for i in 5:
		box(Vector3(0,2.91,-2.4+1.2*i),Vector3(6,0.19,0.14),WOOD)
	mark("Window")
	box(Vector3(0,0.36,-3.08),Vector3(4,0.72,0.16),PINE)
	box(Vector3(0,2.83,-3.08),Vector3(4,0.34,0.16),PINE)
	for x in [-2,2]:
		box(Vector3(x,1.69,-3),Vector3(0.14,2.1,0.33),OAK)
	for x in [-1.22,1.22]:
		box(Vector3(x,1.69,-3.06),Vector3(0.067,2,0.13),WOOD)
	box(Vector3(0,2.28,-3.06),Vector3(4,0.055,0.13),WOOD)
	box(Vector3(0,2.66,-3),Vector3(4.3,0.13,0.33),WOOD)
	box(Vector3(0,0.72,-2.94),Vector3(4.3,0.105,0.52),OAK)
	mark("Curtains")
	for s in [-1,1]:
		for i in 8:
			tube(Vector3(s*(1.75+i*0.083),1.52,-2.77+(i%2)*0.04),0.083,2.52,["da7142","f69250"][i%2],0.73,Vector3.ZERO,false,10)
	tube(Vector3(0,2.8,-2.75),0.033,5.1,BRASS,1,Vector3(0,0,PI/2))

func rug():
	box(Vector3(0,0.011,-0.32),Vector3(3.46,0.02,3.46),"163745",Vector3.ZERO,true)
	for s in [-1,1]:
		for i in 44:
			box(Vector3(-1.68+i*0.078,0.009,-0.32+s*1.76),Vector3(0.042,0.012,0.09),IVORY)
		for d in [1.43,1.57,1.65]:
			box(Vector3(0,0.022,-0.32+s*d),Vector3(3.36,0.001,0.024),"eca668",Vector3.ZERO,true)
		for i in 13:
			box(Vector3(i*0.24-1.44,0.024,-0.32+s*1.23),Vector3(0.135,0.002,0.135),RED if i%2 else IVORY,Vector3(0,PI/4,0),true)
	for x in [-1.12,0,1.12]:
		for i in 5:
			var w = 0.77-i*0.146
			box(Vector3(x,0.023+0.001*i,-0.32),Vector3(w,0.001,w),[IVORY,RED,INK,"e59546",PINE][i],Vector3(0,PI/4,0),true)

func sofa():
	shadow(Vector3(-2,0.03,-0.4),1.35,1.95)
	for x in [-2.64,-1.86]:
		for z in [-1.44,0.64]:
			tube(Vector3(x,0.1,z),0.05,0.2,WOOD,1.35)
	box(Vector3(-2.27,0.26,-0.4),Vector3(1.14,0.23,2.53),"a33924")
	box(Vector3(-2.72,0.65,-0.4),Vector3(0.23,0.8,2.53),RED)
	for z in [-1.56,0.76]:
		box(Vector3(-2.24,0.56,z),Vector3(1.17,0.45,0.22),"db552f")
	for z in [-0.94,0.14]:
		box(Vector3(-2.16,0.46,z),Vector3(0.97,0.21,1.056),"f5793b")
		box(Vector3(-2.51,0.82,z),Vector3(0.27,0.62,1.056),"ee6730",Vector3(0,0,0.16))
	mark("Cushions")
	for s in [-1,1]:
		var p = Vector3(-2.21,0.83,-0.4+s*0.75)
		var rot = Vector3(0.22*s,0.23*s,0.35)
		box(p,Vector3(0.21,0.5,0.5),IVORY if s<0 else "2a9390",rot)
		box(p+Basis.from_euler(rot)*Vector3(0.108,0,0),Vector3(0.012,0.25,0.25),BRASS,rot+Vector3(PI/4,0,0))

func table():
	var p = Vector3(-0.43,0,-0.64)
	shadow(p+Vector3(0,0.032,0),1.14,0.91)
	for i in 3:
		var ang = i*TAU/3
		tube(p+Vector3(0,0.22,0.38).rotated(Vector3.UP,ang),0.041,0.44,WOOD,1.5,Vector3(-0.28,ang,0))
	tube(p+Vector3(0,0.46,0),0.64,0.081,WOOD,1.04,Vector3.ZERO,false,48)
	tube(p+Vector3(0,0.506,0),0.666,0.017,OAK,1,Vector3.ZERO,false,48)
	mark("Books")
	for i in 2:
		var b = p+Vector3(-0.18,0.55+i*0.071,-0.08)
		var rot = Vector3(0,0.24-i*0.46,0)
		box(b,Vector3(0.32,0.07,0.39),[PINE,RED][i],rot)
		box(b+Basis.from_euler(rot)*Vector3(0.008,0,0),Vector3(0.313,0.049,0.384),IVORY,rot)
	box(p+Vector3(-0.18,0.657,-0.08),Vector3(0.19,0.004,0.06),BRASS,Vector3(0,-0.22,0))
	shadow(p+Vector3(-0.18,0.516,-0.08),0.4,0.39)

func console():
	frame = Transform3D(Basis(Vector3.UP,-1.23),Vector3(2,0,-0.72))
	shadow(Vector3(0,0.031,0),1.6,0.84)
	for x in [-0.88,0.88]:
		for z in [-0.25,0.25]:
			tube(Vector3(x,0.12,z),0.038,0.24,DARK,1.6)
	box(Vector3(0,0.51,0),Vector3(2.1,0.58,0.67),DARK)
	for y in [0.23,0.8]:
		box(Vector3(0,y,0),Vector3(2.21,0.08,0.78),OAK)
	for x in [-1.02,-0.34,0.34,1.02]:
		box(Vector3(x,0.51,0),Vector3(0.06,0.53,0.75),WOOD)
	for s in [-1,1]:
		mark("Cabinet door")
		box(Vector3(s*0.68,0.51,0.34),Vector3(0.61,0.48,0.052),WOOD)
		tube(Vector3(s*0.46,0.53,0.397),0.028,0.06,BRASS,1,Vector3(PI/2,0,0))
		mark("Speaker")
		box(Vector3(s*0.79,1.09,-0.02),Vector3(0.35,0.5,0.36),WOOD)
		box(Vector3(s*0.79,1.09,0.16),Vector3(0.31,0.46,0.02),INK)
		for y in [0.999,1.225]:
			var r = 0.13 if y<1 else 0.066
			for i in 3:
				tube(Vector3(s*0.79,y,0.18+i*0.012),r*[1,0.86,0.4][i],0.015,[BRASS,"141528","526174"][i],1,Vector3(PI/2,0,0))
	mark("Records")
	for i in 12:
		box(Vector3(-0.27+i*0.045,0.47,0.18),Vector3(0.041,rng.randf_range(0.32,0.4),0.35),COLORS[rng.randi()%5])
	mark("Turntable")
	box(Vector3(0,0.895,0),Vector3(0.8,0.11,0.58),IVORY)
	for i in 4:
		tube(Vector3(-0.07,0.96+i*0.009,0),[0.255,0.223,0.215,0.091][i],0.011,[INK,"424154",INK,RED][i],1,Vector3.ZERO,false,40)
	tube(Vector3(0.29,0.999,-0.17),0.048,0.1,INK)
	box(Vector3(0.221,1.052,-0.018),Vector3(0.023,0.026,0.35),BRASS,Vector3(0,-0.43,0))
	frame = Transform3D.IDENTITY

func lamp(p):
	shadow(p+Vector3(0,0.005,0),0.58,0.47)
	tube(p+Vector3(0,0.036,0),0.26,0.072,DARK)
	tube(p+Vector3(0,0.82,0),0.027,1.64,BRASS)
	tube(p+Vector3(0,1.61,0),0.38,0.47,"ffdf88",0.68,Vector3.ZERO,true,32)
	for i in 2:
		tube(p+Vector3(0,1.38+i*0.46,0),0.383-i*0.12,0.023,"ffb547",1,Vector3.ZERO,true,32)

func plant(p,k):
	frame = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*k),p)
	shadow(Vector3(0,0.004,0),0.51,0.47)
	tube(Vector3(0,0.225,0),0.18,0.45,IVORY,1.4)
	tube(Vector3(0,0.42,0),0.26,0.065,"d87a43")
	tube(Vector3(0,0.455,0),0.23,0.01,DARK)
	for i in 17:
		var a = i*2.4
		var h = 0.37+i*0.047
		var rot = Vector3(1.02-i*0.048,a,0)
		var dir = Basis.from_euler(rot)*Vector3.UP
		tube(Vector3(0,0.45,0)+dir*h*0.42,0.012,h*0.84,"518056",1,rot,false,6)
		oval(Vector3(0,0.45,0)+dir*h,Vector3(0.21,h*0.84,0.079),["539556","8db748","338268"][i%3],rot)
	frame = Transform3D.IDENTITY

func monstera():
	mark("Monstera")
	frame = Transform3D(Basis.IDENTITY, Vector3(0.54,0.7725,-2.884))
	shadow(Vector3(0,0.002,0),0.22,0.175)
	tube(Vector3(0,0.012,0),0.133,0.024,"bd5836",1.04)
	tube(Vector3(0,0.119,0),0.094,0.19,"ef8850",1.32)
	tube(Vector3(0,0.195,0),0.131,0.038,"ffae68")
	tube(Vector3(0,0.215,0),0.119,0.006,DARK)
	var pot := frame
	var stems := [Vector3(-0.035,0.66,-0.05),Vector3(0.14,0.54,0),
		Vector3(-0.18,0.48,0.025),Vector3(0.055,0.425,0.11),Vector3(-0.09,0.35,0.09)]
	for i in stems.size():
		var root := Vector3(0,0.21,0)
		var stem: Vector3 = stems[i]-root
		frame = pot*Transform3D(Basis(Quaternion(Vector3.UP,stem.normalized())),root+stem/2)
		tube(Vector3.ZERO,0.007,stem.length(), "568948",0.7,Vector3.ZERO,false,7)
		var tilt: float = [-0.35,0.92,-1.1,0.52,-0.8][i]
		var size: float = [0.24,0.26,0.25,0.235,0.18][i]
		var rotation := Basis.from_euler(Vector3(-0.42,-0.24*signf(tilt),tilt))
		frame = pot*Transform3D(rotation.scaled(Vector3.ONE*size),stems[i])
		monstera_leaf(i)
	frame = Transform3D.IDENTITY

func monstera_leaf(index: int):
	# Fold two lobed halves around a raised central vein.
	var edge := [Vector2(0,0),Vector2(0.17,-0.19),Vector2(0.39,-0.13),
		Vector2(0.53,0.08),Vector2(0.16,0.26),Vector2(0.54,0.17),
		Vector2(0.52,0.39),Vector2(0.12,0.51),Vector2(0.49,0.47),
		Vector2(0.37,0.68),Vector2(0.11,0.71),Vector2(0.31,0.76),Vector2(0,1)]
	for side in [-1,1]:
		var color := Color(["449952","31794d","247054","40964c","237553"][index])
		if side == -1:
			color = color.lightened(0.13)
		var last := Vector3.ZERO
		var spine := Vector3.ZERO
		for i in range(1,edge.size()):
			var v: Vector2 = edge[i]
			var tip := Vector3(side*v.x,-v.y,-0.23*v.x)
			var middle := Vector3(0,-maxf(0,(i-2)/10.0),0)
			tri(last,tip,middle,color,color,color.lightened(0.09))
			if middle != spine:
				tri(last,middle,spine,color,color.lightened(0.09),color.lightened(0.09))
			last = tip
			spine = middle
	tube(Vector3(0,-0.44,0),0.009,0.89,"aac960",1,Vector3.ZERO,true,6)

func wall_clock():
	mark("Wall clock")
	frame = Transform3D(Basis(Vector3.UP,PI/2),Vector3(-2.96,1.97,-0.40))
	var front := Vector3(PI/2,0,0)
	tube(Vector3.ZERO,0.635,0.10,WOOD,1,front,false,64)
	tube(Vector3(0,0,0.054),0.606,0.025,BRASS,1,front,true,64)
	tube(Vector3(0,0,0.069),0.574,0.015,INK,1,front,true,64)
	tube(Vector3(0,0,0.08),0.55,0.012,"ffe8bc",1,front,true,64)
	for i in 60:
		var angle := -i*TAU/60
		var major := i%5==0
		var radius := 0.465 if major else 0.495
		var size := Vector3(0.038,0.10,0.009) if major else Vector3(0.011,0.04,0.009)
		box(Vector3(0,radius,0.09).rotated(Vector3.BACK,angle),size,INK,Vector3(0,0,angle),true)
	for hand in [Vector3(55,0.29,0.05),Vector3(-60,0.415,0.032),Vector3(-158,0.46,0.014)]:
		var angle := deg_to_rad(hand.x)
		var second: bool = hand.z<0.02
		var center := Vector3(0,(hand.y-0.08)/2,0.116 if second else 0.103)
		box(center.rotated(Vector3.BACK,angle),Vector3(hand.z,hand.y+0.08,0.01),
			RED if second else INK,Vector3(0,0,angle),true)
	tube(Vector3(0,0,0.13),0.046,0.02,BRASS,1,front,true)
	frame = Transform3D.IDENTITY

func back_wall():
	wall_clock()
	mark("Wall art")
	frame = Transform3D(Basis(Vector3.UP,-PI/2),Vector3(2.95,1.97,-0.44))
	for i in [-1,1]:
		box(Vector3(i*0.49,0,0),Vector3(0.84,1.09,0.075),DARK)
		box(Vector3(i*0.49,0,0.04),Vector3(0.77,1.02,0.02),IVORY)
		box(Vector3(i*0.49,0,0.055),Vector3(0.64,0.89,0.014),PINE if i<0 else RED)
		tube(Vector3(i*0.49,0.12,0.07),0.21,0.012,BRASS,1,Vector3(PI/2,0,0))
		for j in 4:
			box(Vector3(i*0.49,-0.13-j*0.065,0.074),Vector3(0.49,0.025,0.01),IVORY)
	frame = Transform3D.IDENTITY
	mark("Bookshelves")
	for x in [-1.72,1.72]:
		for dx in [-0.66,0.66]:
			box(Vector3(x+dx,1.16,2.68),Vector3(0.075,2.32,0.48),WOOD)
		for i in 5:
			box(Vector3(x,0.22+i*0.52,2.68),Vector3(1.4,0.055,0.5),OAK)
			for j in 9:
				var h = rng.randf_range(0.23,0.43)
				box(Vector3(x-0.55+j*0.119,h/2+0.25+i*0.52,2.64),Vector3(0.11,h,0.32),COLORS[rng.randi()%5])
	mark("Door")
	box(Vector3(0,1.1,2.95),Vector3(1.34,2.2,0.1),DARK)
	box(Vector3(0,1.06,2.88),Vector3(1.2,2.12,0.055),WOOD)
	for y in [0.55,1.57]:
		box(Vector3(0,y,2.84),Vector3(0.98,0.84,0.05),OAK)
	oval(Vector3(-0.47,1,2.76),Vector3(0.105,0.105,0.15),BRASS)

# The decorative mesh has no physics bodies. Reserve standing space around
# the same furniture footprints, in cabin-local floor coordinates.
func can_stand(point: Vector3) -> bool:
	var p := Vector2(point.x, point.z)
	const CLEARANCE := 0.32
	if absf(p.x) > 2.6 or p.y < -2.35 or p.y > 2.08:
		return false
	if Rect2(-2.86, -1.67, 1.21, 2.54).grow(CLEARANCE).has_point(p):
		return false
	if p.distance_to(Vector2(-0.43, -0.64)) < 0.67 + CLEARANCE:
		return false
	if p.distance_to(Vector2(-2.34, -2.12)) < 0.38 + CLEARANCE:
		return false
	if p.distance_to(Vector2(2.36, -2.23)) < 0.62 + CLEARANCE:
		return false
	var local := (p - Vector2(2, -0.72)).rotated(-1.23)
	return not Rect2(-1.11, -0.39, 2.22, 0.78).grow(CLEARANCE).has_point(local)
