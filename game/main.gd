extends Node3D
const CARS := ["sedan","taxi","police-car","hatchback","suv","pickup-truck","sports-car","race-car","rally-car","delivery-van","box-truck","city-bus"]
const PEOPLE := ["man-average", "woman-average", "man-athletic", "woman-athletic", "man-slim", "woman-slim", "man-heavy", "woman-heavy", "man-tall", "woman-tall", "man-short", "woman-short"]
const ANIMS := ["a1-locomotion", "a3-gestures", "a4-jumps-climbing", "a5-sitting-lying", "a6-actions", "a7-unarmed-combat", "a9-sports-fitness", "a10-dance-emotions", "a11-action-death"]
const LOOPS := ["Walk", "Run", "Sprint", "Limp Walk", "Injured Idle", "Fight Idle", "Scared", "Hands Up"]
# material colours from make_models.py, and what each is made of
const TEXTURED := {"b07a4a":"wood", "a8503c":"brick", "b8664a":"brick", "7a4a6a":"brick", "9a4534":"brick", "e8dfcc":"stucco", "e6e0d0":"stucco", "d8d2c4":"stucco", "8c867c":"stucco", "6a6662":"stucco", "7c4638":"shingle", "4a5560":"shingle", "9a4a38":"shingle", "2f5f8a":"metal", "a8442f":"metal", "3f6f4a":"metal"}
const SIGNS := [["SUNNY MART", Vector3(22, 3.7, -19.72), 0.0, 96], ["CORNER MARKET", Vector3(-20, 3.7, 8.72), PI, 80], ["SHOP 24/7", Vector3(-24, 3.3, -23.72), 0.0, 72], ["GAS & GO", Vector3(-20, 4.5, -11.42), 0.0, 68], ["CARGOLINE", Vector3(-19.66, 1.8, 27), PI / 2, 128], ["BLKU 2045", Vector3(-28, 2.3, 23.34), PI, 44], ["BLKU 7710", Vector3(-24.6, 2.3, 23.34), PI, 44], ["BLKU 9302", Vector3(-21.2, 2.3, 23.34), PI, 44]]
# mass kg, acceleration m/s2, top speed m/s, durability
const STATS := {"sedan":[1450,5.5,30,100], "taxi":[1500,5.2,29,110], "police-car":[1700,7.0,38,150], "hatchback":[1150,5.0,27,80], "suv":[2200,4.8,29,160], "pickup-truck":[2300,4.5,27,170], "sports-car":[1300,9.0,46,80], "race-car":[900,11.0,52,60], "rally-car":[1250,8.5,42,130], "delivery-van":[2600,3.8,25,150], "box-truck":[6000,2.8,21,260], "city-bus":[11000,2.2,18,320]}
# name, damage, seconds between shots, pellets, spread, range
const GUNS := [["fists"], ["pistol", 12.0, 0.35, 1, 0.01, 30.0], ["smg", 7.0, 0.09, 1, 0.05, 28.0], ["shotgun", 7.0, 0.9, 7, 0.1, 16.0], ["rocket", 200.0, 1.6, 1, 0.0, 40.0]]
const SPAWN := Vector3(10.5, 0, 5)

class Car:
	var b: VehicleBody3D
	var mesh: MeshInstance3D
	var xf: Transform3D
	var lane := Vector3.ZERO
	var dir := Vector3.ZERO
	var driver := false
	var prev := Vector3.ZERO
	var wait := 0.0
	var kind := ""
	var hp := 100.0
	var engine := 100.0
	var accel := 5.0
	var top := 30.0
	var flat := [false, false, false, false]
	var wheels := []
	var lights := {"HeadlightL": [], "HeadlightR": [], "TaillightL": [], "TaillightR": []}
	var beams := []
	var route: Curve3D
	var entry := 0
	var stop_at := 0.0
	var traffic := false
	var think := 0.0
	var allowed := 99.0
	var along := 0.0
	var key := 0
	var admitted := false
	var inside := 0.0
	var blocker
	var patience := 4.0
	var alert := 0.0
	var dodges := false
	var half := 2.4
	var model: Node3D
	var data := []
	var flames := []
	var orig := []
	var smoke: CPUParticles3D
	var state := "drive"
	var stuck := 0.0
	var back := 0.0
	var detour := Vector3.ZERO
	var detour_t := 0.0
	var fire := -1.0
	var dead := false
	var cool := 0.0

class Person:
	var b: CharacterBody3D
	var model: Node3D
	var anim: AnimationPlayer
	var fight := false
	var hp := 3
	var busy := 0.0
	var vy := 0.0
	var rig: Skeleton3D
	var cool := 0.0

var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var beam := SpotLight3D.new()
var night := false
var sprint := false
var clock := 0.0
var dents := []
var conflicts := {}
var hazards := []
var drift_id := -1
var beam_paint: StandardMaterial3D
var flash := OmniLight3D.new()
var night_nodes := []
var glass := []
var weapon := 0
var fire_id := -1
var fx_meshes := {}
var cooldown := 0.0
var holders := []
var shake := 0.0
var note := ""
var note_time := 0.0
var shot_sound: AudioStreamWAV
var boom_sound: AudioStreamWAV
var ui := Control.new()
var menu := ScrollContainer.new()
var menu_button := Button.new()
var marker := MeshInstance3D.new()
var cars: Array[Car] = []
var npcs: Array[Person] = []
var hero: Person
var car: Car
var hero_index := 0
var library := AnimationLibrary.new()
var library_ready := false
var preview := -1
var fixed_idle := {}
var health := 100.0
var money := 0
var yaw := 0.6
var zoom := 1.0
var spot := 0
var spots := [Vector3(18,0,8), Vector3(-20,0,-12), Vector3(-20,0,7), Vector3(22,0,-17)]
var fingers := {}
var stick_id := -1
var stick_from := Vector2.ZERO
var stick := Vector2.ZERO

func _ready() -> void:
	var map: Node3D = load("res://map.glb").instantiate()
	add_child(map)
	_toon(map)
	_texture_buildings(map)
	_loosen(map)
	_breakables(map)
	for i in range(1, GUNS.size()):
		var holder := Node3D.new()
		add_child(holder)
		map.find_child("gun-" + GUNS[i][0], true, false).reparent(holder)
		holder.visible = false
		holders.append(holder)
	shot_sound = _noise(0.18, 0.55)
	boom_sound = _noise(1.8, 0.07)
	for b in map.find_child("floor*", true, false).find_children("*", "StaticBody3D", true, false):
		b.collision_layer = 2
	beam.spot_range = 22.0
	beam.spot_angle = 35.0
	beam.light_energy = 6.0
	beam.visible = false
	add_child(beam)
	flash.light_color = Color("ff9a30")
	flash.light_energy = 0.0
	add_child(flash)
	_plane(Vector3.UP, 0.0)
	for n in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_plane(n, -33.5)
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color("fff1dc")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	# one shadow map for just the area on screen keeps edges fine
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_fade_start = 0.95
	add_child(sun)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a6e07f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9a3cc")
	env.ambient_light_energy = 0.45
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam.fov = 35
	add_child(cam)
	for f in ANIMS:
		var pack: Node = load("res://models/anim-%s.glb" % f).instantiate()
		var source: AnimationPlayer = pack.find_children("*", "AnimationPlayer", true, false)[0]
		for a in source.get_animation_list():
			var copy: Animation = source.get_animation(a).duplicate()
			copy.loop_mode = Animation.LOOP_LINEAR if LOOPS.has(String(a)) else Animation.LOOP_NONE
			library.add_animation(a, copy)
		pack.free()
	hero = _person(0, SPAWN)
	_arm.call_deferred(hero)
	for i in 4:
		_car(CARS[i + 3], Vector3(16 + i * 3.6, 0, -12), PI)
	var kinds := ["sedan", "taxi", "police-car", "delivery-van", "suv", "hatchback"]
	for i in kinds.size():
		var c := _car(kinds[i], Vector3(0, 0, 60 + i * 9), 0.0)
		_send(c, i % 4, 3.0 + 9.0 * (i / 4))
	var disc := CylinderMesh.new()
	disc.top_radius = 1.2
	disc.bottom_radius = 1.2
	disc.height = 0.2
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color("ffd21f")
	yellow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = yellow
	marker.mesh = disc
	marker.position = spots[0]
	add_child(marker)
	_build_ui()

func _texture_buildings(map: Node) -> void:
	var made := {}
	for m in map.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat = m.mesh.surface_get_material(i)
			if mat and mat.resource_name in ["3d5a78", "4d7590", "6f98b4", "fff2a0"] and not glass.has(mat):
				glass.append(mat)
			if mat and TEXTURED.has(mat.resource_name):
				var key: String = mat.resource_name
				if not made.has(key):
					made[key] = _pattern(TEXTURED[key], Color(key))
				mat.albedo_color = Color.WHITE
				mat.albedo_texture = made[key][0]
				mat.normal_enabled = true
				mat.normal_texture = made[key][1]
				mat.uv1_triplanar = true
				mat.uv1_world_triplanar = true
				mat.uv1_scale = Vector3.ONE * 0.5
	for s in SIGNS:
		var label := Label3D.new()
		label.text = s[0]
		label.position = s[1]
		label.rotation.y = s[2]
		label.font_size = s[3]
		label.pixel_size = 0.008
		label.outline_size = 12
		label.double_sided = false
		add_child(label)

