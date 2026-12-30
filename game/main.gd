extends Node3D
const CARS := ["sedan","taxi","police-car","hatchback","suv","pickup-truck","sports-car","race-car","rally-car","delivery-van","box-truck","city-bus"]
const PEOPLE := ["casual-man","casual-woman","doctor","soldier"]
# material colours from make_models.py, and what each is made of
const TEXTURED := {"b07a4a":"wood", "a8503c":"brick", "b8664a":"brick", "7a4a6a":"brick", "9a4534":"brick", "e8dfcc":"stucco", "e6e0d0":"stucco", "d8d2c4":"stucco", "8c867c":"stucco", "6a6662":"stucco", "7c4638":"shingle", "4a5560":"shingle", "9a4a38":"shingle", "2f5f8a":"metal", "a8442f":"metal", "3f6f4a":"metal"}
const SIGNS := [["SUNNY MART", Vector3(22, 3.7, -19.72), 0.0, 96], ["CORNER MARKET", Vector3(-20, 3.7, 8.72), PI, 80], ["SHOP 24/7", Vector3(-24, 3.3, -23.72), 0.0, 72], ["GAS & GO", Vector3(-20, 4.5, -11.42), 0.0, 68], ["CARGOLINE", Vector3(-19.66, 1.8, 27), PI / 2, 128], ["BLKU 2045", Vector3(-28, 2.3, 23.34), PI, 44], ["BLKU 7710", Vector3(-24.6, 2.3, 23.34), PI, 44], ["BLKU 9302", Vector3(-21.2, 2.3, 23.34), PI, 44]]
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
	var grip := 3.0
	var cool := 0.0

class Person:
	var b: CharacterBody3D
	var model: Node3D
	var anim: AnimationPlayer
	var fight := false
	var hp := 3
	var cool := 0.0

var cam := Camera3D.new()
var ui := Control.new()
var menu := ScrollContainer.new()
var menu_button := Button.new()
var marker := MeshInstance3D.new()
var cars: Array[Car] = []
var npcs: Array[Person] = []
var hero: Person
var car: Car
var hero_index := 0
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
	_plane(Vector3.UP, 0.0)
	for n in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_plane(n, -32.0)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color("fff1dc")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	var env := Environment.new()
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
	hero = _person(0, SPAWN)
	for i in 4:
		_car(CARS[i + 3], Vector3(16 + i * 3.6, 0, -12), PI)
	for t in [[Vector3(-5.5,0,-24), Vector3.BACK, "sedan"], [Vector3(5.5,0,24), Vector3.FORWARD, "taxi"], [Vector3(-20,0,2), Vector3.RIGHT, "police-car"], [Vector3(20,0,-2), Vector3.LEFT, "delivery-van"], [Vector3(-5.5,0,14), Vector3.BACK, "suv"]]:
		var c := _car(t[2], t[0], atan2(t[1].x, t[1].z))
		c.lane = t[0]
		c.dir = t[1]
		c.driver = true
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
	var model: Node3D = load("res://models/%s-01.glb" % kind).instantiate()
	_toon(model)
	var front: Node3D = model.find_child("Wheel_FL", true, false)
	var rear: Node3D = model.find_child("Wheel_RL", true, false)
	if front.position.z < rear.position.z:
		model.rotation.y = PI
	c.b.add_child(model)
	c.mesh = model.find_child("Body", true, false)
	c.xf = model.transform * c.mesh.transform
	var box: AABB = c.xf * c.mesh.get_aabb()
	var shape := CollisionShape3D.new()
	var cube := BoxShape3D.new()
	var low := maxf(box.position.y, 0.35)
	cube.size = Vector3(box.size.x, box.end.y - low, box.size.z)
	shape.shape = cube
	shape.position = Vector3(box.get_center().x, (low + box.end.y) / 2.0, box.get_center().z)
	c.b.add_child(shape)
	c.b.mass = box.get_volume() * 60.0
	c.b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	c.b.center_of_mass = Vector3(0, 0.45, 0)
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
		w.wheel_roll_influence = 0.3
		w.use_as_traction = true
		w.use_as_steering = n.begins_with("Wheel_F")
		w.position = at.origin + Vector3.UP * 0.14
		mesh.get_parent().remove_child(mesh)
		mesh.owner = null
		mesh.transform = Transform3D(at.basis, Vector3.ZERO)
		w.add_child(mesh)
		c.b.add_child(w)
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
	if sk.get_bone_global_rest(sk.find_bone("UpperArm_L")).origin.x < 0:
		glb.rotation.y = PI
	p.model.add_child(glb)
	p.b.add_child(p.model)
	p.anim = glb.find_children("*", "AnimationPlayer", true, false)[0]
	for a in p.anim.get_animation_list():
		p.anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	p.b.position = pos
	add_child(p.b)
	return p

