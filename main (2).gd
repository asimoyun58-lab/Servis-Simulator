extends Node3D

# Türkiye Servis Simülatör - geliştirilmiş oynanabilir prototip.
# Araç ve çevre modelleri bu aşamada basit geometrilerden oluşur.

const SAVE_PATH := "user://turkiye_servis_kayit.cfg"
const MAX_SPEED := 32.0
const ACCELERATION := 10.5
const BRAKE_POWER := 20.0
const FRICTION := 2.8
const REWARD_TL := 1000
const REWARD_GOLD := 2

var vehicle: CharacterBody3D
var camera_3d: Camera3D
var money := 50000
var gold := 0
var completed_trips := 0
var total_km := 0.0
var speed := 0.0
var steering := 0.0
var mission_state := 0
var manual_gear := false
var gear := 1
var camera_inside := false
var horn_time := 0.0
var held := {"gas": false, "brake": false, "left": false, "right": false}
var start_position := Vector3(0, 0.25, 25)
var last_position := Vector3.ZERO

var money_label: Label
var speed_label: Label
var mission_label: Label
var status_label: Label
var gear_button: Button
var camera_button: Button
var traffic_option: OptionButton
var distance_label: Label

func _ready() -> void:
	_load_game()
	_build_world()
	_build_vehicle()
	_build_camera()
	_build_ui()
	last_position = vehicle.global_position
	_update_hud()
	_set_status("İlk seferine hoş geldin! Sarı durağa git.")

func _physics_process(delta: float) -> void:
	_drive(delta)
	_update_camera(delta)
	_update_distance()
	_check_mission()
	_update_hud()
	if horn_time > 0.0:
		horn_time -= delta

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.82, 0.9)
	env.ambient_light_energy = 0.85
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.25
	add_child(sun)

	_add_box("Çim alan", Vector3(0, -0.65, 0), Vector3(180, 1, 180), Color(0.25, 0.43, 0.27))
	_add_box("Asfalt yol", Vector3(0, -0.05, 0), Vector3(14, 0.1, 150), Color(0.12, 0.13, 0.15))
	_add_box("Orta yol çizgisi", Vector3(0, 0.015, 0), Vector3(0.13, 0.025, 150), Color(0.92, 0.82, 0.53))
	for z in range(-68, 75, 12):
		_add_box("Kesik yol çizgisi", Vector3(0, 0.035, z), Vector3(0.2, 0.035, 5.5), Color(0.95, 0.92, 0.78))
	for side in [-1.0, 1.0]:
		_add_box("Kaldırım", Vector3(side * 8.2, 0.05, 0), Vector3(2.2, 0.25, 150), Color(0.52, 0.51, 0.47))
		_add_box("Bordür", Vector3(side * 7.05, 0.17, 0), Vector3(0.18, 0.25, 150), Color(0.83, 0.82, 0.75))
		for i in range(9):
			var z := -62.0 + float(i) * 15.0 + (3.0 if side > 0 else 0.0)
			var h := 7.0 + float(i % 3) * 2.2
			var building_color := Color(0.72, 0.61, 0.49) if side < 0 else Color(0.65, 0.70, 0.75)
			_add_box("Apartman", Vector3(side * 16.0, h / 2.0, z), Vector3(8.0, h, 9.0), building_color)
			for floor in range(1, int(h / 2.5)):
				for wx in [-1.8, 1.8]:
					var window := _add_box("Pencere", Vector3(side * 16.0 + wx, float(floor) * 2.2, z - 4.56), Vector3(1.0, 0.9, 0.08), Color(0.18, 0.32, 0.42))
	_add_box("Durak zemini", Vector3(5.1, 0.12, -22), Vector3(5, 0.25, 7), Color(0.42, 0.43, 0.42))
	_add_box("Sarı durak işareti", Vector3(5.1, 1.1, -22), Vector3(1.2, 2.2, 1.2), Color(0.98, 0.68, 0.05))
	_add_box("Terminal alanı", Vector3(17, 0.12, 49), Vector3(27, 0.25, 24), Color(0.35, 0.38, 0.4))
	_add_box("Terminal binası", Vector3(18, 3.2, 60), Vector3(19, 6.4, 3.5), Color(0.78, 0.77, 0.68))
	_add_box("Yeşil terminal işareti", Vector3(5.1, 1.1, 48), Vector3(1.3, 2.2, 1.3), Color(0.08, 0.78, 0.34))
	_add_box("Durak tabelası", Vector3(5.1, 2.6, -22), Vector3(2.8, 0.55, 0.12), Color(0.08, 0.25, 0.48))
	_add_box("Terminal tabelası", Vector3(18, 6.8, 58), Vector3(5, 0.8, 0.18), Color(0.08, 0.25, 0.48))