# colour and bump textures drawn in code
func _pattern(kind: String, base: Color) -> Array:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var bump := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var row := y / 16
			var n := (hash(Vector2i(x, y)) % 100) / 100.0
			var c := base.darkened(n * 0.1)
			var h := n * 0.3
			if kind == "brick":
				var bx := x + (row % 2) * 16
				if y % 16 < 2 or bx % 32 < 2:
					c = Color("cbc2b2")
				else:
					c = base.lightened((hash(Vector2i(bx / 32 % 4, row)) % 9) * 0.02).darkened(n * 0.14)
					h = 0.8 + n * 0.1
			elif kind == "wood":
				c = base.darkened(0.08 + sin(x * 0.2 + sin(y * 0.9) * 2.0 + row * 1.7) * 0.08 + n * 0.06)
				h = (y % 16) / 16.0
				if y % 16 < 2:
					c = base.darkened(0.5)
			elif kind == "shingle":
				var tx := x + (row % 2) * 8
				c = base.lightened((hash(Vector2i(tx / 16 % 8, row)) % 7) * 0.03).darkened(n * 0.12)
				h = (y % 16) / 16.0
				if tx % 16 == 0 or y % 16 > 13:
					c = c.darkened(0.4)
					h = 0.0
			elif kind == "metal":
				var wave := sin(x * TAU / 16.0)
				c = base.lightened(maxf(wave, 0.0) * 0.16).darkened(maxf(-wave, 0.0) * 0.3 + n * 0.05)
				h = 0.5 + 0.5 * wave
				if hash(x / 3) % 9 == 0 and hash(Vector2i(x / 3, y / 20)) % 3 == 0:
					c = c.lerp(Color("6e3b1e"), 0.6)
			img.set_pixel(x, y, c)
			bump.set_pixel(x, y, Color(h, h, h))
	bump.bump_map_to_normal_map(3.0)
	img.generate_mipmaps()
	bump.generate_mipmaps(true)
	return [ImageTexture.create_from_image(img), ImageTexture.create_from_image(bump)]

# cones, bins, boxes and carts can be knocked over
func _loosen(map: Node) -> void:
	for m in map.find_children("loose*", "MeshInstance3D", true, false):
		var box: AABB = m.global_transform * m.get_aabb()
		var body := RigidBody3D.new()
		body.mass = clampf(box.get_volume() * 25.0, 2.0, 30.0)
		body.position = box.get_center()
		var shape := CollisionShape3D.new()
		var cube := BoxShape3D.new()
		cube.size = box.size
		shape.shape = cube
		body.add_child(shape)
		add_child(body)
		m.reparent(body)
		body.sleeping = true
		body.collision_mask = 3

func _plane(normal: Vector3, d: float) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var plane := WorldBoundaryShape3D.new()
	plane.plane = Plane(normal, d)
	shape.shape = plane
	body.add_child(shape)
	add_child(body)

func _toon(root: Node) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat = m.mesh.surface_get_material(i)
			if mat is BaseMaterial3D:
				mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				mat.roughness = 0.7

func _car(kind: String, pos: Vector3, heading: float) -> Car:
	var c := Car.new()
	c.b = VehicleBody3D.new()
	c.kind = kind
	var stats: Array = STATS[kind]
	c.accel = stats[1] * 1.15
	c.top = stats[2] * 1.25
	c.hp = stats[3] * 3.0
	c.b.collision_mask = 3
	c.b.contact_monitor = true
	c.b.max_contacts_reported = 6
	c.b.body_entered.connect(_on_hit.bind(c))
	var model: Node3D = load("res://models/%s-01.glb" % kind).instantiate()
	_toon(model)
	var front: Node3D = model.find_child("Wheel_FL", true, false)
	var rear: Node3D = model.find_child("Wheel_RL", true, false)
	if front.position.z < rear.position.z:
		model.rotation.y = PI
	c.b.add_child(model)
	c.model = model
	c.mesh = model.find_child("Body", true, false)
	c.xf = model.transform * c.mesh.transform
	var box: AABB = c.xf * c.mesh.get_aabb()
	c.half = box.size.z * 0.5
	var shape := CollisionShape3D.new()
	var cube := BoxShape3D.new()
	var low := maxf(box.position.y, 0.45)
	cube.size = Vector3(box.size.x, box.end.y - low, box.size.z)
	shape.shape = cube
	shape.position = Vector3(box.get_center().x, (low + box.end.y) / 2.0, box.get_center().z)
	c.b.add_child(shape)
	c.b.mass = stats[0]
	c.b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	c.b.center_of_mass = Vector3(0, 0.15, 0)
	for n in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
		var mesh: MeshInstance3D = model.find_child(n, true, false)
		var at: Transform3D = model.transform * mesh.transform
		var w := VehicleWheel3D.new()
		w.wheel_radius = mesh.get_aabb().size.y / 2.0
		w.wheel_rest_length = 0.2
		w.suspension_travel = 0.25
		w.suspension_stiffness = 40.0
		w.suspension_max_force = c.b.mass * 12.0
		w.damping_compression = 3.5
		w.damping_relaxation = 4.5
		w.wheel_friction_slip = 3.0
		w.wheel_roll_influence = 0.04
		w.use_as_traction = true
		w.use_as_steering = n.begins_with("Wheel_F")
		w.position = at.origin + Vector3.UP * 0.14
		mesh.get_parent().remove_child(mesh)
		mesh.owner = null
		mesh.transform = Transform3D(at.basis, Vector3.ZERO)
		w.add_child(mesh)
		c.b.add_child(w)
		c.wheels.append(w)
	_split_lights(c)
	for side in [1.0, -1.0]:
		var pool := _beam()
		pool.position = Vector3(side * box.size.x * 0.3, 0.24, box.end.z + 5.4)
		pool.rotation.y = side * 0.04
		pool.visible = false
		c.b.add_child(pool)
		c.beams.append(pool)
	c.smoke = _smoke()
	c.smoke.position = Vector3(0, 1.1, box.end.z - 0.6)
	c.b.add_child(c.smoke)
	c.b.position = pos + Vector3.UP * 0.1
	c.b.rotation.y = heading
	add_child(c.b)
	cars.append(c)
	return c

func _person(kind: int, pos: Vector3) -> Person:
	var p := Person.new()
	p.b = CharacterBody3D.new()
	p.b.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	p.b.add_child(shape)
	p.model = Node3D.new()
	var glb: Node3D = load("res://models/%s.glb" % PEOPLE[kind]).instantiate()
	_toon(glb)
	var sk: Skeleton3D = glb.find_children("*", "Skeleton3D", true, false)[0]
	p.rig = sk
	if sk.get_bone_global_rest(sk.find_bone("LeftArm")).origin.x < 0:
		glb.rotation.y = PI
	p.model.add_child(glb)
	p.b.add_child(p.model)
	p.anim = glb.find_children("*", "AnimationPlayer", true, false)[0]
	# the shared animations use the same bones on every body
	var from: Node = p.anim.get_node(p.anim.root_node)
	var bones := String(from.get_path_to(sk))
	if not library_ready:
		library_ready = true
		for a in library.get_animation_list():
			var clip := library.get_animation(a)
			for i in clip.get_track_count():
				clip.track_set_path(i, NodePath(bones + ":" + clip.track_get_path(i).get_concatenated_subnames()))
	var hips := sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y
	sk.motion_scale = hips / 0.95
	var idle := p.anim.get_animation("Idle")
	idle.loop_mode = Animation.LOOP_LINEAR
	if not fixed_idle.has(idle):
		fixed_idle[idle] = true
		for i in idle.get_track_count():
			if idle.track_get_type(i) == Animation.TYPE_POSITION_3D:
				for k in idle.track_get_key_count(i):
					idle.track_set_key_value(i, k, idle.track_get_key_value(i, k) * (0.95 / hips))
	p.anim.add_animation_library("x", library)
	p.b.position = pos
	add_child(p.b)
	return p

func _walk(p: Person, velocity: Vector3) -> void:
	var d := get_physics_process_delta_time()
	p.b.velocity = velocity
	p.b.move_and_slide()
	for i in p.b.get_slide_collision_count():
		var other = p.b.get_slide_collision(i).get_collider()
		if other is RigidBody3D:
			other.apply_central_impulse(velocity * 0.6)
	var g := _ground(p.b.position)
	p.vy -= 18.0 * d
	p.b.position.y += p.vy * d
	if p.b.position.y <= g:
		p.b.position.y = g
		p.vy = 0.0
	var air := p.b.position.y > g + 0.05
	var speed := velocity.length()
	if speed > 0.2:
		p.b.rotation.y = atan2(velocity.x, velocity.z)
	p.busy -= d
	if p.busy > 0.0 or air:
		return
	var hurt := p == hero and health < 30.0
	if speed > 7.5 and not hurt:
		_anim(p, "x/Sprint", speed / 7.0)
	elif speed > 3.5 and not hurt:
		_anim(p, "x/Run", speed / 4.0)
	elif speed > 0.2:
		_anim(p, "x/Limp Walk" if hurt else "x/Walk", clampf(speed / 1.6, 0.7, 2.0))
	else:
		_anim(p, "x/Injured Idle" if hurt else "Idle", 1.0)

