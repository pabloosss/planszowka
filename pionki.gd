extends Node3D

const SKIN = "ffbd78"
const HAIR = "502d21"
const DARK = "252331"
const PAPER = "fff4dd"
const GOLD = "ffb411"
const COLORS = ["334fdb","ed493b","009c82"]
var players: Array[Node3D] = []
var camera: Camera3D

func part(parent, mesh, pos, color, angle=0.0):
	var item = MeshInstance3D.new()
	item.mesh = mesh
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	item.material_override = mat
	parent.add_child(item)
	item.position = pos
	item.rotation_degrees.z = angle
	return item

func box(parent, pos, size, color, angle=0.0):
	var mesh = BoxMesh.new()
	mesh.size = size
	return part(parent, mesh, pos, color, angle)

func disc(parent, y, radius, height, color):
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 8
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	return part(parent, mesh, Vector3(0,y,0),color)

func pawn(index):
	var p = Node3D.new()
	add_child(p)
	players.append(p)
	p.position.x = (index-1)*2.1
	var c = Color(COLORS[index])
	disc(p,0.09,0.89,0.18,c.darkened(0.23))
	disc(p,0.19,0.88,0.035,c.lightened(0.34))
	disc(p,0.22,0.85,0.04,c)
	for side in [-1,1]:
		box(p,Vector3(side*0.19,0.33,0.05),Vector3(0.31,0.18,0.44),DARK)
		box(p,Vector3(side*0.19,0.51,0),Vector3(0.3,0.25,0.33),c if index==2 else DARK)
		box(p,Vector3(side*0.42,0.85,0),Vector3(0.22,0.39,0.29),PAPER if index==2 else c,side*19)
		box(p,Vector3(side*0.49,0.67,0.1),Vector3.ONE*0.23,SKIN,side*10)
	box(p,Vector3(0,0.85,0),Vector3(0.68,0.56,0.44),c)
	box(p,Vector3(0,1.02,0.224),Vector3(0.23,0.23,0.025),PAPER)
	var face = disc(p,1.52,0.63,0.8,SKIN)
	face.rotation_degrees.y = 22.5
	face.scale.z = 0.83
	for side in [-1,1]:
		box(p,Vector3(side*0.18,1.48,0.486),Vector3(0.075,0.19,0.03),DARK)
		box(p,Vector3(side*0.55,1.71,-0.05),Vector3(0.17,0.36,0.54),HAIR)
	disc(p,1.9,0.66,0.26,HAIR)
	match index:
		0:
			disc(p,2.04,0.64,0.24,c)
			box(p,Vector3(0,2.19,0),Vector3(1.43,0.09,1.37),c)
			box(p,Vector3(-0.54,2.04,0.7),Vector3(0.04,0.39,0.04),GOLD)
			box(p,Vector3(-0.54,1.82,0.7),Vector3(0.11,0.15,0.09),GOLD)
			box(p,Vector3(-0.38,0.84,0.31),Vector3(0.4,0.52,0.14),"aa3821",-10)
			box(p,Vector3(-0.38,0.84,0.39),Vector3(0.32,0.44,0.03),PAPER,-10)
		1:
			box(p,Vector3(0,2.02,0.22),Vector3(1.1,0.36,0.66),HAIR,16)
			box(p,Vector3(-0.51,0.55,0.3),Vector3(0.12,0.22,0.09),"63381e")
			box(p,Vector3(-0.51,0.45,0.34),Vector3(0.52,0.35,0.23),"894621")
			box(p,Vector3(-0.51,0.5,0.46),Vector3(0.09,0.08,0.03),GOLD)
		2:
			disc(p,1.99,0.74,0.12,GOLD)
			disc(p,2.15,0.62,0.28,GOLD)
			box(p,Vector3(0,2.27,0),Vector3(0.16,0.17,1.08),GOLD)
			box(p,Vector3(0,0.86,0.24),Vector3(0.34,0.18,0.05),c.darkened(0.16))
			var tool = Node3D.new()
			p.add_child(tool)
			tool.position = Vector3(0.56,0.71,0.26)
			tool.rotation_degrees.z = -23
			box(tool,Vector3(0,0.15,0),Vector3(0.1,0.62,0.08),"a7bacc")
			box(tool,Vector3(0,0.43,0),Vector3(0.31,0.09,0.08),"a7bacc")
			for s in [-1,1]:
				box(tool,Vector3(0.12*s,0.52,0),Vector3(0.075,0.18,0.08),"a7bacc")

func _ready():
	for i in 3:
		box(self,Vector3((i-1)*2.1,-0.1,0),Vector3(2.04,0.2,2.04),PAPER)
		pawn(i)
	box(self,Vector3(0,-0.26,0),Vector3(80,0.1,80),"83bc57")
	var sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-48,32,0)
	sun.shadow_enabled = true
	var world = Environment.new()
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color.WHITE
	world.ambient_light_energy = 0.62
	camera = Camera3D.new()
	add_child(camera)
	camera.environment = world
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(3,6,12)
	camera.look_at(Vector3(0,1,0))
	get_viewport().size_changed.connect(fit)
	fit()

func fit():
	var size = get_viewport().get_visible_rect().size
	camera.size = max(4.4,7.6*size.y/size.x)

func _input(event):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn(event.relative.x)
	elif event is InputEventScreenDrag:
		turn(event.relative.x)

func turn(distance):
	for p in players:
		p.rotate_y(distance*0.012)