func _add_box(n: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi

func _build_vehicle() -> void:
	vehicle = CharacterBody3D.new()
	vehicle.name = "ServisAraci"
	vehicle.position = start_position
	add_child(vehicle)

	_add_vehicle_box("Gövde", Vector3(0, 1.35, 0), Vector3(2.55, 2.45, 5.4), Color(0.88, 0.88, 0.83))
	_add_vehicle_box("Tavan", Vector3(0, 2.65, 0.1), Vector3(2.5, 0.18, 5.25), Color(0.92, 0.91, 0.86))
	_add_vehicle_box("Ön cam", Vector3(0, 2.0, -2.73), Vector3(2.12, 0.95, 0.07), Color(0.12, 0.25, 0.34, 0.88), true)
	_add_vehicle_box("Arka cam", Vector3(0, 2.0, 2.73), Vector3(2.12, 0.9, 0.07), Color(0.12, 0.25, 0.34, 0.88), true)
	_add_vehicle_box("Ön tampon", Vector3(0, 0.55, -2.78), Vector3(2.5, 0.35, 0.22), Color(0.18, 0.18, 0.19))
	for x in [-1.0, 1.0]:
		_add_vehicle_box("Far", Vector3(x, 1.05, -2.84), Vector3(0.42, 0.25, 0.08), Color(1.0, 0.92, 0.63))
		_add_vehicle_box("Ayna", Vector3(x * 1.42, 1.95, -1.8), Vector3(0.25, 0.22, 0.5), Color(0.12, 0.15, 0.18))
	for x in [-1.32, 1.32]:
		for z in [-1.75, 1.75]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.48
			cyl.bottom_radius = 0.48
			cyl.height = 0.3
			wheel.mesh = cyl
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.55, z)
			var wm := StandardMaterial3D.new()
			wm.albedo_color = Color(0.055, 0.055, 0.06)
			wheel.material_override = wm
			vehicle.add_child(wheel)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.55, 2.45, 5.4)
	collision.shape = shape
	collision.position.y = 1.35
	vehicle.add_child(collision)

func _add_vehicle_box(n: String, pos: Vector3, size: Vector3, color: Color, transparent := false) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.position = pos
	vehicle.add_child(mi)

func _build_camera() -> void:
	camera_3d = Camera3D.new()
	camera_3d.current = true
	camera_3d.fov = 72
	add_child(camera_3d)
	_update_camera(1.0)

func _drive(delta: float) -> void:
	var gas: bool = held["gas"] or Input.is_action_pressed("ui_up")
	var brake: bool = held["brake"] or Input.is_action_pressed("ui_down")
	var left: bool = held["left"] or Input.is_action_pressed("ui_left")
	var right: bool = held["right"] or Input.is_action_pressed("ui_right")

	var accel := 0.0
	if gas:
		accel += ACCELERATION * (1.0 if not manual_gear or gear > 0 else -0.35)
	if brake:
		accel -= BRAKE_POWER
	speed = clamp(speed + accel * delta, -5.0, _gear_speed_limit())
	if not gas and not brake:
		speed = move_toward(speed, 0.0, FRICTION * delta)
	if manual_gear and gear == 0:
		speed = move_toward(speed, 0.0, 10.0 * delta)

	var steer_input := float(left) - float(right)
	steering = move_toward(steering, steer_input, delta * 3.2)
	var steer_strength: float = clampf(absf(speed) / 8.0, 0.15, 1.0)
	if abs(speed) > 0.2:
		vehicle.rotation.y += steering * steer_strength * sign(speed) * delta * 0.72

	var forward := -vehicle.global_transform.basis.z
	vehicle.velocity.x = forward.x * speed
	vehicle.velocity.z = forward.z * speed
	vehicle.velocity.y = 0.0
	vehicle.move_and_slide()