func _anim(p: Person, clip: String, speed: float) -> void:
	p.anim.play(clip, 0.2)
	p.anim.speed_scale = speed

# play a one-off action and hold walking until it ends
func _act(p: Person, clip: String, seconds := 0.0) -> void:
	var length := library.get_animation(clip).length
	var time := seconds if seconds > 0.0 else length
	p.busy = time
	p.anim.speed_scale = length / time
	p.anim.play("x/" + clip, 0.1)
	p.anim.seek(0.0)

func _ground(at: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 2.0, at.z), Vector3(at.x, -0.5, at.z), 2)
	var found := get_world_3d().direct_space_state.intersect_ray(ray)
	return found.position.y if found else 0.0

func _dent(c: Car, change: Vector3) -> Vector3:
	var push := c.b.global_basis.inverse() * change.normalized()
	push.y = 0
	var box: AABB = c.xf * c.mesh.get_aabb()
	var hit := box.get_center() - push * box.size * 0.5
	var amount := minf(change.length() * 0.02, 0.18)
	var inv := c.xf.affine_inverse()
	var out := ArrayMesh.new()
	var first := c.orig.is_empty()
	var spots := c.wheels.map(func(w): return w.position)
	for s in c.data.size():
		var data: Array = c.data[s]
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		if first:
			c.orig.append(verts.duplicate())
		var start: PackedVector3Array = c.orig[s]
		for i in verts.size():
			var v := c.xf * verts[i]
			var near := 1.0 - v.distance_to(hit) / 1.2
			if near <= 0.0:
				continue
			if spots.any(func(p): return v.distance_to(p) < 0.65):
				continue
			var moved := verts[i] + inv.basis * (push * amount * near)
			verts[i] = start[i] + (moved - start[i]).limit_length(0.28)
		data[Mesh.ARRAY_VERTEX] = verts
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		out.surface_set_material(s, c.mesh.mesh.surface_get_material(s))
	c.mesh.mesh = out
	return hit

func _damage(c: Car, change: Vector3) -> void:
	var push := c.b.global_basis.inverse() * change.normalized()
	var shape_box: AABB = c.xf * c.mesh.get_aabb()
	var hit := shape_box.get_center() - Vector3(push.x, 0, push.z) * shape_box.size * 0.5
	dents.append([c, change])
	var dmg := change.length() * 5.0
	var box: AABB = c.xf * c.mesh.get_aabb()
	var along := (hit.z - box.get_center().z) / box.size.z
	c.hp -= dmg
	var side := "L" if hit.x > box.get_center().x else "R"
	if along > 0.25:
		c.engine -= dmg * 0.55
		if dmg > 14.0:
			_break_light(c, "Headlight" + side)
			if dmg > 40.0:
				_break_light(c, "Headlight" + ("R" if side == "L" else "L"))
	elif along < -0.25 and dmg > 14.0:
		c.hp -= dmg * 0.5  # the fuel tank is at the back
		_break_light(c, "Taillight" + side)
	for i in 4:
		if not c.flat[i] and c.wheels[i].position.distance_to(hit) < 1.5 and randf() < dmg / 200.0:
			c.flat[i] = true
			c.wheels[i].wheel_radius *= 0.72
	if c != car and car and dmg > 12.0 and c.b.global_position.distance_to(car.b.global_position) < 9.0:
		_react(c)

# a hurt driver passes out, speeds away, runs or fights
func _react(c: Car) -> void:
	if not c.driver or c.state != "drive":
		return
	match randi() % 4:
		0:
			c.state = "out"
			get_tree().create_timer(20.0).timeout.connect(func(): c.state = "drive")
		1:
			c.state = "flee"
		2:
			_eject(c, false)
		3:
			_eject(c, true)

func _break_light(c: Car, which: String) -> void:
	for lamp in c.lights[which]:
		lamp.albedo_color = Color("101010")
		lamp.emission_enabled = false

# everyone else gets their own shirt and trouser colours
func _recolor(p: Person) -> void:
	for m in p.model.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat = m.mesh.surface_get_material(i)
			if mat and mat.resource_name in ["Shirt", "Trousers"]:
				var cloth = mat.duplicate()
				var picks: Array = ["c0392b", "2e8b57", "e0a030", "7d3c98", "e8e8e8", "2874a6", "303030"] if mat.resource_name == "Shirt" else ["2c3e50", "5d4e3c", "34495e", "1c1c1c", "7f8c8d"]
				cloth.albedo_color = Color(picks.pick_random())
				m.set_surface_override_material(i, cloth)

func _eject(c: Car, fight: bool) -> Person:
	c.driver = false
	var side := c.b.global_position + c.b.global_basis.x * 2.2
	var n := _person(randi_range(1, PEOPLE.size() - 1), Vector3(side.x, 0, side.z))
	_recolor(n)
	if npcs.size() >= 8:  # keep the phone fast
		var oldest: Person = npcs.pop_front()
		oldest.b.queue_free()
	n.fight = fight
	npcs.append(n)
	return n

func _knock(n: Person, how := "Knock Down") -> void:
	n.hp = 0
	_act(n, how)
	n.b.collision_layer = 0

