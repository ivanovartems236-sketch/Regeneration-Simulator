extends Node3D
# First laboratory: procedural layered forearm, localized shader wounds.
var layers: Array[ShaderMaterial] = []
var wounds: Array[Vector4] = []
var ages: Array[float] = []
var duration := 3.0
var camera: Camera3D
var status: Label
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(3, 2, 4)
	camera.look_at(Vector3.ZERO)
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
	make_layer(0.13, Color("#b5c3cf"), 0)
	make_layer(0.22, Color("#a65c60"), 1)
	make_layer(0.25, Color("#dfbc8e"), 2)
	make_layer(0.28, Color("#c99879"), 3)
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

func make_layer(radius: float, color: Color, index: int) -> void:
	var instance := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = 1.8 + radius
	mesh.radial_segments = 64
	mesh.rings = 32
	instance.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://tissue.gdshader")
	mat.set_shader_parameter("tissue_color", color)
	mat.set_shader_parameter("layer", index)
	instance.material_override = mat
	add_child(instance)
	layers.append(mat)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var origin := camera.project_ray_origin(event.position)
		var ray := camera.project_ray_normal(event.position)
		# Analytic intersection with the central cylindrical section.
		var a := ray.x * ray.x + ray.z * ray.z
		if a < 0.00001:
			return
		var b := 2.0 * (origin.x * ray.x + origin.z * ray.z)
		var c := origin.x * origin.x + origin.z * origin.z - 0.28 * 0.28
		var d := b*b - 4.0*a*c
		if d < 0.0:
			return
		var t := (-b - sqrt(d))/(2.0*a)
		var p := origin + ray*t
		if t > 0.0 and abs(p.y) < 0.7 and wounds.size() < 32:
			wounds.append(Vector4(p.x,p.y,p.z,0.16))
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
	status.text = "Regeneration lab | Click forearm | R: reset\nWounds: %d / 32 | Duration: %.1fs | FPS: %d" % [wounds.size(),duration,Engine.get_frames_per_second()]
