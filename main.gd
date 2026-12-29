extends Node
const CAR_SIZE := Vector3(2, 1.6, 4.2)
var view := SubViewport.new()
var cam := Camera3D.new()
var ui := Control.new()
var marker := MeshInstance3D.new()
var hero: CharacterBody3D
var car: CharacterBody3D
var limbs := []
var cars := []
var traffic := []
var spots := [Vector3(18,0,8), Vector3(-20,0,-12), Vector3(-20,0,7), Vector3(22,0,-17)]
var spot := 0
var money := 0
var speed := 0.0
var yaw := 0.6
var zoom := 1.0
var step := 0.0
var fingers := {}
var stick_id := -1
var stick_from := Vector2.ZERO
var stick := Vector2.ZERO

func _ready() -> void:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.stretch_shrink = 3
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	box.add_child(view)
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_hud)
	add_child(ui)
	view.add_child(_model("res://map.glb"))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -40, 0)
	sun.shadow_enabled = true
	view.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8fc4d8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a78b0")
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	view.add_child(we)
	cam.fov = 35
	view.add_child(cam)
	hero = _body("res://hero.glb", Vector3(0.7, 1.8, 0.7), Vector3(10.5, 0, 5))
	for n in ["ArmL", "LegR", "ArmR", "LegL"]:
		limbs.append(hero.find_child(n, true, false))
	for i in 4:
		cars.append(_body("res://car%d.glb" % (i % 3), CAR_SIZE, Vector3(16 + i * 3.6, 0, -12)))
	cars.append(_body("res://car0.glb", CAR_SIZE, Vector3(8, 0, 9)))
	# start points are timed so traffic does not cross at the same moment
	for t in [[Vector3(-5.5,0,-32), Vector3.BACK], [Vector3(5.5,0,32), Vector3.FORWARD], [Vector3(0,0,2), Vector3.RIGHT], [Vector3(0,0,-2), Vector3.LEFT]]:
		var c := _body("res://car%d.glb" % (traffic.size() % 3), CAR_SIZE, t[0])
		c.rotation.y = atan2(-t[1].x, -t[1].z)
		traffic.append([c, t[1]])
		cars.append(c)
	var disc := CylinderMesh.new()
	disc.top_radius = 1.2
	disc.bottom_radius = 1.2
	disc.height = 0.3
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color("ffd21f")
	yellow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = yellow
	marker.mesh = disc
	marker.position = spots[0]
	view.add_child(marker)

func _model(path: String) -> Node:
	var n = load(path).instantiate()
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat = m.mesh.surface_get_material(i)
			mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return n

func _body(path: String, size: Vector3, pos: Vector3) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	b.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var s := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	s.shape = shape
	s.position.y = size.y / 2
	b.add_child(s)
	b.add_child(_model(path))
	b.position = pos
	view.add_child(b)
	return b

func _physics_process(d: float) -> void:
	var me := car if car else hero
	if car:
		speed = move_toward(speed, -stick.y * (18.0 if stick.y < 0 else 7.0), 14.0 * d)
		car.rotation.y -= stick.x * 2.2 * d * clampf(speed / 6.0, -1.0, 1.0)
		var fwd := -car.basis.z
		car.velocity = fwd * speed
		car.move_and_slide()
		speed = car.velocity.dot(fwd)
		yaw = lerp_angle(yaw, car.rotation.y, 2.0 * d)
	else:
		var dir := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, yaw)
		hero.velocity = dir * 6.0
		hero.move_and_slide()
		var swing := 0.0
		if dir.length() > 0.1:
			hero.rotation.y = atan2(-dir.x, -dir.z)
			step += d * 12.0
			swing = sin(step) * 0.8
		for i in 4:
			limbs[i].rotation.x = swing if i < 2 else -swing
	var obstacles := cars.filter(func(c): return not traffic.any(func(t): return t[0] == c))
	obstacles.append(hero)
	for t in traffic:
		var blocked := false
		for o in obstacles:
			var gap: Vector3 = o.position - t[0].position
			var ahead: float = gap.dot(t[1])
			if o.visible and ahead > 0.0 and ahead < 7.0 and (gap - t[1] * ahead).length() < 2.0:
				blocked = true
		if not blocked:
			t[0].position += t[1] * 7.0 * d
		if absf(t[0].position.x) > 32 or absf(t[0].position.z) > 32:
			t[0].position -= t[1] * 64.0
	me.position = me.position.clamp(Vector3(-31, 0, -31), Vector3(31, 0, 31))
	if me.position.distance_to(marker.position) < 3.0:
		money += 100
		spot = (spot + 1) % spots.size()
		marker.position = spots[spot]
	var p := deg_to_rad(55.0)
	var dist := (42.0 if car else 28.0) * zoom
	cam.position = me.position + Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * dist
	cam.look_at(me.position)
	ui.queue_redraw()

func _button() -> Vector2:
	return ui.size - Vector2(ui.size.y, ui.size.y) * 0.25

func _hud() -> void:
	var r := ui.size.y * 0.15
	var font := ThemeDB.fallback_font
	ui.draw_string(font, Vector2(r, r * 0.5), "$%d  Deliver to the yellow marker" % money, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.3))
	if stick_id >= 0:
		ui.draw_circle(stick_from, r, Color(1, 1, 1, 0.2))
		ui.draw_circle(stick_from + stick * r, r * 0.4, Color(1, 1, 1, 0.6))
	ui.draw_circle(_button(), r * 0.7, Color(0, 0, 0, 0.5))
	ui.draw_string(font, _button() + Vector2(-r, r * 0.15), "EXIT" if car else "CAR", HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.4))

func _use_car() -> void:
	if car:
		hero.position = car.position - car.basis.x * 1.8
		hero.collision_layer = 1
		hero.show()
		car = null
		speed = 0.0
		return
	for c in cars:
		if c.position.distance_to(hero.position) < 3.5:
			car = c
			hero.hide()
			hero.collision_layer = 0
			traffic = traffic.filter(func(t): return t[0] != c)
			return

# left side: joystick. right side: drag to rotate, pinch to zoom
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if not e.pressed:
			fingers.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
		elif e.position.distance_to(_button()) < ui.size.y * 0.12:
			_use_car()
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