func _smoke() -> CPUParticles3D:
	var puff := SphereMesh.new()
	puff.radius = 0.16
	puff.height = 0.32
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.22, 0.22, 0.22, 0.5)
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = grey
	var p := CPUParticles3D.new()
	p.mesh = puff
	p.amount = 24
	p.lifetime = 1.6
	p.direction = Vector3.UP
	p.spread = 20.0
	p.gravity = Vector3(0, 1.0, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.4
	p.scale_amount_min = 0.7
	p.scale_amount_max = 2.0
	p.emitting = false
	return p

func _clear(c: Car, from: Vector3, to: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from, to)
	ray.exclude = [c.b.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _blocked(c: Car) -> bool:
	var from := c.b.global_position + Vector3.UP * 0.8
	var box: AABB = c.xf * c.mesh.get_aabb()
	var ahead := c.b.global_basis.z * (box.size.z * 0.5 + 4.0)
	var side := c.b.global_basis.x * 0.8
	for s in [-1.0, 0.0, 1.0]:
		if not _clear(c, from + side * s, from + side * s + ahead):
			return true
	return false

# try the space beside the obstacle
func _find_way(c: Car) -> bool:
	var left := Vector3.UP.cross(c.b.global_basis.z)
	for offset in [-3.3, 3.3]:
		if _lane_free(c, left * offset):
			c.detour = left * offset
			c.detour_t = 3.5
			return true
	return false

func _drive(c: Car, d: float) -> void:
	if c.dead:
		c.b.engine_force = 0.0
		c.b.brake = c.b.mass * 0.02
		return
	if c.hp <= 0.0 and c.fire < 0.0:
		c.fire = 3.5
		_ignite(c, 2)
		c.smoke.emitting = true
		if c.driver:
			_eject(c, false)
	if c.fire >= 0.0:
		c.fire -= d
		if c.flames.size() < 5 and randf() < 1.5 * d:
			_ignite(c, 1)
		if c.fire <= 0.0:
			_explode(c)
			return
	var v := c.b.linear_velocity
	c.cool -= d
	var change := v - c.prev
	change.y = 0
	if change.length() > 2.5 and c.cool <= 0.0:
		c.cool = 0.4
		_damage(c, change)
	c.prev = v
	var speed := v.dot(c.b.global_basis.z)
	var gas := 0.0
	var turn := 0.0
	var brake := 0.0
	if c == car:
		gas = -stick.y
		turn = -stick.x * 0.55 / (1.0 + absf(speed) * 0.05)
		if gas * speed < -0.5:
			brake = c.b.mass * 0.04
			gas = 0.0
		elif absf(gas) < 0.05:
			brake = c.b.mass * 0.008
	elif c.driver and c.state != "out":
		var ai := _steer(c, d, speed)
		gas = ai.x
		turn = ai.y
		brake = ai.z
	else:
		brake = c.b.mass * 0.005
	var flats := c.flat.count(true)
	if c.engine <= 0.0 or c.hp <= 0.0:
		gas = 0.0
	elif c.engine < 40.0:
		gas *= 0.5
	if flats > 0 and absf(speed) > 1.0:
		var pull := int(c.flat[0]) + int(c.flat[2]) - int(c.flat[1]) - int(c.flat[3])
		turn += pull * 0.09 + sin(Time.get_ticks_msec() * 0.02) * 0.04
	var limit := c.top * (0.4 if flats > 0 else 1.0)
	var on := speed < limit and speed > -8.0 or gas * speed < 0.0
	c.b.engine_force = gas * c.b.mass * c.accel / 4.0 if on else 0.0
	# heavy vehicles answer the wheel more slowly
	c.b.steering = move_toward(c.b.steering, turn, 2.8 * clampf(sqrt(1400.0 / c.b.mass), 0.35, 1.2) * d)
	c.b.brake = brake
	var grip := 3.0 if c.driver else 1.4
	var drifting := c == car and drift_id >= 0
	for i in 4:
		var slip := grip
		if c == car:
			slip = 2.7 if i < 2 else (0.75 if drifting else 2.1)  # rear lets go first
		c.wheels[i].wheel_friction_slip = slip * (0.4 if c.flat[i] else 1.0)
	if drifting:
		c.b.engine_force *= 0.8
		c.b.brake = c.b.mass * 0.004
	# stay on the wheels and skid instead of tipping over
	if c.wheels.any(func(w): return w.is_in_contact()):
		var forward := c.b.global_basis.z
		var lean := c.b.global_basis.x.y
		c.b.apply_torque(forward * c.b.mass * (-lean * 16.0 - c.b.angular_velocity.dot(forward) * 3.0))
	# body rolls outward in a bend
	c.model.rotation.z = lerpf(c.model.rotation.z, clampf(speed * c.b.angular_velocity.y * 0.006, -0.09, 0.09), 6.0 * d)
	var used := c == car or (c.driver and c.state != "out")
	for i in 2:
		var head: Array = c.lights["HeadlightL" if i == 0 else "HeadlightR"]
		for lamp in head:
			lamp.emission_energy_multiplier = 2.0 if used else 0.0
		c.beams[i].visible = night and used and not head.is_empty() and head[0].emission_enabled
	for lamp in c.lights["TaillightL"] + c.lights["TaillightR"]:
		lamp.emission_energy_multiplier = (3.0 if brake > 0.0 and absf(speed) > 0.5 else 0.6) if used else 0.0
	c.smoke.emitting = c.engine < 40.0 or c.hp <= 0.0

func _physics_process(d: float) -> void:
	clock += d
	_burn(d)
	if dents:
		var next: Array = dents.pop_front()
		if cars.has(next[0]):
			_dent(next[0], next[1])
	for c in cars:
		_drive(c, d)
	var me: Node3D = car.b if car else hero.b
	if car:
		var f := car.b.global_basis.z
		yaw = lerp_angle(yaw, atan2(-f.x, -f.z), 2.0 * d)
	else:
		if stick.length() > 0.3 and preview >= 0 and hero.busy > 0.8:
			hero.busy = 0.0
		_walk(hero, Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw) * (9.0 if sprint else 6.0))
		hero.b.position.x = clampf(hero.b.position.x, -31.0, 31.0)
		hero.b.position.z = clampf(hero.b.position.z, -31.0, 31.0)
	for n in npcs:
		if n.hp <= 0:
			continue
		for c in cars:
			if c.b.linear_velocity.length() > 4.0 and c.b.global_position.distance_to(n.b.position) < 2.2:
				_knock(n)
		if n.hp <= 0:
			continue
		var to := me.global_position - n.b.global_position
		to.y = 0
		if weapon > 0 and not car and not n.fight and to.length() < 7.0:
			n.b.rotation.y = atan2(to.x, to.z)
			if n.busy <= 0.0:
				_act(n, "Hands Up")
			n.busy -= d
			continue
		n.cool -= d
		if n.fight and to.length() < 12.0:
			var reach := 2.6 if car else 1.2
			_walk(n, to.normalized() * 4.5 if to.length() > reach else Vector3.ZERO)
			if to.length() <= reach and n.cool <= 0.0:
				n.cool = 1.0
				health -= 3.0 if car else 10.0
				n.b.rotation.y = atan2(to.x, to.z)
				_act(n, ["Punch", "Front Kick", "Punch Combo"].pick_random(), 0.9)
		else:
			n.fight = false
			_walk(n, -to.normalized() * 5.0 if to.length() < 25.0 else Vector3.ZERO)
			n.b.position.x = clampf(n.b.position.x, -31.0, 31.0)
			n.b.position.z = clampf(n.b.position.z, -31.0, 31.0)
	if health < 1.0:
		if car:
			_use_car()
		health = 100.0
		hero.b.position = SPAWN
		for n in npcs:
			n.fight = false
	if me.global_position.distance_to(marker.position) < 3.0:
		money += 100
		spot = (spot + 1) % spots.size()
		marker.position = spots[spot]
	var pitch := deg_to_rad(55.0)
	var dist := (36.0 if car else 19.0) * zoom
	var goal := me.global_position + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.position = cam.position.lerp(goal, minf(8.0 * d, 1.0))
	cam.look_at(cam.position - (goal - me.global_position))
	var range_now := cam.position.distance_to(me.global_position)
	cam.near = maxf(0.5, range_now * 0.3)
	sun.directional_shadow_max_distance = range_now * 1.45
	shake = move_toward(shake, 0.0, 1.5 * d)
	cam.position += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * shake
	note_time -= d
	cooldown -= d
	if fire_id >= 0 and weapon > 0 and not car and cooldown <= 0.0:
		_shoot()
	for i in holders.size():
		holders[i].visible = weapon == i + 1 and not car
	beam.visible = night and car != null and (car.lights["HeadlightL"] + car.lights["HeadlightR"]).any(func(l): return l.emission_enabled)
	if beam.visible:
		beam.global_position = car.b.global_position + car.b.global_basis.z * 2.6 + Vector3.UP
		beam.rotation = Vector3(-0.15, car.b.rotation.y + PI, 0)
	ui.queue_redraw()

func _use_car() -> void:
	if car:
		var side := car.b.global_position + car.b.global_basis.x * 2.2
		hero.b.global_position = Vector3(side.x, _ground(side), side.z)
		hero.b.collision_layer = 1
		hero.b.show()
		car = null
		return
	for c in cars:
		var reach: float = (c.xf * c.mesh.get_aabb()).size.z / 2.0 + 2.0
		if c.b.global_position.distance_to(hero.b.position) < reach:
			car = c
			if c.driver:
				var n := _eject(c, randf() < 0.5)
				if c.state == "out":
					_knock(n)
			c.state = "drive"
			hero.b.hide()
			hero.b.collision_layer = 0
			return

func _breakables(map: Node) -> void:
	for m in map.find_children("brk*", "MeshInstance3D", true, false):
		var low := AABB()
		var found := false
		for v in m.mesh.get_faces():
			var at: Vector3 = m.global_transform * v
			if at.y < 1.2:
				low = low.expand(at) if found else AABB(at, Vector3.ZERO)
				found = true
		var full: AABB = m.global_transform * m.get_aabb()
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cube := BoxShape3D.new()
		cube.size = Vector3(maxf(low.size.x, 0.2), minf(full.end.y, 2.0), maxf(low.size.z, 0.2))
		shape.shape = cube
		body.add_child(shape)
		body.position = Vector3(low.get_center().x, cube.size.y / 2.0, low.get_center().z)
		body.set_meta("mesh", m)
		body.set_meta("tag", int(String(m.name)[3]))
		add_child(body)
		if "lamp" in String(m.name):
			var post := low.get_center()
			var head := Vector3(full.position.x + 0.45 if post.x > 0.0 else full.end.x - 0.45, 4.9, post.z)
			var light := OmniLight3D.new()
			light.light_color = Color("ffc878")
			light.light_energy = 1.7
			light.omni_range = 11.0
			var patch := _pool(Vector2(10, 10), Color(1.0, 0.75, 0.4, 0.2))
			for node in [[light, head], [patch, Vector3(head.x, 0.18, head.z)]]:
				node[0].visible = false
				m.add_child(node[0])
				node[0].global_position = node[1]
				night_nodes.append(node[0])
		if "sign" in String(m.name):
			for face in [1.0, -1.0]:
				var text := Label3D.new()
				text.text = "50"
				text.font_size = 56
				text.pixel_size = 0.007
				text.modulate = Color("141414")
				text.outline_size = 0
				text.double_sided = false
				m.add_child(text)
				text.global_position = Vector3(full.get_center().x, 2.5, full.get_center().z + 0.065 * face)
				text.rotation.y = 0.0 if face > 0.0 else PI

func _rigid(box: AABB, mass: float) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = mass
	body.collision_mask = 3
	body.position = box.get_center()
	var shape := CollisionShape3D.new()
	var cube := BoxShape3D.new()
	cube.size = box.size
	shape.shape = cube
	body.add_child(shape)
	add_child(body)
	return body

# 1 easy (bench, fence), 2 normal (poles), 3 hard (trees)
# runs as contact happens, so c.prev is still the speed before the hit
func _on_hit(other: Node, c: Car) -> void:
	if not other.has_meta("tag") or other.collision_layer == 0:
		return
	var tag: int = other.get_meta("tag")
	var push := c.prev
	if push.length() < [1.0, 3.0, 6.0][tag - 1] or c.b.mass * push.length() < [1200.0, 8000.0, 15000.0][tag - 1]:
		return
	other.collision_layer = 0
	c.b.linear_velocity = push * [0.9, 0.7, 0.45][tag - 1]
	c.hp -= [3.0, 12.0, 30.0][tag - 1]
	c.engine -= [0.0, 10.0, 30.0][tag - 1]
	_break.call_deferred(other, push)

func _break(other: Node, push: Vector3) -> void:
	var tag: int = other.get_meta("tag")
	var m: MeshInstance3D = other.get_meta("mesh")
	var box: AABB = m.global_transform * m.get_aabb()
	for child in m.get_children():
		if night_nodes.has(child):
			child.free()
	other.queue_free()
	if tag == 1:
		var mat := m.mesh.surface_get_material(0)
		for i in 4:
			var size := Vector3(randf_range(0.2, 0.7), 0.1, randf_range(0.1, 0.3))
			var at := box.position + box.size * Vector3(randf(), randf(), randf())
			var bit := _rigid(AABB(at - size / 2.0, size), 3.0)
			var look := MeshInstance3D.new()
			var cube := BoxMesh.new()
			cube.size = size
			cube.material = mat
			look.mesh = cube
			bit.add_child(look)
			bit.linear_velocity = push * randf_range(0.3, 0.8) + Vector3.UP * randf_range(1.0, 4.0)
			get_tree().create_timer(25.0).timeout.connect(bit.queue_free)
		m.queue_free()
	else:
		var fallen := _rigid(box, 80.0 if tag == 2 else 600.0)
		m.reparent(fallen)
		fallen.linear_velocity = push * 0.35
		fallen.angular_velocity = Vector3.UP.cross(push.normalized()) * 1.6

func _repair() -> void:
	if car:
		var old := car
		var at := old.b.global_position
		cars.erase(old)
		old.b.queue_free()
		car = _car(old.kind, at, old.b.rotation.y)

func _night() -> void:
	night = not night
	sun.light_energy = 0.4 if night else 0.8
	sun.light_color = Color("8fa8e0") if night else Color("fff1dc")
	env.ambient_light_energy = 0.55 if night else 0.45
	env.ambient_light_color = Color("6c7cb8") if night else Color("a9a3cc")
	env.background_color = Color("101826") if night else Color("a6e07f")
	for node in night_nodes:
		if is_instance_valid(node):
			node.visible = night
	for mat in glass:
		mat.emission_enabled = night
		mat.emission = Color("ffd58a")
		mat.emission_energy_multiplier = 3.0 if mat.resource_name == "fff2a0" else 0.8

func _hit() -> void:
	_act(hero, ["Punch", "Punch Combo", "Front Kick", "Roundhouse Kick"].pick_random(), 0.6)
	for n in npcs:
		if n.hp > 0 and n.b.position.distance_to(hero.b.position) < 1.8:
			n.hp -= 1
			n.fight = true
			n.b.position -= (hero.b.position - n.b.position).normalized() * 0.3
			if n.hp == 0:
				_knock(n)
			else:
				_act(n, "Hit Front", 0.5)

func _jump() -> void:
	if hero.vy == 0.0:
		hero.vy = 6.0
		_act(hero, "Running Jump" if stick.length() > 0.3 else "Jump In Place", 0.75)

func _next_animation() -> void:
	var clips := library.get_animation_list()
	preview = (preview + 1) % clips.size()
	_act(hero, clips[preview], maxf(library.get_animation(clips[preview]).length, 2.5))
	note = "%d/%d  %s" % [preview + 1, clips.size(), clips[preview]]
	note_time = hero.busy
	menu.visible = false

func _add_item(list: VBoxContainer, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.custom_minimum_size.y = 90
	button.add_theme_font_size_override("font_size", 36)
	button.pressed.connect(action)
	list.add_child(button)

func _build_ui() -> void:
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_hud)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	var size := get_viewport().get_visible_rect().size
	menu_button.text = "  MENU  "
	menu_button.add_theme_font_size_override("font_size", 40)
	menu_button.position = Vector2(size.x - 250, 30)
	menu_button.pressed.connect(func(): menu.visible = not menu.visible)
	ui.add_child(menu_button)
	menu.position = Vector2(size.x - 520, 120)
	menu.size = Vector2(500, size.y - 140)
	menu.visible = false
	ui.add_child(menu)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.add_child(list)
	_add_item(list, "Change character", _next_hero)
	_add_item(list, "Show next animation", _next_animation)
	_add_item(list, "Flip / unstick car", _flip)
	_add_item(list, "Repair car", _repair)
	_add_item(list, "Blow up nearest car", _blow_nearest)
	_add_item(list, "Night / day", _night)
	_add_item(list, "Restart", func(): get_tree().reload_current_scene())
	for kind in CARS:
		_add_item(list, "Spawn " + kind.replace("-", " "), _spawn.bind(kind))

func _flip() -> void:
	if car:
		car.b.global_position.y += 1.5
		car.b.rotation = Vector3(0, car.b.rotation.y, 0)

func _spawn(kind: String) -> void:
	menu.visible = false
	var me: Node3D = car.b if car else hero.b
	var length: float = {"city-bus": 12.0, "box-truck": 9.0, "delivery-van": 7.0}.get(kind, 6.0)
	for r in [6.0, 9.0, 12.0, 16.0, 20.0]:
		for k in 8:
			var at: Vector3 = me.global_position + Vector3(sin(k * PI / 4.0), 0, cos(k * PI / 4.0)) * r
			if absf(at.x) < 28.0 and absf(at.z) < 28.0 and _free(Vector3(at.x, 1.1, at.z), Vector3(length, 1.2, length), 0.0):
				_car(kind, Vector3(at.x, 0.2, at.z), 0.0)
				return
	note = "NO ROOM FOR A %s HERE" % kind.to_upper()
	note_time = 2.0

func _next_hero() -> void:
	hero_index = (hero_index + 1) % PEOPLE.size()
	var old := hero
	hero = _person(hero_index, old.b.position)
	hero.b.visible = old.b.visible
	_arm(hero)
	hero.b.collision_layer = old.b.collision_layer
	old.b.queue_free()

func _button(i: int) -> Vector2:
	var h := ui.size.y
	return ui.size - Vector2(h * (0.2 + (i % 2) * 0.25), h * (0.18 + (i / 2) * 0.25))

func _hud() -> void:
	var r := ui.size.y * 0.15
	var font := ThemeDB.fallback_font
	ui.draw_string(font, Vector2(r, r * 0.5), "$%d   Health %d" % [money, int(health)], HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.3))
	if car:
		var info := "%s %dkg   body %d   engine %d%%   tyres %d/4" % [car.kind, car.b.mass, maxi(0, int(car.hp)), maxi(0, int(car.engine)), 4 - car.flat.count(true)]
		if car.engine <= 0.0 or car.hp <= 0.0:
			info += "   ENGINE DEAD"
		if car.fire >= 0.0:
			info = "CAR ON FIRE - GET OUT!  %d" % ceili(car.fire)
		ui.draw_string(font, Vector2(r, r * 0.9), info, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.26))
	if stick_id >= 0:
		ui.draw_circle(stick_from, r, Color(1,1,1,0.2))
		ui.draw_circle(stick_from + stick * r, r * 0.4, Color(1,1,1,0.6))
	var labels := ["EXIT" if car else "CAR", "DRIFT" if car else ("HIT" if weapon == 0 else "FIRE"), "JUMP", "RUN", "GUN"]
	if not car:
		ui.draw_string(font, Vector2(r, r * 0.9), "Weapon: %s" % GUNS[weapon][0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.26))
	if note_time > 0.0:
		ui.draw_string(font, Vector2(r, r * 1.3), note, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.34), Color("ffd23a"))
	for i in (2 if car else 5):
		ui.draw_circle(_button(i), r * 0.65, Color(0.9,0.6,0.1,0.8) if i == 3 and sprint else Color(0,0,0,0.45))
		ui.draw_string(font, _button(i) + Vector2(-r, r * 0.12), labels[i], HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.33))

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if not e.pressed:
			fingers.erase(e.index)
			if e.index == drift_id:
				drift_id = -1
			if e.index == fire_id:
				fire_id = -1
			if e.index == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
		elif menu_button.get_global_rect().has_point(e.position) or (menu.visible and menu.get_global_rect().has_point(e.position)):
			return
		elif e.position.distance_to(_button(0)) < ui.size.y * 0.12:
			_use_car()
		elif car and e.position.distance_to(_button(1)) < ui.size.y * 0.11:
			drift_id = e.index
		elif not car and e.position.distance_to(_button(1)) < ui.size.y * 0.11:
			if weapon == 0:
				_hit()
			else:
				fire_id = e.index
		elif not car and e.position.distance_to(_button(4)) < ui.size.y * 0.11:
			weapon = (weapon + 1) % GUNS.size()
		elif not car and e.position.distance_to(_button(2)) < ui.size.y * 0.11:
			_jump()
		elif not car and e.position.distance_to(_button(3)) < ui.size.y * 0.11:
			sprint = not sprint
		elif e.position.x < ui.size.x * 0.45:
			stick_id = e.index
			stick_from = e.position
		else:
			fingers[e.index] = e.position
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			stick = ((e.position - stick_from) / (ui.size.y * 0.15)).limit_length(1.0)
		elif fingers.has(e.index):
			if fingers.size() == 1:
				yaw -= e.relative.x * 0.005
			else:
				for k in fingers:
					if k != e.index:
						var before: float = fingers[e.index].distance_to(fingers[k])
						var after: float = maxf(e.position.distance_to(fingers[k]), 1.0)
						zoom = clampf(zoom * before / after, 0.5, 1.8)
						break
			fingers[e.index] = e.position