func _gear_speed_limit() -> float:
	if not manual_gear:
		return MAX_SPEED
	return [0.0, 9.0, 16.0, 23.0, 29.0, 32.0][clamp(gear, 0, 5)]

func _update_camera(delta: float) -> void:
	if not is_instance_valid(vehicle):
		return
	var target: Vector3
	if camera_inside:
		target = vehicle.global_position + vehicle.global_transform.basis * Vector3(0, 2.15, -0.8)
		camera_3d.global_position = camera_3d.global_position.lerp(target, delta * 8.0)
		camera_3d.global_rotation = vehicle.global_rotation
	else:
		target = vehicle.global_position + vehicle.global_transform.basis * Vector3(0, 5.8, 10.5)
		camera_3d.global_position = camera_3d.global_position.lerp(target, delta * 4.0)
		camera_3d.look_at(vehicle.global_position + Vector3(0, 1.1, 0), Vector3.UP)

func _update_distance() -> void:
	if is_instance_valid(vehicle):
		total_km += last_position.distance_to(vehicle.global_position) / 1000.0
		last_position = vehicle.global_position

func _check_mission() -> void:
	if mission_state == 0 and vehicle.global_position.distance_to(Vector3(5.1, 0.25, -22)) < 7.0:
		mission_state = 1
		_set_status("Yolcu alındı! Şimdi yeşil terminale git.")
	elif mission_state == 1 and vehicle.global_position.distance_to(Vector3(5.1, 0.25, 48)) < 9.0:
		mission_state = 2
		money += REWARD_TL
		gold += REWARD_GOLD
		completed_trips += 1
		_save_game()
		_set_status("Sefer tamamlandı! +1.000 TL ve +2 altın kazandın.")
		mission_label.text = "Görev tamamlandı. Yeni sefer butonuna bas."

func _new_trip() -> void:
	mission_state = 0
	vehicle.global_position = start_position
	vehicle.rotation = Vector3.ZERO
	vehicle.velocity = Vector3.ZERO
	speed = 0.0
	steering = 0.0
	last_position = vehicle.global_position
	_set_status("Yeni sefer başladı. Sarı durağa git.")

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var panel := PanelContainer.new()
	panel.position = Vector2(16, 14)
	panel.custom_minimum_size = Vector2(330, 138)
	root.add_child(panel)
	var vbox := VBoxContainer.new()
	panel.add_child(vbox)
	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size", 21)
	vbox.add_child(money_label)
	speed_label = Label.new()
	speed_label.add_theme_font_size_override("font_size", 25)
	vbox.add_child(speed_label)
	distance_label = Label.new()
	vbox.add_child(distance_label)
	mission_label = Label.new()
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(mission_label)

	status_label = Label.new()
	status_label.position = Vector2(370, 24)
	status_label.custom_minimum_size = Vector2(550, 45)
	status_label.add_theme_font_size_override("font_size", 20)
	root.add_child(status_label)

	gear_button = Button.new()
	gear_button.text = "VİTES: OTOMATİK"
	gear_button.position = Vector2(1020, 16)
	gear_button.custom_minimum_size = Vector2(235, 52)
	gear_button.pressed.connect(_toggle_gear_mode)
	root.add_child(gear_button)

	camera_button = Button.new()
	camera_button.text = "KAMERA: DIŞ"
	camera_button.position = Vector2(1020, 78)
	camera_button.custom_minimum_size = Vector2(235, 48)
	camera_button.pressed.connect(_toggle_camera)
	root.add_child(camera_button)

	var new_trip_button := Button.new()
	new_trip_button.text = "YENİ SEFER"
	new_trip_button.position = Vector2(18, 165)
	new_trip_button.custom_minimum_size = Vector2(150, 48)
	new_trip_button.pressed.connect(_new_trip)
	root.add_child(new_trip_button)

	var save_button := Button.new()
	save_button.text = "KAYDET"
	save_button.position = Vector2(180, 165)
	save_button.custom_minimum_size = Vector2(125, 48)
	save_button.pressed.connect(func():
		_save_game()
		_set_status("Oyun kaydedildi.")
	)
	root.add_child(save_button)

	_add_hold_button(root, "◀ SOL", Vector2(30, 565), "left", Vector2(105, 95))
	_add_hold_button(root, "SAĞ ▶", Vector2(145, 565), "right", Vector2(105, 95))
	_add_hold_button(root, "GAZ", Vector2(1090, 565), "gas", Vector2(105, 95))
	_add_hold_button(root, "FREN", Vector2(970, 565), "brake", Vector2(105, 95))

	var horn_button := Button.new()
	horn_button.text = "KORNA"
	horn_button.position = Vector2(845, 575)
	horn_button.custom_minimum_size = Vector2(110, 75)
	horn_button.pressed.connect(func(): _set_status("Korna! (Ses efekti sonraki aşamada eklenecek.)"))
	root.add_child(horn_button)

	var gear_down := Button.new()
	gear_down.text = "VİTES -"
	gear_down.position = Vector2(845, 485)
	gear_down.custom_minimum_size = Vector2(110, 55)
	gear_down.pressed.connect(func(): _change_gear(-1))
	root.add_child(gear_down)
	var gear_up := Button.new()
	gear_up.text = "VİTES +"
	gear_up.position = Vector2(970, 485)
	gear_up.custom_minimum_size = Vector2(110, 55)
	gear_up.pressed.connect(func(): _change_gear(1))
	root.add_child(gear_up)

	var traffic_label := Label.new()
	traffic_label.text = "Trafik:"
	traffic_label.position = Vector2(18, 225)
	root.add_child(traffic_label)
	traffic_option = OptionButton.new()
	traffic_option.position = Vector2(78, 215)
	traffic_option.custom_minimum_size = Vector2(180, 42)
	for item in ["Çok az", "Az", "Orta", "Yoğun", "Çok yoğun"]:
		traffic_option.add_item(item)
	traffic_option.select(2)
	traffic_option.item_selected.connect(func(index: int):
		_set_status("Trafik ayarı: " + traffic_option.get_item_text(index) + ". Trafik araçları sonraki aşamada eklenecek.")
	)
	root.add_child(traffic_option)