func _walk(p: Person, velocity: Vector3) -> void:
	p.b.velocity = velocity
	p.b.move_and_slide()
	p.b.position.y = 0
	for i in p.b.get_slide_collision_count():
		var other = p.b.get_slide_collision(i).get_collider()
		if other is RigidBody3D:
			other.apply_central_impulse(velocity * 0.6)
	var speed := velocity.length()
	if speed > 0.2:
		p.b.rotation.y = atan2(velocity.x, velocity.z)
	p.anim.play("Run" if speed > 3.5 else ("Walk" if speed > 0.2 else "Idle"), 0.2)

func _dent(c: Car, change: Vector3) -> void:
	var push := c.b.global_basis.inverse() * change.normalized()
	push.y = 0
	var box: AABB = c.xf * c.mesh.get_aabb()
	var hit := box.get_center() - push * box.size * 0.5
	var amount := minf(change.length() * 0.035, 0.3)
	var inv := c.xf.affine_inverse()
	var out := ArrayMesh.new()
	for s in c.mesh.mesh.get_surface_count():
		var data: Array = c.mesh.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			var v := c.xf * verts[i]
			var near := 1.0 - v.distance_to(hit) / 1.5
			if near > 0.0:
				verts[i] = inv * (v + push * amount * near)
		data[Mesh.ARRAY_VERTEX] = verts
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		out.surface_set_material(s, c.mesh.mesh.surface_get_material(s))
	c.mesh.mesh = out

func _blocked(c: Car) -> bool:
	var from := c.b.global_position + Vector3.UP * 0.8
	var box: AABB = c.xf * c.mesh.get_aabb()
	var ahead := c.b.global_basis.z * (box.size.z * 0.5 + 4.0)
	var side := c.b.global_basis.x * 0.8
	for s in [-1.0, 0.0, 1.0]:
		var ray := PhysicsRayQueryParameters3D.create(from + side * s, from + side * s + ahead)
		ray.exclude = [c.b.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(ray):
			return true
	return false

func _drive(c: Car, d: float) -> void:
	var v := c.b.linear_velocity
	c.cool -= d
	var change := v - c.prev
	change.y = 0
	if change.length() > 2.5 and c.cool <= 0.0:
		_dent(c, change)
		c.cool = 0.4
	c.prev = v
	var grip := 3.0 if c == car or c.driver else 1.2
	if grip != c.grip:
		c.grip = grip
		for w in c.b.find_children("*", "VehicleWheel3D", false, false):
			w.wheel_friction_slip = grip
	var speed := v.dot(c.b.global_basis.z)
	var gas := 0.0
	var turn := 0.0
	var brake := 0.0
	if c == car:
		gas = -stick.y
		turn = -stick.x * 0.55 / (1.0 + absf(speed) * 0.06)
		if gas * speed < -0.5:
			brake = c.b.mass * 0.04
			gas = 0.0
		elif absf(gas) < 0.05:
			brake = c.b.mass * 0.008
	elif c.driver:
		var off := c.lane - c.b.global_position
		off -= c.dir * off.dot(c.dir)
		off.y = 0
		var want := (c.dir + off * 0.2).normalized()
		turn = clampf(c.b.global_basis.z.signed_angle_to(want, Vector3.UP), -0.5, 0.5)
		var stop := _blocked(c)
		c.wait = c.wait + d if stop else 0.0
		if stop and c.wait < 6.0:
			brake = c.b.mass * 0.03
		else:
			gas = clampf((7.0 - speed) * 0.25, 0.0, 0.6)
		if c.b.global_position.dot(c.dir) > 24.0:
			var back := c.b.global_position - c.dir * 48.0
			if cars.all(func(o): return o == c or o.b.global_position.distance_to(back) > 9.0):
				c.b.global_position = back
	else:
		brake = c.b.mass * 0.005
	c.b.engine_force = gas * c.b.mass * (1.6 if speed < 18.0 else 0.0)
	c.b.steering = move_toward(c.b.steering, turn, 2.5 * d)
	c.b.brake = brake

func _physics_process(d: float) -> void:
	for c in cars:
		_drive(c, d)
	var me: Node3D = car.b if car else hero.b
	if car:
		var f := car.b.global_basis.z
		yaw = lerp_angle(yaw, atan2(-f.x, -f.z), 2.0 * d)
	else:
		_walk(hero, Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw) * 6.0)
		hero.b.position = hero.b.position.clamp(Vector3(-31,0,-31), Vector3(31,0,31))
	for n in npcs:
		if n.hp <= 0:
			continue
		var to := me.global_position - n.b.global_position
		to.y = 0
		n.cool -= d
		if n.fight and to.length() < 12.0:
			var reach := 2.6 if car else 1.2
			_walk(n, to.normalized() * 4.5 if to.length() > reach else Vector3.ZERO)
			if to.length() <= reach and n.cool <= 0.0:
				n.cool = 1.0
				health -= 3.0 if car else 10.0
				n.b.rotation.y = atan2(to.x, to.z)
				var jab := create_tween()
				jab.tween_property(n.model, "rotation:x", 0.35, 0.1)
				jab.tween_property(n.model, "rotation:x", 0.0, 0.2)
		else:
			n.fight = false
			_walk(n, -to.normalized() * 5.0 if to.length() < 25.0 else Vector3.ZERO)
			n.b.position = n.b.position.clamp(Vector3(-31,0,-31), Vector3(31,0,31))
	if health <= 0.0:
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
	ui.queue_redraw()