# aim at the closest car or person in front, else anything very near
func _aim(from: Vector3, reach: float) -> Vector3:
	var forward := Vector3(sin(hero.b.rotation.y), 0, cos(hero.b.rotation.y))
	var targets := []
	for c in cars:
		var middle := (c.xf * c.mesh.get_aabb()).get_center()
		targets.append(c.b.global_transform * (middle + Vector3(0, randf_range(-0.35, 0.05), randf_range(-0.4, 0.4))))
	for n in npcs:
		if n.hp > 0:
			targets.append(n.b.position + Vector3.UP * 1.1)
	var best := from + forward * reach
	var score := 999.0
	for at in targets:
		var to: Vector3 = at - from
		var flat := Vector3(to.x, 0, to.z)
		var far := flat.length()
		var ahead := forward.angle_to(flat) < 0.9
		if far < (reach if ahead else 9.0):
			var rank := far if ahead else far + 40.0
			if rank < score:
				score = rank
				best = at
	return best

func _shoot() -> void:
	var gun: Array = GUNS[weapon]
	cooldown = gun[2]
	var from := hero.b.position + Vector3.UP * 1.3
	var aim := _aim(from, gun[5])
	var straight := (aim - from).normalized()
	hero.b.rotation.y = atan2(straight.x, straight.z)
	_play(shot_sound, from)
	_flash(from + straight * 0.8, 0.14, Color("ffd84a"), 0.05)
	for i in gun[3]:
		var dir := straight.rotated(Vector3.UP, randf_range(-gun[4], gun[4]))
		dir = (dir + Vector3.UP * randf_range(-gun[4], gun[4]) * 0.4).normalized()
		var ray := PhysicsRayQueryParameters3D.create(from, from + dir * gun[5])
		ray.exclude = [hero.b.get_rid()]
		var found := get_world_3d().direct_space_state.intersect_ray(ray)
		var end: Vector3 = found.position if found else from + dir * gun[5]
		if weapon == 4:
			_rocket(from + dir * 0.9, end)
			continue
		_tracer(from + dir * 0.8, end)
		if found:
			_bullet(found.collider, end, gun[1], dir)