func _add_hold_button(parent: Control, title: String, pos: Vector2, key: String, size: Vector2) -> void:
	var button := Button.new()
	button.text = title
	button.position = pos
	button.custom_minimum_size = size
	button.button_down.connect(func(): held[key] = true)
	button.button_up.connect(func(): held[key] = false)
	button.mouse_exited.connect(func(): held[key] = false)
	parent.add_child(button)

func _toggle_gear_mode() -> void:
	manual_gear = not manual_gear
	if not manual_gear:
		gear = 1
	gear_button.text = "VİTES: MANUEL" if manual_gear else "VİTES: OTOMATİK"
	_set_status("Manuel vites açıldı." if manual_gear else "Otomatik vites açıldı.")

func _change_gear(amount: int) -> void:
	if manual_gear:
		gear = clamp(gear + amount, 0, 5)
		_set_status("Vites: " + ("N" if gear == 0 else str(gear)))
	else:
		_set_status("Vites değiştirmek için manuel modu aç.")

func _toggle_camera() -> void:
	camera_inside = not camera_inside
	camera_button.text = "KAMERA: İÇ" if camera_inside else "KAMERA: DIŞ"

func _update_hud() -> void:
	if money_label:
		money_label.text = "Para: ₺%d     Altın: %d     Sefer: %d" % [money, gold, completed_trips]
	if speed_label:
		speed_label.text = "%d km/sa" % int(abs(speed) * 3.6)
	if distance_label:
		distance_label.text = "Toplam yol: %.2f km" % total_km
	if mission_label and mission_state < 2:
		mission_label.text = "Görev: " + ("Sarı durağa git, yolcuyu al." if mission_state == 0 else "Yeşil terminale git, yolcuyu indir.")

func _set_status(message: String) -> void:
	if status_label:
		status_label.text = message

func _save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "money", money)
	cfg.set_value("player", "gold", gold)
	cfg.set_value("player", "trips", completed_trips)
	cfg.set_value("player", "total_km", total_km)
	cfg.save(SAVE_PATH)

func _load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		money = int(cfg.get_value("player", "money", 50000))
		gold = int(cfg.get_value("player", "gold", 0))
		completed_trips = int(cfg.get_value("player", "trips", 0))
		total_km = float(cfg.get_value("player", "total_km", 0.0))