func _use_car() -> void:
	if car:
		hero.b.global_position = car.b.global_position + car.b.global_basis.x * 2.2
		hero.b.position.y = 0
		hero.b.show()
		hero.b.collision_layer = 1
		car = null
		return
	for c in cars:
		var reach: float = (c.xf * c.mesh.get_aabb()).size.z / 2.0 + 2.0
		if c.b.global_position.distance_to(hero.b.position) < reach:
			car = c
			if c.driver:
				c.driver = false
				var side := c.b.global_position + c.b.global_basis.x * 2.2
				var n := _person(randi_range(1, 3), Vector3(side.x, 0, side.z))
				n.fight = randf() < 0.5
				npcs.append(n)
			hero.b.hide()
			hero.b.collision_layer = 0
			return

func _hit() -> void:
	for n in npcs:
		if n.hp > 0 and n.b.position.distance_to(hero.b.position) < 1.8:
			n.hp -= 1
			n.fight = true
			n.b.position -= (hero.b.position - n.b.position).normalized() * 0.3
			if n.hp == 0:
				n.anim.pause()
				n.model.rotation.x = -PI / 2
				n.model.position.y = 0.2
				n.b.collision_layer = 0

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
	_add_item(list, "Flip / unstick car", _flip)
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
	var at := me.global_position + Vector3(-7 if me.global_position.x > 0 else 7, 0, 0)
	at.y = 1.0
	_car(kind, at, 0.0)

func _next_hero() -> void:
	hero_index = (hero_index + 1) % PEOPLE.size()
	var old := hero
	hero = _person(hero_index, old.b.position)
	hero.b.visible = old.b.visible
	hero.b.collision_layer = old.b.collision_layer
	old.b.queue_free()

func _button(i: int) -> Vector2:
	var h := ui.size.y
	return ui.size - Vector2(h * (0.22 + i * 0.27), h * 0.2)

func _hud() -> void:
	var r := ui.size.y * 0.15
	var font := ThemeDB.fallback_font
	ui.draw_string(font, Vector2(r, r * 0.5), "$%d   Health %d" % [money, int(health)], HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.3))
	if stick_id >= 0:
		ui.draw_circle(stick_from, r, Color(1,1,1,0.2))
		ui.draw_circle(stick_from + stick * r, r * 0.4, Color(1,1,1,0.6))
	var labels := ["EXIT" if car else "CAR", "HIT"]
	for i in 2:
		ui.draw_circle(_button(i), r * 0.7, Color(0,0,0,0.45))
		ui.draw_string(font, _button(i) + Vector2(-r, r * 0.13), labels[i], HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.36))

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if not e.pressed:
			fingers.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
		elif menu_button.get_global_rect().has_point(e.position) or (menu.visible and menu.get_global_rect().has_point(e.position)):
			return
		elif e.position.distance_to(_button(0)) < ui.size.y * 0.12:
			_use_car()
		elif e.position.distance_to(_button(1)) < ui.size.y * 0.12:
			if not car:
				_hit()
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