func _bullet(hit: Object, at: Vector3, damage: float, dir: Vector3) -> void:
	_flash(at, 0.09, Color("fff2b0"), 0.08)
	for c in cars:
		if c.b == hit:
			_shot_car(c, at, damage)
			c.b.apply_impulse(dir * damage * 8.0, at - c.b.global_position)
			return
	for n in npcs:
		if n.b == hit:
			n.hp -= 1 if damage < 10.0 else 2
			n.fight = n.fight or randf() < 0.3
			if n.hp <= 0:
				_knock(n, ["Death Backward", "Death Collapse", "Death Spin"].pick_random())
			else:
				_act(n, "Hit Front", 0.5)
			return
	if hit.has_meta("tag") and hit.get_meta("tag") == 1 and hit.collision_layer != 0:
		hit.collision_layer = 0
		_break(hit, dir * 6.0)
	elif hit is RigidBody3D:
		hit.apply_central_impulse(dir * damage * 0.3)

# weak spots: fuel tank x4, engine x2, glass x0.6, tyres puncture
func _shot_car(c: Car, at: Vector3, damage: float) -> void:
	if c.dead:
		return
	var local := c.b.global_transform.affine_inverse() * at
	var box: AABB = c.xf * c.mesh.get_aabb()
	var along := (local.z - box.get_center().z) / box.size.z
	var zone := "BODY"
	var factor := 1.0
	for i in 4:
		if local.distance_to(c.wheels[i].position) < 0.55:
			zone = "TYRE"
			factor = 0.3
			if not c.flat[i]:
				c.flat[i] = true
				c.wheels[i].wheel_radius *= 0.72
	if zone != "TYRE":
		if along < -0.25 and local.y < box.get_center().y + 0.25:
			zone = "FUEL TANK"
			factor = 4.0
		elif along > 0.25:
			zone = "ENGINE"
			factor = 2.0
			c.engine -= damage * 0.7
		elif local.y > box.get_center().y + box.size.y * 0.15:
			zone = "GLASS"
			factor = 0.6
	c.hp -= damage * factor
	if c.hp <= 0.0 and zone == "FUEL TANK" and c.fire < 0.0:
		c.fire = 1.0
		_ignite(c, 3)
	note = "%s HIT   car %d" % [zone, maxi(0, int(c.hp))]
	note_time = 1.2
	_react(c)

func _rocket(from: Vector3, to: Vector3) -> void:
	var shell := MeshInstance3D.new()
	var body := BoxMesh.new()
	body.size = Vector3(0.16, 0.16, 0.55)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("d0402c")
	body.material = red
	shell.mesh = body
	add_child(shell)
	shell.look_at_from_position(from, to)
	var flight := create_tween()
	flight.tween_property(shell, "position", to, from.distance_to(to) / 30.0)
	flight.tween_callback(func():
		shell.queue_free()
		_blast(to, 7.0, 520.0))

func _explode(c: Car) -> void:
	c.dead = true
	c.fire = -1.0
	c.hp = 0.0
	c.engine = 0.0
	c.driver = false
	var burnt := StandardMaterial3D.new()
	burnt.albedo_color = Color("1c1917")
	burnt.roughness = 1.0
	for i in c.mesh.mesh.get_surface_count():
		c.mesh.set_surface_override_material(i, burnt)
	if car == c:
		health -= 100.0
		_use_car()
	c.b.apply_central_impulse(Vector3.UP * c.b.mass * 5.0)
	c.b.angular_velocity = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 3.0
	_blast(c.b.global_position + Vector3.UP * 0.6, 8.0, 200.0)
	_ignite(c, 5 - c.flames.size())
	get_tree().create_timer(10.0).timeout.connect(func():
		if is_instance_valid(c.b):
			for flame in c.flames:
				flame.emitting = false)
	for i in randi_range(3, 5):
		var spot := c.b.global_position + Vector3(randf_range(-4.5, 4.5), 0, randf_range(-4.5, 4.5))
		var flame := _fx(Color(1.0, 0.45, 0.05, 0.8), randf_range(0.18, 0.34), 14, 0.7, 1.6)
		add_child(flame)
		flame.position = Vector3(spot.x, _ground(spot) + 0.1, spot.z)
		flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		flame.emission_sphere_radius = 0.5
		flame.emitting = true
		hazards.append([flame, randf_range(5.0, 10.0)])
	get_tree().create_timer(25.0).timeout.connect(_clear_wreck.bind(c))

# remove the wreck; traffic gets a fresh car in its lane
func _clear_wreck(c: Car) -> void:
	if not cars.has(c):
		return
	if c.traffic:
		var entry := randi() % 4
		if not _entry_free(entry, c):
			get_tree().create_timer(2.0).timeout.connect(_clear_wreck.bind(c))
			return
		_send(_car(c.kind, Vector3(0, 0, 60), 0.0), entry, 0.0)
	cars.erase(c)
	c.b.queue_free()

func _blast(at: Vector3, radius: float, power: float) -> void:
	_play(boom_sound, at)
	shake = maxf(shake, 0.9)
	for part in [[Color(1.0, 0.55, 0.1, 0.9), 0.55, 40, 0.7, 9.0], [Color(1.0, 0.85, 0.3, 0.9), 0.35, 25, 0.4, 12.0], [Color(0.12, 0.11, 0.1, 0.7), 0.7, 25, 2.5, 3.0]]:
		var burst := _fx(part[0], part[1], part[2], part[3], part[4])
		burst.one_shot = true
		burst.explosiveness = 1.0
		burst.spread = 180.0
		add_child(burst)
		burst.position = at
		burst.emitting = true
		get_tree().create_timer(part[3] + 0.5).timeout.connect(burst.queue_free)
	flash.omni_range = radius * 2.0
	flash.position = at + Vector3.UP
	flash.light_energy = 8.0
	create_tween().tween_property(flash, "light_energy", 0.0, 0.6)
	for c in cars:
		var away: Vector3 = c.b.global_position - at
		var force := 1.0 - maxf(0.0, away.length() - 2.5) / radius
		if force > 0.0 and not c.dead:
			c.hp -= power * force
			c.b.apply_central_impulse((away.normalized() + Vector3.UP * 0.6) * c.b.mass * 7.0 * force)
	for n in npcs:
		if n.hp > 0 and n.b.position.distance_to(at) < radius * 0.8:
			_knock(n, "Death Blast Back")
	if not car:
		health -= maxf(0.0, 1.0 - hero.b.position.distance_to(at) / radius) * 80.0
	for other in get_children():
		if other is RigidBody3D and not other is VehicleBody3D:
			var away: Vector3 = other.position - at
			if away.length() < radius:
				other.apply_central_impulse((away.normalized() + Vector3.UP) * other.mass * 8.0)
		elif other.has_meta("tag") and other.collision_layer != 0 and other.position.distance_to(at) < radius * 0.8:
			other.collision_layer = 0
			_break(other, (other.position - at).normalized() * 12.0)

func _blow_nearest() -> void:
	var me: Node3D = car.b if car else hero.b
	var live := cars.filter(func(c): return not c.dead and c != car)
	live.sort_custom(func(a, b): return a.b.global_position.distance_to(me.global_position) < b.b.global_position.distance_to(me.global_position))
	if live:
		live[0].hp = 0.0
	menu.visible = false

func _fx(colour: Color, size: float, amount: int, life: float, speed: float) -> CPUParticles3D:
	var key := "%s %.1f" % [colour.to_html(), size]
	if not fx_meshes.has(key):
		var ball := SphereMesh.new()
		ball.radius = size
		ball.height = size * 2.0
		ball.radial_segments = 8
		ball.rings = 4
		var paint := StandardMaterial3D.new()
		paint.albedo_color = colour
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ball.material = paint
		fx_meshes[key] = ball
	var p := CPUParticles3D.new()
	p.mesh = fx_meshes[key]
	p.amount = amount
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0, 1.5, 0)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.8
	p.emitting = false
	return p

