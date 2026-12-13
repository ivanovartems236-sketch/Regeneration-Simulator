extends Node3D
# First laboratory: procedural layered forearm, localized shader wounds.
var layers: Array[ShaderMaterial] = []
var wounds: Array[Vector4] = []
var ages: Array[float] = []
var duration := 3.0
var camera: Camera3D
var status: Label
var yaw := 0.6
var pitch := 0.2
var zoom := 4.5
var target := Vector3(0, -0.3, 0)
var depth := 0.16

func _ready() -> void:
	camera = Camera3D.new()
	add_child(camera)
	update_camera()
	camera.current = true
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-45, -35, 0)
	light.light_energy = 1.5
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#202735")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	build_arm()
	var ui := CanvasLayer.new()
	add_child(ui)
	status = Label.new()
	ui.add_child(status)
	status.position = Vector2(20, 20)
	var slider := HSlider.new()
	ui.add_child(slider)
	slider.position = Vector2(20, 90)
	slider.size = Vector2(250, 30)
	slider.min_value = 0.5
	slider.max_value = 15
	slider.step = 0.5
	slider.value = duration
	slider.value_changed.connect(func(v: float): duration = v)
	var size_slider := HSlider.new()
	ui.add_child(size_slider)
	size_slider.position = Vector2(20, 130)
	size_slider.size = Vector2(250, 30)
	size_slider.min_value = 0.05
	size_slider.max_value = 0.35
	size_slider.step = 0.01
	size_slider.value = depth
	size_slider.value_changed.connect(func(v: float): depth = v)

func update_camera() -> void:
	camera.position = target + Vector3(sin(yaw)*cos(pitch), sin(pitch), cos(yaw)*cos(pitch))*zoom
	camera.look_at(target)

func build_arm() -> void:
	for i in range(4):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://tissue.gdshader")
		mat.set_shader_parameter("tissue_color", [Color("#bac9d6"), Color("#a65c60"), Color("#dfbc8e"), Color("#c99879")][i])
		mat.set_shader_parameter("layer", i)
		layers.append(mat)
		var scale_factor: float = [0.42, 0.78, 0.90, 1.0][i]
		if i == 0:
			part(Vector3(-0.085,0.12,0), Vector3(-0.055,-0.75,0), 0.055, 0.065, mat)
			part(Vector3(0.085,0.12,0), Vector3(0.055,-0.75,0), 0.055, 0.065, mat)
		else:
			part(Vector3(0,0.78,0), Vector3(0,0.08,0), 0.27*scale_factor, 0.22*scale_factor, mat)
			part(Vector3(0,0.12,0), Vector3(0,-0.76,0), 0.23*scale_factor, 0.12*scale_factor, mat)
		ellipsoid(Vector3(0,-0.93,0), Vector3(0.19,0.25,0.095)*scale_factor, mat)
		for f in range(4):
			var x := -0.135 + f*0.09
			var start := Vector3(x,-1.08,0)
			var mid := start + Vector3((f-1.5)*0.012,-0.18 - (0.03 if f == 1 else 0.0),0.015)
			var tip := mid + Vector3(0,-0.14,0.025)
			part(start,mid,0.047*scale_factor,0.041*scale_factor,mat)
			part(mid,tip,0.041*scale_factor,0.032*scale_factor,mat)
		part(Vector3(-0.14,-0.84,0),Vector3(-0.29,-1.02,0.03),0.067*scale_factor,0.049*scale_factor,mat)
		part(Vector3(-0.29,-1.02,0.03),Vector3(-0.34,-1.15,0.04),0.049*scale_factor,0.037*scale_factor,mat)

func ellipsoid(center: Vector3, radii: Vector3, mat: ShaderMaterial) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 32
	mesh.rings = 16
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	add_child(instance)
	instance.position = center
	instance.scale = radii*2.0
	if int(mat.get_shader_parameter("layer")) == 3:
		instance.create_trimesh_collision()

func part(a: Vector3, b: Vector3, ra: float, rb: float, mat: ShaderMaterial) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = ra
	mesh.bottom_radius = rb
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 32
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	add_child(instance)
	instance.position = (a+b)*0.5
	instance.quaternion = Quaternion(Vector3.UP,(a-b).normalized())
	ellipsoid(a,Vector3.ONE*ra,mat)
	ellipsoid(b,Vector3.ONE*rb,mat)
	if int(mat.get_shader_parameter("layer")) == 3:
		instance.create_trimesh_collision()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		yaw -= event.relative.x*0.008
		pitch = clampf(pitch + event.relative.y*0.008,-1.3,1.3)
		update_camera()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(1.0,zoom-0.25)
			update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(8.0,zoom+0.25)
			update_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT and wounds.size() < 32:
			var origin := camera.project_ray_origin(event.position)
			var ray := camera.project_ray_normal(event.position)
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+ray*20.0))
			if not hit.is_empty():
				var p: Vector3 = hit.position
				wounds.append(Vector4(p.x,p.y,p.z,depth))
				ages.append(0.0)
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		wounds.clear()
		ages.clear()

func _process(delta: float) -> void:
	for i in range(ages.size()-1,-1,-1):
		ages[i] += delta
		if ages[i] >= duration:
			ages.remove_at(i)
			wounds.remove_at(i)
	var packed := PackedVector4Array()
	var progress := PackedFloat32Array()
	for i in range(32):
		packed.append(wounds[i] if i < wounds.size() else Vector4.ZERO)
		progress.append(clampf(ages[i]/duration,0.0,1.0) if i < ages.size() else 1.0)
	for mat in layers:
		mat.set_shader_parameter("wounds", packed)
		mat.set_shader_parameter("progress", progress)
		mat.set_shader_parameter("wound_count", wounds.size())
	status.text = "Regeneration lab | LMB: damage | RMB: orbit | Wheel: zoom | R: reset\nWounds: %d / 32 | Duration: %.1fs | FPS: %d" % [wounds.size(),duration,Engine.get_frames_per_second()]