func _flash(at: Vector3, size: float, colour: Color, secs: float) -> void:
	var dot := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ball.material = paint
	dot.mesh = ball
	add_child(dot)
	dot.position = at
	get_tree().create_timer(secs).timeout.connect(dot.queue_free)

func _tracer(from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) < 0.3:
		return
	var line := MeshInstance3D.new()
	var rod := BoxMesh.new()
	rod.size = Vector3(0.04, 0.04, from.distance_to(to))
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("ffe680")
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rod.material = paint
	line.mesh = rod
	add_child(line)
	line.look_at_from_position((from + to) / 2.0, to)
	get_tree().create_timer(0.06).timeout.connect(line.queue_free)

# gunshot and explosion sounds made from filtered noise
func _noise(seconds: float, tone: float) -> AudioStreamWAV:
	var count := int(22050 * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var last := 0.0
	for i in count:
		last = lerpf(last, randf_range(-1.0, 1.0), tone)
		var v := last * pow(1.0 - float(i) / count, 3.0) * (3.0 if tone < 0.2 else 1.2)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	wave.data = data
	return wave

func _play(sound: AudioStreamWAV, at: Vector3) -> void:
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = sound
	speaker.unit_size = 16.0
	add_child(speaker)
	speaker.position = at
	speaker.finished.connect(speaker.queue_free)
	speaker.play()

# lanes: 0 from north, 1 from south, 2 from west, 3 from east. turn: 0 straight, 1 right, 2 left
func _route(entry: int, turn: int) -> Curve3D:
	var din: Vector3 = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT][entry]
	var lane: Vector3 = [Vector3(-5.5, 0, 0), Vector3(5.5, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)][entry]
	var path := Curve3D.new()
	path.bake_interval = 0.5
	path.add_point(lane - din * 27.0)
	if turn == 0:
		path.add_point(lane + din * 27.0)
		return path
	var out := din.cross(Vector3.UP) * (1.0 if turn == 1 else -1.0)
	var exit_lane := Vector3(0, 0, 2.0 * out.x) if absf(out.x) > 0.5 else Vector3(-5.5 * out.z, 0, 0)
	var corner := Vector3(lane.x, 0, exit_lane.z) if absf(din.z) > 0.5 else Vector3(exit_lane.x, 0, lane.z)
	var reach := 4.5 if turn == 1 else 6.0
	var a := corner - din * reach
	var b := corner + out * reach
	path.add_point(a, Vector3.ZERO, (corner - a) * 0.66)
	path.add_point(b, (corner - b) * 0.66, Vector3.ZERO)
	path.add_point(exit_lane + out * 27.0)
	return path

func _send(c: Car, entry: int, along: float) -> void:
	var bend: int = [0, 0, 1, 2].pick_random()
	c.route = _route(entry, bend)
	c.key = entry * 3 + bend
	c.admitted = false
	c.wait = 0.0
	c.entry = entry
	c.stop_at = 27.0 - (7.5 if entry < 2 else 11.5) - (c.xf * c.mesh.get_aabb()).size.z * 0.5
	var at := c.route.sample_baked(along)
	var way := c.route.sample_baked(along + 1.0) - at
	c.b.global_position = at + Vector3.UP * 0.1
	c.b.rotation = Vector3(0, atan2(way.x, way.z), 0)
	c.b.linear_velocity = Vector3.ZERO
	c.b.angular_velocity = Vector3.ZERO
	c.prev = Vector3.ZERO
	c.detour = Vector3.ZERO
	c.driver = true
	c.traffic = true
	c.state = "drive"

# gas, steering and brake for a traffic driver
func _steer(c: Car, d: float, speed: float) -> Vector3:
	var at := c.b.global_position
	var along := c.route.get_closest_offset(at)
	c.along = along
	if along > c.route.get_baked_length() - 2.0 or absf(at.x) > 30.0 or absf(at.z) > 30.0:
		for entry in _shuffled():
			if _entry_free(entry, c):
				_send(c, entry, 0.0)
				break
		return Vector3(0, 0, c.b.mass * 0.04)
	var fwd := c.b.global_basis.z
	var to := c.route.sample_baked(along + 2.5 + absf(speed) * 0.3) + c.detour - at
	to.y = 0
	var turn := clampf(fwd.signed_angle_to(to.normalized(), Vector3.UP), -0.7, 0.7)
	var cruise := 19.0 if c.state == "flee" else 10.0
	var now := c.route.sample_baked(along + 1.0) - c.route.sample_baked(along)
	var soon := c.route.sample_baked(along + 7.0) - c.route.sample_baked(along + 6.0)
	if now.angle_to(soon) > 0.2:
		cruise = minf(cruise, 5.0)
	c.think -= d
	c.detour_t -= d
	if c.detour_t <= 0.0:
		c.detour = Vector3.ZERO
	if c.think <= 0.0:
		c.think = randf_range(0.06, 0.14)  # human reaction time
		if randf() < 0.002:
			c.think = 0.7  # now and then a driver is distracted
		else:
			c.allowed = _look(c, maxf(speed, 0.0))
		_dodge(c)
	cruise = minf(cruise, c.allowed)
	var gate := c.stop_at - along
	if along > c.stop_at + 21.0:
		c.admitted = false
	elif not c.admitted and gate < 3.0 + speed * speed / 7.0:
		if gate < -1.0 or _may_go(c):
			c.admitted = true
		else:
			cruise = minf(cruise, sqrt(8.0 * maxf(0.0, gate - 0.3)))
	var up := Vector3.UP * 0.8
	if c.back > 0.0:
		c.back -= d
		if not _free(at - fwd * (c.half + 1.7) + up, Vector3(2.1, 1.0, 3.0), c.b.rotation.y, c.b) or cars.any(func(o): return o != c and o.b.linear_velocity.length() > 2.0 and o.b.global_position.distance_to(at - fwd * 6.0) < 5.0):
			c.back = 0.0
			return Vector3(0, 0, c.b.mass * 0.05)
		return Vector3(-0.4, -turn * 0.3, 0)
	if cruise < 0.6:
		c.wait += d
		# hopelessly stuck and far from the player: move on, like city traffic
		var me: Node3D = car.b if car else hero.b
		if c.wait > 15.0 and at.distance_to(me.global_position) > 16.0:
			for entry in _shuffled():
				if _entry_free(entry, c):
					_send(c, entry, 0.0)
					break
		# two drivers stopped nose to nose: one backs up
		if c.wait > 5.0 and c.blocker != null and c.blocker.blocker == c and c.get_instance_id() < c.blocker.get_instance_id():
			c.wait = 0.0
			c.back = 1.2
		elif c.wait > c.patience and c.blocker != null and not c.blocker.driver:
			c.wait = 0.0
			c.patience = randf_range(3.0, 7.0)
			_find_way(c)  # only parked cars and wrecks are driven around
		return Vector3(0, turn, c.b.mass * 0.05)
	c.wait = 0.0
	c.stuck = c.stuck + d if absf(speed) < 0.6 else 0.0
	if c.stuck > 2.0:
		c.stuck = 0.0
		c.back = 1.2
	return Vector3(clampf((cruise - speed) * 0.3, 0.0, 0.8), turn, c.b.mass * 0.03 if speed > cruise + 1.5 else 0.0)

# how fast is safe, given where everyone will be
# first body on the road ahead: how fast is still safe
func _look(c: Car, speed: float) -> float:
	var bodies := []
	for o in cars:
		if o == c:
			continue
		var axis := o.b.global_basis.z
		var reach := maxf(o.half - 1.0, 0.0)
		var steps := int(ceil(reach / 1.3))
		for k in range(-steps, steps + 1):
			bodies.append([o.b.global_position + axis * (reach * k / maxf(steps, 1.0)), 2.1, o])
	for n in npcs:
		if n.hp > 0:
			bodies.append([n.b.position, 1.4, null])
	if not car:
		bodies.append([hero.b.position, 1.4, null])
	c.blocker = null
	var s := 1.5
	while s <= c.half + 5.0 + speed * speed / 7.0:
		var spot := c.route.sample_baked(c.along + s) + c.detour
		for body in bodies:
			var at: Vector3 = body[0]
			if Vector2(at.x - spot.x, at.z - spot.z).length() < body[1]:
				c.blocker = body[2]
				return sqrt(8.0 * maxf(0.0, s - c.half - 1.8))
		s += 1.2
	return 99.0

# do two paths through the crossing touch?
func _conflict(a: int, b: int) -> bool:
	var key := a * 100 + b
	if not conflicts.has(key):
		var found := false
		var first := _route(a / 3, a % 3).get_baked_points()
		var second := _route(b / 3, b % 3).get_baked_points()
		for p in first:
			if absf(p.x) < 10.5 and absf(p.z) < 7.0:
				for q in second:
					if p.distance_to(q) < 2.8:
						found = true
		conflicts[key] = found
	return conflicts[key]

# like a four-way stop: enter only if nobody inside is on a crossing path
func _may_go(c: Car) -> bool:
	# do not block the box: the way out must be clear first
	var way_out := c.route.sample_baked(c.stop_at + 19.0)
	for o in cars:
		if o != c and o.b.linear_velocity.length() < 1.0 and o.b.global_position.distance_to(way_out) < o.half + 3.0:
			return false
	for o in cars:
		if o == c or not o.traffic or not o.driver or o.entry == c.entry or not _conflict(c.key, o.key):
			continue
		if o.admitted:
			return false
		if o.allowed > 1.0 and o.wait > c.wait + 0.4 and o.stop_at - o.along < 3.0:
			return false  # they were here first
	return true

# someone coming fast: most drivers swerve, brake or speed up
func _dodge(c: Car) -> void:
	c.alert -= 0.25
	if not car or car == c or car.b.linear_velocity.length() < 8.0:
		return
	var rel := car.b.global_position - c.b.global_position
	var closing := car.b.linear_velocity - c.b.linear_velocity
	var t := clampf(-rel.dot(closing) / maxf(closing.length_squared(), 0.1), 0.0, 1.8)
	if t < 0.05 or (rel + closing * t).length() > 3.2:
		return
	if c.alert <= 0.0:
		c.alert = 2.0
		c.dodges = randf() < 0.75
	if not c.dodges:
		return
	var fwd := c.b.global_basis.z
	var left := Vector3.UP.cross(fwd)
	var shift := left * (-3.3 if rel.dot(left) > 0.0 else 3.3)
	var up := Vector3.UP * 0.8
	if _lane_free(c, shift):
		c.detour = shift
		c.detour_t = 1.6
	c.allowed = 18.0 if rel.dot(fwd) < 0.0 else 2.0

# soft patch of light on the ground (cheap, and works for any number of cars)
func _pool(size: Vector2, colour: Color) -> MeshInstance3D:
	var fade := Gradient.new()
	fade.set_color(0, colour)
	fade.set_color(1, Color(colour, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = tex
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sheet := PlaneMesh.new()
	sheet.size = size
	sheet.material = paint
	var patch := MeshInstance3D.new()
	patch.mesh = sheet
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return patch

# give the left and right lamps their own surfaces so each can break alone
func _split_lights(c: Car) -> void:
	var out := ArrayMesh.new()
	var made := []
	for s in c.mesh.mesh.get_surface_count():
		var data: Array = c.mesh.mesh.surface_get_arrays(s)
		var mat = c.mesh.mesh.surface_get_material(s)
		var name := String(mat.resource_name) if mat else ""
		if name != "Headlight" and name != "Taillight":
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
			out.surface_set_material(out.get_surface_count() - 1, mat)
			c.data.append(data)
			continue
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var order = data[Mesh.ARRAY_INDEX]
		if order == null or order.is_empty():
			order = range(verts.size())
		for side in [["L", 1.0], ["R", -1.0]]:
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			for i in range(0, order.size(), 3):
				var middle: Vector3 = c.xf * ((verts[order[i]] + verts[order[i + 1]] + verts[order[i + 2]]) / 3.0)
				if middle.x * side[1] >= 0.0:
					for k in 3:
						v.append(verts[order[i + k]])
						n.append(normals[order[i + k]])
			if v.is_empty():
				continue
			var part := []
			part.resize(Mesh.ARRAY_MAX)
			part[Mesh.ARRAY_VERTEX] = v
			part[Mesh.ARRAY_NORMAL] = n
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part)
			c.data.append(part)
			out.surface_set_material(out.get_surface_count() - 1, mat)
			var lamp = mat.duplicate()
			lamp.emission_enabled = true
			lamp.emission = Color("fff0c0") if name == "Headlight" else Color("ff2410")
			lamp.emission_energy_multiplier = 0.0
			made.append([out.get_surface_count() - 1, lamp])
			c.lights[name + side[0]].append(lamp)
	c.mesh.mesh = out
	for m in made:
		c.mesh.set_surface_override_material(m[0], m[1])

func _ignite(c: Car, count: int) -> void:
	for i in count:
		var verts: PackedVector3Array = c.data[0][Mesh.ARRAY_VERTEX]
		var at: Vector3 = c.xf * verts[randi() % verts.size()]
		var flame := _fx(Color(1.0, 0.5, 0.08, 0.85), randf_range(0.16, 0.32), 12, 0.6, 1.8)
		flame.position = at
		c.b.add_child(flame)
		flame.emitting = true
		c.flames.append(flame)

# ground fires burn whatever stands in them, then die out
func _burn(d: float) -> void:
	for h in hazards.duplicate():
		h[1] -= d
		var at: Vector3 = h[0].position
		if h[1] <= 0.0:
			h[0].queue_free()
			hazards.erase(h)
			continue
		if not car and hero.b.position.distance_to(at) < 1.0:
			health -= 15.0 * d
		for c in cars:
			if not c.dead and c.b.global_position.distance_to(at) < 1.8:
				c.hp -= 25.0 * d

# arms reach forward and hold the gun
class GunPose extends SkeletonModifier3D:
	var game: Node3D

	func _point(sk: Skeleton3D, bone: String, child: String, way: Vector3) -> void:
		var b := sk.find_bone(bone)
		var pose := sk.get_bone_global_pose(b)
		var now := (sk.get_bone_global_pose(sk.find_bone(child)).origin - pose.origin).normalized()
		var want := (sk.global_basis.inverse() * way).normalized()
		var turned := Basis(Quaternion(now, want)) * pose.basis.orthonormalized()
		var parent := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized()
		sk.set_bone_pose_rotation(b, (parent.inverse() * turned).get_rotation_quaternion())

	func _process_modification_with_delta(_delta: float) -> void:
		var weapon: int = game.weapon
		if weapon == 0 or game.car:
			return
		var sk := get_skeleton()
		var turn: float = game.hero.b.rotation.y
		var f := Vector3(sin(turn), 0, cos(turn))
		var r := f.cross(Vector3.UP)
		var u := Vector3.UP
		var arms: Array
		if weapon == 1:
			arms = [f - u * 0.15 - r * 0.15, f - r * 0.1, f * 0.8 - u * 0.3 + r * 0.45, f + r * 0.5]
		elif weapon == 4:
			arms = [f * 0.3 + r * 0.5 - u * 0.5, f * 0.5 + u * 0.8 - r * 0.2, f * 0.8 + r * 0.45, f + r * 0.4 + u * 0.3]
		else:
			arms = [f * 0.2 - u * 0.9, f - r * 0.2 + u * 0.1, f * 0.6 - u * 0.5 + r * 0.4, f + r * 0.4 + u * 0.1]
		_point(sk, "RightArm", "RightForeArm", arms[0])
		_point(sk, "RightForeArm", "RightHand", arms[1])
		_point(sk, "LeftArm", "LeftForeArm", arms[2])
		_point(sk, "LeftForeArm", "LeftHand", arms[3])
		var held: Node3D = game.holders[weapon - 1]
		var grip := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("RightHand")).origin
		if weapon == 4:
			grip = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("RightArm")).origin + u * 0.16
		held.global_position = grip + u * 0.06 + f * 0.05
		held.rotation = Vector3(0, turn, 0)

func _arm(p: Person) -> void:
	var pose := GunPose.new()
	pose.game = self
	p.rig.add_child(pose)

# a headlight beam: narrow at the lamp, wide and faint far away
func _beam() -> MeshInstance3D:
	if not beam_paint:
		var img := Image.create(64, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			var v := y / 127.0
			for x in 64:
				var side := clampf(1.0 - absf(x / 31.5 - 1.0) / lerpf(0.2, 1.0, v), 0.0, 1.0)
				var a := pow(side, 1.3) * smoothstep(0.0, 0.06, v) * pow(1.0 - v, 1.2) * 0.55
				img.set_pixel(x, y, Color(1.0, 0.93, 0.72, a))
		beam_paint = StandardMaterial3D.new()
		beam_paint.albedo_texture = ImageTexture.create_from_image(img)
		beam_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		beam_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(3.0, 11.0)
	sheet.material = beam_paint
	var patch := MeshInstance3D.new()
	patch.mesh = sheet
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return patch

# is it safe to move across: no body there and nobody arriving
func _lane_free(c: Car, shift: Vector3) -> bool:
	var fwd := c.b.global_basis.z
	for i in range(-1, 7):
		var spot := c.b.global_position + shift + fwd * (i * 2.0)
		for o in cars:
			if o != c and (o.b.global_position.distance_to(spot) < o.half + 1.2 or (o.b.global_position + o.b.linear_velocity * 1.2).distance_to(spot) < o.half + 1.2):
				return false
	return _free(c.b.global_position + shift + Vector3.UP, Vector3(2.0, 1.0, c.half * 2.0), c.b.rotation.y, c.b)

func _free(at: Vector3, size: Vector3, turn: float, skip: CollisionObject3D = null) -> bool:
	var cube := BoxShape3D.new()
	cube.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = cube
	query.transform = Transform3D(Basis(Vector3.UP, turn), at)
	query.collision_mask = 1
	if skip:
		query.exclude = [skip.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _shuffled() -> Array:
	var order := [0, 1, 2, 3]
	order.shuffle()
	return order

# a lane entrance is free when no car is near and nothing lies in the lane
func _entry_free(entry: int, skip: Car) -> bool:
	var path := _route(entry, 0)
	var start := path.sample_baked(0.0)
	var way := path.sample_baked(1.0) - start
	if not cars.all(func(o): return o == skip or o.b.global_position.distance_to(start) > 10.0):
		return false
	return _free(start + Vector3.UP, Vector3(2.4, 1.0, 8.0), atan2(way.x, way.z), skip.b)
