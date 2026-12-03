extends Node3D
## The house. Four rooms, one floor, and enough room to walk.
##
## docs/prologue.md -- "a SMALL house: four rooms, one floor." The old build
## was 9 x 6.4 m with a 1.2 m hallway. That is a corridor, not a house, and it
## made the player clip every doorframe. The source layout is 12 x 8 m; the
## scene scales the House node 1.4x, so the world is 16.8 x 11.2 m with a
## 2.24 m hallway, 1.4 m doors and a 4.06 m ceiling. The player stays
## child-sized, which is the point: a child in an adult house.
##
## Playtest fixes:
##  - all four rooms have a full outer wall and a 1 m door (the old 0.9 m door
##    with a 0.6 m capsule left only 15 cm of clearance and felt broken)
##  - every doorway is on the centre of a wall segment, so the player can walk
##    straight through without strafing
##  - skirting, trim and doorframes are visual only; they never block
##
## Atmosphere: ambient is almost black. Every room has one warm practical and
## one cold source (streetlight or window), and the only shadow map in the
## game belongs to the torch. Colour is the room sign: blue bedroom, amber
## hall, peach birthday room, sick green kitchen.

const H := 2.9
const T := 0.14
const DOOR_W := 1.0
const DOOR_H := 2.15

const BED_X0 := 0.0
const BED_X1 := 4.8
const BED_Z0 := 0.0
const BED_Z1 := 4.2

const HALL_X0 := 4.8
const HALL_X1 := 6.4
const HALL_Z1 := 5.8

const LIVE_X0 := 6.4
const LIVE_X1 := 12.0
const LIVE_Z0 := 0.0
const LIVE_Z1 := 5.4

const KITCHEN_Z0 := 5.4
const KITCHEN_Z1 := 8.0

const TOTAL_X0 := 0.0
const TOTAL_X1 := 12.0
const TOTAL_Z0 := 0.0
const TOTAL_Z1 := 8.0

const BED_COLOUR := Color(0.28, 0.34, 0.46)
const BED_STRIPE := Color(0.32, 0.39, 0.51)
const HALL_COLOUR := Color(0.48, 0.40, 0.30)
const LIVE_COLOUR := Color(0.58, 0.44, 0.32)
const KITCH_COLOUR := Color(0.34, 0.44, 0.38)
const FLOOR_COLOUR := Color(0.20, 0.13, 0.09)
const CEIL_COLOUR := Color(0.34, 0.32, 0.30)
const VOID_COLOUR := Color(0.28, 0.26, 0.24)
const TRIM := Color(0.62, 0.58, 0.50)
const DADO := Color(0.37, 0.29, 0.21)
const DADO_LIGHT := Color(0.44, 0.35, 0.25)

var _street_spot: SpotLight3D
var _hall_omni: OmniLight3D
var _hall_far: OmniLight3D
var _living_omni: OmniLight3D
var _lamp_omni: OmniLight3D
var _floor_lamp: OmniLight3D
var _fluor: OmniLight3D
var _leak_omni: OmniLight3D
var _door_hinge: Node3D

var _dread := false
var _midnight := false


func _ready() -> void:
	_floor()
	_bedroom()
	_hallway()
	_living_room()
	_kitchen()
	_decor()
	_skirting()
	_door_trim_all()
	_lights()


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001

	if _street_spot != null:
		var base := 1.25 if _midnight else 2.45
		_street_spot.light_energy = base + sin(t * 0.7) * 0.20
		_street_spot.position.x = 2.0 + sin(t * 0.21) * 0.16

	if _dread and _door_hinge != null:
		_door_hinge.rotation.y = -0.040 + sin(t * 1.15) * 0.014

	if _fluor != null:
		var cycle := fmod(t, 11.0)
		var f := 1.0
		if cycle > 9.6 and cycle < 9.75:
			f = 0.15
		elif cycle > 10.1 and cycle < 10.2:
			f = 0.35
		_fluor.light_energy = (0.0 if _midnight else 0.58) * f

	if _hall_omni != null:
		var hc := fmod(t, 13.0)
		var hf := 1.0
		if hc > 11.20 and hc < 11.28:
			hf = 0.30
		elif hc > 11.44 and hc < 11.50:
			hf = 0.55
		_hall_omni.light_energy = 0.0 if _midnight else 0.66 * hf

	if _leak_omni != null:
		_leak_omni.light_energy = 0.24 + sin(t * 0.37) * 0.03


func set_wardrobe_dread(on: bool) -> void:
	_dread = on
	if not on and _door_hinge != null:
		_door_hinge.rotation.y = 0.0


func set_midnight(on: bool) -> void:
	_midnight = on
	for l in [_hall_omni, _hall_far, _living_omni, _lamp_omni, _floor_lamp]:
		if l == null:
			continue
		var light := l as OmniLight3D
		var base := float(light.get_meta("base_energy", light.light_energy))
		var target := 0.04 if on else base
		var tw := create_tween()
		tw.tween_property(light, "light_energy", target, 2.0)


# ---------------------------------------------------------------- shell

func _add_wall(pos: Vector3, size: Vector3, col: Color) -> void:
	var wall_script: Script = preload("res://src/world/wall.gd")
	var w: Node3D = wall_script.new()
	w.set("width", size.x)
	w.set("height", size.y)
	w.set("thickness", size.z)
	w.set("colour", col)
	w.position = pos
	w.rotation.y = 0.0
	add_child(w)


func _floor() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(TOTAL_X1 - TOTAL_X0, TOTAL_Z1 - TOTAL_Z0)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(6.0, 0.0, 4.0)
	mi.material_override = _mat(FLOOR_COLOUR)
	add_child(mi)

	var fbody := StaticBody3D.new()
	fbody.position = Vector3(6.0, -0.25, 4.0)
	var fcol := CollisionShape3D.new()
	var fshape := BoxShape3D.new()
	fshape.size = Vector3(12.0, 0.5, 8.0)
	fcol.shape = fshape
	fbody.add_child(fcol)
	add_child(fbody)

	var cm := BoxMesh.new()
	cm.size = Vector3(12.0, 0.1, 8.0)
	var ceil := MeshInstance3D.new()
	ceil.mesh = cm
	ceil.position = Vector3(6.0, H, 4.0)
	ceil.material_override = _mat(CEIL_COLOUR)
	add_child(ceil)

	var board := Color(0.15, 0.095, 0.070)
	for i in range(22):
		var z := 0.18 + i * 0.36
		_box(Vector3(6.0, 0.004, z), Vector3(12.0, 0.006, 0.012), board)


func _wall_with_door(origin: Vector3, along_z: bool, door_center: float,
		span: float, col: Color) -> void:
	var lo := (origin.z - span * 0.5) if along_z else (origin.x - span * 0.5)
	var hi := (origin.z + span * 0.5) if along_z else (origin.x + span * 0.5)
	var dc := clampf(door_center, lo + DOOR_W * 0.5, hi - DOOR_W * 0.5)
	var d0 := dc - DOOR_W * 0.5
	var d1 := dc + DOOR_W * 0.5

	if d0 > lo + 0.001:
		var seg := d0 - lo
		if along_z:
			_add_wall(Vector3(origin.x, H * 0.5, lo + seg * 0.5), Vector3(T, H, seg), col)
		else:
			_add_wall(Vector3(lo + seg * 0.5, H * 0.5, origin.z), Vector3(seg, H, T), col)

	if hi > d1 + 0.001:
		var seg := hi - d1
		if along_z:
			_add_wall(Vector3(origin.x, H * 0.5, d1 + seg * 0.5), Vector3(T, H, seg), col)
		else:
			_add_wall(Vector3(d1 + seg * 0.5, H * 0.5, origin.z), Vector3(seg, H, T), col)

	var lintel_y := DOOR_H + (H - DOOR_H) * 0.5
	if along_z:
		_add_wall(Vector3(origin.x, lintel_y, dc), Vector3(T, H - DOOR_H, DOOR_W), col)
	else:
		_add_wall(Vector3(dc, lintel_y, origin.z), Vector3(DOOR_W, H - DOOR_H, T), col)


func _bedroom() -> void:
	_add_wall(Vector3(2.4, H * 0.5, -T * 0.5), Vector3(4.8, H, T), BED_COLOUR)
	_add_wall(Vector3(-T * 0.5, H * 0.5, 2.1), Vector3(T, H, 4.2), BED_COLOUR)
	_add_wall(Vector3(2.4, H * 0.5, BED_Z1 + T * 0.5), Vector3(4.8, H, T), BED_COLOUR)
	# Door to the hall, dead centre of the wall at z = 2.2.
	_wall_with_door(Vector3(HALL_X0 - T * 0.5, 0.0, 2.1), true, 2.2, 4.2, BED_COLOUR)

	# Striped wallpaper: the room should read as a child's bedroom, not a box.
	for i in range(10):
		var z := 0.33 + i * 0.40
		_box(Vector3(0.068, H * 0.5, z), Vector3(0.014, H - 0.35, 0.055), BED_STRIPE)
	for i in range(9):
		var x := 0.30 + i * 0.50
		_box(Vector3(x, H * 0.5, 0.068), Vector3(0.055, H - 0.35, 0.014), BED_STRIPE)

	# Cornice.
	_box(Vector3(2.4, H - 0.07, 0.07), Vector3(4.8, 0.09, 0.05), TRIM)
	_box(Vector3(2.4, H - 0.07, BED_Z1 - 0.07), Vector3(4.8, 0.09, 0.05), TRIM)
	_box(Vector3(0.07, H - 0.07, 2.1), Vector3(0.05, 0.09, 4.2), TRIM)
	_box(Vector3(BED_X1 - 0.07, H - 0.07, 2.1), Vector3(0.05, 0.09, 4.2), TRIM)

	# Bed. Larger than before: a child's bed, not a shelf.
	_box(Vector3(1.10, 0.22, 2.70), Vector3(1.32, 0.44, 2.20), Color(0.30, 0.20, 0.14))
	_box(Vector3(1.10, 0.48, 2.70), Vector3(1.24, 0.16, 2.10), Color(0.72, 0.69, 0.64))
	_box(Vector3(1.10, 0.565, 2.90), Vector3(1.24, 0.06, 1.56), Color(0.20, 0.31, 0.46))
	_box(Vector3(1.10, 0.605, 3.10), Vector3(1.10, 0.045, 0.34), Color(0.30, 0.42, 0.58))
	_box(Vector3(1.10, 0.640, 3.58), Vector3(0.72, 0.13, 0.34), Color(0.86, 0.83, 0.76))
	_box(Vector3(1.10, 0.690, 3.40), Vector3(0.62, 0.10, 0.28), Color(0.90, 0.87, 0.80))
	_box(Vector3(1.10, 0.66, 3.85), Vector3(1.42, 1.32, 0.10), Color(0.28, 0.18, 0.13))
	_box(Vector3(1.10, 0.40, 1.55), Vector3(1.42, 0.80, 0.09), Color(0.28, 0.18, 0.13))
	_collider(Vector3(1.10, 0.32, 2.70), Vector3(1.32, 0.64, 2.20))
	var bed := _box(Vector3(1.10, 0.25, 2.70), Vector3(1.32, 0.50, 2.20),
		Color(0.72, 0.70, 0.68))
	bed.name = "Bed"

	# Nightstand + clock. The clock faces -Z, the side the child sits up on.
	_box(Vector3(2.40, 0.28, 3.60), Vector3(0.50, 0.56, 0.46), Color(0.42, 0.31, 0.22))
	_box(Vector3(2.40, 0.57, 3.60), Vector3(0.54, 0.03, 0.50), Color(0.50, 0.38, 0.27))
	_collider(Vector3(2.40, 0.28, 3.60), Vector3(0.50, 0.56, 0.46))

	# Wardrobe. 2.9 m tall in a 2.9 m room: still slightly too tall.
	var wd := _box(Vector3(4.05, 1.45, 1.20), Vector3(1.40, 2.90, 0.80),
		Color(0.31, 0.24, 0.18))
	wd.name = "Wardrobe"
	_collider(Vector3(4.05, 1.45, 1.20), Vector3(1.40, 2.90, 0.80))
	_box(Vector3(4.05, 0.05, 1.20), Vector3(1.48, 0.10, 0.88), Color(0.22, 0.16, 0.12))
	_box(Vector3(4.05, 2.93, 1.20), Vector3(1.50, 0.10, 0.90), Color(0.36, 0.28, 0.21))
	_box(Vector3(3.37, 1.48, 1.60), Vector3(0.06, 2.78, 0.04), Color(0.40, 0.31, 0.23))
	_box(Vector3(4.73, 1.48, 1.60), Vector3(0.06, 2.78, 0.04), Color(0.40, 0.31, 0.23))

	# Door hinged on the right so it opens toward the east wall, away from
	# the player's line of sight to Wren.
	var hinge := Node3D.new()
	hinge.name = "WardrobeDoor"
	hinge.position = Vector3(0.70, 0.0, 0.40)
	wd.add_child(hinge)
	_door_hinge = hinge
	_box(Vector3(-0.67, 0.0, 0.0), Vector3(1.34, 2.72, 0.06),
		Color(0.35, 0.27, 0.20), 0.0, hinge)
	_box(Vector3(-0.67, 0.66, 0.04), Vector3(0.98, 0.92, 0.02),
		Color(0.40, 0.31, 0.23), 0.0, hinge)
	_box(Vector3(-0.67, -0.56, 0.04), Vector3(0.98, 1.00, 0.02),
		Color(0.40, 0.31, 0.23), 0.0, hinge)
	_sphere(Vector3(-1.16, 0.0, 0.06), 0.040, Color(0.70, 0.56, 0.26), hinge)


func _hallway() -> void:
	_add_wall(Vector3(5.60, H * 0.5, -T * 0.5), Vector3(1.60, H, T), HALL_COLOUR)
	_add_wall(Vector3(HALL_X0 - T * 0.5, H * 0.5, 5.00),
		Vector3(T, H, 1.60), HALL_COLOUR)
	_wall_with_door(Vector3(HALL_X1 - T * 0.5, 0.0, 2.90), true, 2.80, 5.80,
		HALL_COLOUR)
	_add_wall(Vector3(5.60, H * 0.5, HALL_Z1 + T * 0.5),
		Vector3(1.60, H, T), HALL_COLOUR)

	# Mum's door: closed, dark wood, one warm line of light underneath.
	_box(Vector3(5.60, 1.05, HALL_Z1 - 0.03), Vector3(0.92, 2.10, 0.06),
		Color(0.24, 0.14, 0.09))
	_box(Vector3(5.60, 1.38, HALL_Z1 - 0.065), Vector3(0.62, 0.66, 0.02),
		Color(0.28, 0.17, 0.11))
	_box(Vector3(5.60, 0.55, HALL_Z1 - 0.065), Vector3(0.62, 0.78, 0.02),
		Color(0.28, 0.17, 0.11))
	_sphere(Vector3(5.95, 1.08, HALL_Z1 - 0.085), 0.042, Color(0.78, 0.60, 0.24))
	var leak := _glow_box(Vector3(5.60, 0.012, HALL_Z1 - 0.055),
		Vector3(0.94, 0.018, 0.035), Color(1.0, 0.74, 0.40))
	leak.name = "MumDoorLeak"

	# Wainscot.
	_wainscot_x(0.075, 4.88, 6.33, HALL_COLOUR)
	_wainscot_x(HALL_Z1 - 0.075, 4.88, 5.12, HALL_COLOUR)
	_wainscot_x(HALL_Z1 - 0.075, 6.08, 6.33, HALL_COLOUR)
	_wainscot_z(HALL_X0 + 0.075, 0.075, 1.68, HALL_COLOUR)
	_wainscot_z(HALL_X0 + 0.075, 2.72, HALL_Z1 - 0.08, HALL_COLOUR)
	_wainscot_z(HALL_X1 - 0.155, 0.075, 2.28, HALL_COLOUR)
	_wainscot_z(HALL_X1 - 0.155, 3.32, HALL_Z1 - 0.08, HALL_COLOUR)

	_box(Vector3(5.60, H - 0.07, 0.07), Vector3(1.60, 0.09, 0.05), TRIM)
	_box(Vector3(5.60, H - 0.07, HALL_Z1 - 0.07), Vector3(1.60, 0.09, 0.05), TRIM)


func _living_room() -> void:
	_add_wall(Vector3(9.20, H * 0.5, -T * 0.5), Vector3(5.60, H, T), LIVE_COLOUR)
	_add_wall(Vector3(LIVE_X1 + T * 0.5, H * 0.5, 2.70),
		Vector3(T, H, 5.40), LIVE_COLOUR)
	_wall_with_door(Vector3(9.20, 0.0, LIVE_Z1), false, 10.60, 5.60, LIVE_COLOUR)

	_wainscot_x(0.075, 6.48, 11.93, LIVE_COLOUR)
	_wainscot_z(LIVE_X0 + 0.075, 0.075, 2.28, LIVE_COLOUR)
	_wainscot_z(LIVE_X0 + 0.075, 3.32, LIVE_Z1 - 0.08, LIVE_COLOUR)
	_wainscot_z(LIVE_X1 - 0.075, 0.075, LIVE_Z1 - 0.08, LIVE_COLOUR)
	_wainscot_x(LIVE_Z1 - 0.075, 6.48, 10.08, LIVE_COLOUR)
	_wainscot_x(LIVE_Z1 - 0.075, 11.12, 11.93, LIVE_COLOUR)

	_box(Vector3(9.20, H - 0.07, 0.07), Vector3(5.60, 0.09, 0.05), TRIM)
	_box(Vector3(9.20, H - 0.07, LIVE_Z1 - 0.07), Vector3(5.60, 0.09, 0.05), TRIM)
	_box(Vector3(6.47, H - 0.07, 2.70), Vector3(0.05, 0.09, 5.40), TRIM)
	_box(Vector3(11.93, H - 0.07, 2.70), Vector3(0.05, 0.09, 5.40), TRIM)

	# THE CAKE TABLE.
	_box(Vector3(9.20, 0.76, 2.20), Vector3(1.80, 0.08, 0.95), Color(0.46, 0.33, 0.22))
	for sx in [-0.80, 0.80]:
		for sz in [-0.38, 0.38]:
			_box(Vector3(9.20 + sx, 0.38, 2.20 + sz), Vector3(0.08, 0.76, 0.08),
				Color(0.38, 0.26, 0.17))
	_collider(Vector3(9.20, 0.42, 2.20), Vector3(1.80, 0.84, 0.95))

	_box(Vector3(9.20, 0.815, 2.20), Vector3(1.92, 0.02, 1.06), Color(0.62, 0.56, 0.45))
	for sx in [-0.94, 0.94]:
		_box(Vector3(9.20 + sx, 0.52, 2.20), Vector3(0.02, 0.58, 1.06), Color(0.55, 0.49, 0.39))
	for sz in [-0.51, 0.51]:
		_box(Vector3(9.20, 0.52, 2.20 + sz), Vector3(1.92, 0.58, 0.02), Color(0.55, 0.49, 0.39))
	_box(Vector3(9.20, 0.828, 2.20), Vector3(0.48, 0.006, 1.06), Color(0.36, 0.12, 0.14))

	# Chair, pulled out, facing the table.
	_box(Vector3(9.20, 0.47, 2.98), Vector3(0.46, 0.05, 0.46), Color(0.44, 0.32, 0.22))
	for sx in [-0.18, 0.18]:
		for sz in [-0.18, 0.18]:
			_box(Vector3(9.20 + sx, 0.235, 2.98 + sz), Vector3(0.05, 0.47, 0.05),
				Color(0.36, 0.25, 0.17))
	_box(Vector3(9.20, 0.74, 3.18), Vector3(0.46, 0.50, 0.05), Color(0.44, 0.32, 0.22))
	_collider(Vector3(9.20, 0.35, 2.98), Vector3(0.46, 0.70, 0.46))

	# Cake: two tiers, icing, eleven candles.
	var cake := MeshInstance3D.new()
	var ckm := CylinderMesh.new()
	ckm.top_radius = 0.19
	ckm.bottom_radius = 0.19
	ckm.height = 0.16
	cake.mesh = ckm
	cake.position = Vector3(9.20, 0.895, 2.20)
	cake.material_override = _mat(Color(0.93, 0.87, 0.80))
	cake.name = "Cake"
	add_child(cake)
	var icing := MeshInstance3D.new()
	var icm := CylinderMesh.new()
	icm.top_radius = 0.195
	icm.bottom_radius = 0.195
	icm.height = 0.04
	icing.mesh = icm
	icing.position = Vector3(9.20, 0.99, 2.20)
	icing.material_override = _mat(Color(0.96, 0.78, 0.82))
	icing.name = "Icing"
	add_child(icing)
	_cyl(Vector3(9.20, 0.825, 2.20), 0.22, 0.18, 0.025, Color(0.74, 0.72, 0.66))
	_cyl(Vector3(9.20, 0.81, 2.20), 0.06, 0.09, 0.02, Color(0.68, 0.66, 0.60))

	for i in range(11):
		var cand := MeshInstance3D.new()
		var cmesh := CylinderMesh.new()
		cmesh.top_radius = 0.013
		cmesh.bottom_radius = 0.013
		cmesh.height = 0.11
		cand.mesh = cmesh
		var ang := TAU * i / 11.0
		cand.position = Vector3(9.20 + cos(ang) * 0.12, 1.04, 2.20 + sin(ang) * 0.12)
		cand.material_override = _mat(Color(0.94, 0.90, 0.72))
		add_child(cand)

	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.78, 0.32)
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.52, 0.13)
	flame_mat.emission_energy_multiplier = 2.4
	for i in range(11):
		var f := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.014
		sm.height = 0.030
		sm.radial_segments = 6
		sm.rings = 3
		f.mesh = sm
		var ang := TAU * i / 11.0
		f.position = Vector3(9.20 + cos(ang) * 0.12, 1.11, 2.20 + sin(ang) * 0.12)
		f.material_override = flame_mat
		add_child(f)

	# One place setting.
	_cyl(Vector3(8.70, 0.832, 2.56), 0.095, 0.085, 0.010, Color(0.74, 0.73, 0.70))
	_cyl(Vector3(8.70, 0.840, 2.56), 0.062, 0.075, 0.005, Color(0.62, 0.61, 0.59))
	_box(Vector3(8.56, 0.835, 2.56), Vector3(0.10, 0.005, 0.010), Color(0.60, 0.60, 0.62))
	_box(Vector3(8.515, 0.835, 2.56), Vector3(0.03, 0.005, 0.028), Color(0.60, 0.60, 0.62))
	_cyl(Vector3(8.86, 0.885, 2.52), 0.030, 0.024, 0.10, Color(0.52, 0.60, 0.66))

	# Presents.
	_box(Vector3(8.10, 0.12, 1.10), Vector3(0.36, 0.24, 0.36), Color(0.58, 0.14, 0.18))
	_box(Vector3(8.10, 0.25, 1.10), Vector3(0.38, 0.02, 0.05), Color(0.86, 0.75, 0.38))
	_box(Vector3(8.10, 0.25, 1.10), Vector3(0.05, 0.02, 0.38), Color(0.86, 0.75, 0.38))
	_box(Vector3(10.55, 0.10, 0.90), Vector3(0.32, 0.20, 0.32), Color(0.16, 0.34, 0.58))
	_box(Vector3(10.55, 0.21, 0.90), Vector3(0.05, 0.02, 0.34), Color(0.86, 0.75, 0.38))
	_box(Vector3(8.50, 0.08, 3.10), Vector3(0.26, 0.16, 0.26), Color(0.24, 0.50, 0.30))

	# Banner + bunting.
	_box(Vector3(9.20, 2.55, 0.05), Vector3(2.4, 0.36, 0.02), Color(0.42, 0.10, 0.13))
	var banner := Label3D.new()
	banner.text = "HAPPY BIRTHDAY"
	banner.font_size = 48
	banner.pixel_size = 0.005
	banner.modulate = Color(1.0, 0.86, 0.52)
	banner.shaded = false
	banner.position = Vector3(9.20, 2.55, 0.08)
	add_child(banner)

	var flag_cols := [Color(0.70, 0.16, 0.18), Color(0.84, 0.64, 0.18),
		Color(0.20, 0.44, 0.68), Color(0.24, 0.54, 0.33), Color(0.52, 0.28, 0.58)]
	_box(Vector3(9.20, 2.70, 0.07), Vector3(4.0, 0.015, 0.015), Color(0.82, 0.80, 0.72))
	for i in range(11):
		var flag := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.18, 0.22, 0.02)
		flag.mesh = prism
		flag.position = Vector3(7.4 + i * 0.36, 2.60, 0.07)
		flag.rotation.z = PI
		flag.material_override = _mat(flag_cols[i % flag_cols.size()])
		add_child(flag)

	# Balloons.
	var balloons := [
		[Vector3(7.9, 1.65, 1.20), Color(0.68, 0.14, 0.18)],
		[Vector3(8.5, 1.90, 0.85), Color(0.82, 0.62, 0.16)],
		[Vector3(10.0, 1.75, 0.90), Color(0.18, 0.38, 0.66)],
		[Vector3(10.7, 1.55, 1.20), Color(0.22, 0.50, 0.30)],
		[Vector3(8.3, 1.95, 1.45), Color(0.50, 0.26, 0.56)],
	]
	for b in balloons:
		var bp: Vector3 = b[0]
		_sphere(bp, 0.15, b[1])
		var string := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.004
		cm.bottom_radius = 0.004
		cm.height = 0.75
		string.mesh = cm
		string.position = bp - Vector3(0, 0.48, 0)
		string.material_override = _mat(Color(0.80, 0.78, 0.70))
		add_child(string)

	# Wall art: a landscape, a family photo, one green plant.
	_box(Vector3(11.93, 1.85, 2.0), Vector3(0.02, 0.58, 0.78), Color(0.62, 0.30, 0.22))
	_box(Vector3(11.92, 1.85, 2.0), Vector3(0.02, 0.44, 0.64), Color(0.78, 0.70, 0.54))
	_box(Vector3(11.90, 1.90, 2.0), Vector3(0.01, 0.20, 0.58), Color(0.38, 0.50, 0.62))
	_box(Vector3(11.90, 1.75, 2.0), Vector3(0.01, 0.14, 0.58), Color(0.22, 0.32, 0.22))
	_box(Vector3(11.88, 1.94, 2.20), Vector3(0.01, 0.07, 0.07), Color(0.72, 0.30, 0.22))
	_box(Vector3(6.47, 1.80, 3.80), Vector3(0.02, 0.42, 0.34), Color(0.22, 0.16, 0.11))
	_box(Vector3(6.48, 1.80, 3.80), Vector3(0.02, 0.32, 0.25), Color(0.10, 0.09, 0.08))
	_box(Vector3(11.40, 0.16, 4.90), Vector3(0.28, 0.32, 0.28), Color(0.40, 0.22, 0.14))
	_sphere(Vector3(11.40, 0.52, 4.90), 0.28, Color(0.16, 0.34, 0.19))

	# Sofa against the kitchen wall, facing the cake.
	_box(Vector3(9.20, 0.32, 4.92), Vector3(2.20, 0.42, 0.85), Color(0.16, 0.30, 0.29))
	_box(Vector3(9.20, 0.76, 5.24), Vector3(2.20, 0.58, 0.18), Color(0.16, 0.30, 0.29))
	_box(Vector3(8.18, 0.58, 4.92), Vector3(0.18, 0.64, 0.85), Color(0.19, 0.35, 0.33))
	_box(Vector3(10.22, 0.58, 4.92), Vector3(0.18, 0.64, 0.85), Color(0.19, 0.35, 0.33))
	_box(Vector3(8.80, 0.55, 4.86), Vector3(0.90, 0.14, 0.66), Color(0.24, 0.40, 0.38))
	_box(Vector3(9.60, 0.55, 4.86), Vector3(0.90, 0.14, 0.66), Color(0.24, 0.40, 0.38))
	_collider(Vector3(9.20, 0.40, 5.00), Vector3(2.20, 0.80, 0.85))

	# Coffee table, mug, book, rug.
	_box(Vector3(9.20, 0.31, 3.85), Vector3(1.20, 0.06, 0.60), Color(0.36, 0.24, 0.16))
	for sx in [-0.50, 0.50]:
		for sz in [-0.23, 0.23]:
			_box(Vector3(9.20 + sx, 0.155, 3.85 + sz), Vector3(0.05, 0.31, 0.05),
				Color(0.30, 0.20, 0.13))
	_collider(Vector3(9.20, 0.15, 3.85), Vector3(1.20, 0.31, 0.60))
	_cyl(Vector3(9.00, 0.36, 3.82), 0.045, 0.04, 0.08, Color(0.76, 0.74, 0.68))
	_box(Vector3(9.42, 0.35, 3.88), Vector3(0.20, 0.025, 0.14), Color(0.22, 0.34, 0.50))

	_box(Vector3(9.20, 0.010, 3.20), Vector3(3.2, 0.012, 2.2), Color(0.28, 0.14, 0.17))
	_box(Vector3(9.20, 0.013, 3.20), Vector3(2.9, 0.004, 1.9), Color(0.34, 0.19, 0.22))

	_ceiling_fixture(9.20, 2.60, 0.28, Color(1.0, 0.86, 0.60))


func _kitchen() -> void:
	_add_wall(Vector3(9.20, H * 0.5, KITCHEN_Z1 + T * 0.5),
		Vector3(5.60, H, T), KITCH_COLOUR)
	_add_wall(Vector3(LIVE_X1 + T * 0.5, H * 0.5, 6.70),
		Vector3(T, H, 2.60), KITCH_COLOUR)
	_add_wall(Vector3(LIVE_X0 - T * 0.5, H * 0.5, 6.70),
		Vector3(T, H, 2.60), KITCH_COLOUR)

	# Lino.
	_box(Vector3(9.20, 0.008, 6.70), Vector3(5.46, 0.010, 2.46), Color(0.30, 0.36, 0.33))
	for i in range(10):
		var x := 6.55 + i * 0.55
		_box(Vector3(x, 0.012, 6.70), Vector3(0.012, 0.002, 2.46), Color(0.24, 0.30, 0.28))

	# Backsplash.
	for i in range(13):
		var x := 6.8 + i * 0.38
		_box(Vector3(x, 1.16, KITCHEN_Z1 - 0.075), Vector3(0.32, 0.32, 0.02),
			Color(0.44, 0.52, 0.46) if i % 2 == 0 else Color(0.38, 0.47, 0.41))

	# Counter along the south wall.
	_box(Vector3(9.40, 0.44, 7.60), Vector3(4.0, 0.88, 0.60), Color(0.34, 0.42, 0.37))
	_box(Vector3(9.40, 0.90, 7.60), Vector3(4.06, 0.05, 0.64), Color(0.62, 0.63, 0.57))
	_collider(Vector3(9.40, 0.44, 7.60), Vector3(4.0, 0.88, 0.60))
	for i in range(5):
		var x := 7.70 + i * 0.82
		_box(Vector3(x, 0.46, 7.30), Vector3(0.74, 0.72, 0.02), Color(0.29, 0.36, 0.32))
		_box(Vector3(x + 0.28, 0.64, 7.28), Vector3(0.10, 0.02, 0.02), Color(0.60, 0.58, 0.50))
	_box(Vector3(9.40, 0.905, 7.52), Vector3(0.58, 0.02, 0.40), Color(0.15, 0.18, 0.18))
	_cyl(Vector3(9.40, 1.00, 7.74), 0.018, 0.018, 0.18, Color(0.58, 0.60, 0.60))
	_box(Vector3(9.40, 1.08, 7.66), Vector3(0.02, 0.02, 0.16), Color(0.58, 0.60, 0.60))
	_cyl(Vector3(8.30, 0.98, 7.52), 0.09, 0.11, 0.16, Color(0.70, 0.71, 0.68))
	_box(Vector3(8.30, 1.07, 7.63), Vector3(0.04, 0.04, 0.05), Color(0.30, 0.30, 0.30))
	_cyl(Vector3(10.00, 0.96, 7.50), 0.045, 0.04, 0.09, Color(0.80, 0.78, 0.70))
	_cyl(Vector3(10.12, 0.96, 7.42), 0.045, 0.04, 0.09, Color(0.72, 0.52, 0.50))
	_box(Vector3(10.70, 0.98, 7.48), Vector3(0.24, 0.10, 0.26), Color(0.55, 0.56, 0.54))

	# Upper cabinets.
	_box(Vector3(9.30, 2.10, 7.82), Vector3(2.6, 0.62, 0.24), Color(0.30, 0.38, 0.33))
	_box(Vector3(9.30, 1.78, 7.70), Vector3(2.6, 0.04, 0.02), Color(0.58, 0.56, 0.48))

	# Fridge.
	_box(Vector3(6.95, 0.92, 7.45), Vector3(0.75, 1.85, 0.75), Color(0.62, 0.65, 0.66))
	_box(Vector3(6.95, 1.04, 7.06), Vector3(0.71, 0.02, 0.02), Color(0.30, 0.32, 0.34))
	_box(Vector3(7.28, 1.18, 7.06), Vector3(0.03, 0.28, 0.03), Color(0.24, 0.26, 0.28))
	_collider(Vector3(6.95, 0.92, 7.45), Vector3(0.75, 1.85, 0.75))
	_box(Vector3(6.95, 1.46, 7.06), Vector3(0.24, 0.28, 0.01), Color(0.86, 0.84, 0.76))
	_box(Vector3(6.95, 1.44, 7.05), Vector3(0.15, 0.15, 0.01), Color(0.24, 0.34, 0.58))
	for i in range(4):
		_box(Vector3(6.80 + i * 0.08, 1.62, 7.05), Vector3(0.03, 0.03, 0.02),
			[Color(0.72, 0.20, 0.20), Color(0.84, 0.68, 0.20),
			Color(0.20, 0.44, 0.66), Color(0.26, 0.56, 0.32)][i])

	# Window over the sink. Cold blue, the only cold thing in the room.
	_glow_box(Vector3(9.40, 1.62, KITCHEN_Z1 - 0.045), Vector3(1.00, 0.72, 0.03),
		Color(0.30, 0.42, 0.64))
	_box(Vector3(9.40, 2.01, KITCHEN_Z1 - 0.07), Vector3(1.16, 0.06, 0.06), TRIM)
	_box(Vector3(9.40, 1.23, KITCHEN_Z1 - 0.07), Vector3(1.16, 0.06, 0.06), TRIM)
	_box(Vector3(8.84, 1.62, KITCHEN_Z1 - 0.07), Vector3(0.06, 0.84, 0.06), TRIM)
	_box(Vector3(9.96, 1.62, KITCHEN_Z1 - 0.07), Vector3(0.06, 0.84, 0.06), TRIM)
	_box(Vector3(9.40, 1.62, KITCHEN_Z1 - 0.075), Vector3(0.035, 0.76, 0.04), TRIM)
	_box(Vector3(9.40, 1.62, KITCHEN_Z1 - 0.075), Vector3(1.04, 0.035, 0.04), TRIM)
	_box(Vector3(8.68, 1.62, KITCHEN_Z1 - 0.10), Vector3(0.20, 0.94, 0.03), Color(0.34, 0.36, 0.34))
	_box(Vector3(10.12, 1.62, KITCHEN_Z1 - 0.10), Vector3(0.20, 0.94, 0.03), Color(0.34, 0.36, 0.34))

	_ceiling_fixture(9.20, 6.70, 0.22, Color(0.72, 0.82, 0.78), true)


# ---------------------------------------------------------------- decoration

func _decor() -> void:
	# Bedroom window.
	_glow_box(Vector3(2.0, 1.66, 0.045), Vector3(1.24, 1.10, 0.03),
		Color(0.48, 0.64, 0.98))
	for i in range(5):
		var x := 1.48 + i * 0.26
		_box(Vector3(x, 1.66, 0.032), Vector3(0.012, 1.08, 0.01),
			Color(0.20, 0.26, 0.36))
	_box(Vector3(2.0, 1.08, 0.05), Vector3(1.36, 0.06, 0.07), TRIM)
	_box(Vector3(2.0, 2.24, 0.05), Vector3(1.36, 0.06, 0.07), TRIM)
	_box(Vector3(1.34, 1.66, 0.05), Vector3(0.06, 1.22, 0.07), TRIM)
	_box(Vector3(2.66, 1.66, 0.05), Vector3(0.06, 1.22, 0.07), TRIM)
	_box(Vector3(2.0, 1.66, 0.055), Vector3(0.035, 1.10, 0.05), TRIM)
	_box(Vector3(2.0, 1.66, 0.055), Vector3(1.28, 0.035, 0.05), TRIM)
	_box(Vector3(2.0, 1.04, 0.11), Vector3(1.48, 0.05, 0.18), TRIM)
	_box(Vector3(2.0, 2.30, 0.10), Vector3(1.72, 0.035, 0.035), Color(0.24, 0.19, 0.15))
	_box(Vector3(1.18, 1.66, 0.10), Vector3(0.30, 1.24, 0.045), Color(0.36, 0.12, 0.15))
	_box(Vector3(2.82, 1.66, 0.10), Vector3(0.30, 1.24, 0.045), Color(0.36, 0.12, 0.15))

	# Rug, poster, lamp, clock body, books, bag.
	_box(Vector3(2.50, 0.012, 2.40), Vector3(2.20, 0.02, 1.60), Color(0.34, 0.14, 0.18))
	_box(Vector3(2.50, 0.018, 2.40), Vector3(1.90, 0.006, 1.30), Color(0.40, 0.18, 0.22))

	# Poster on the west wall, facing +X.
	_box(Vector3(0.068, 1.85, 2.60), Vector3(0.02, 0.62, 0.46), Color(0.62, 0.34, 0.20))
	_box(Vector3(0.080, 1.85, 2.60), Vector3(0.02, 0.48, 0.34), Color(0.18, 0.24, 0.36))
	_box(Vector3(0.090, 1.94, 2.60), Vector3(0.01, 0.16, 0.18), Color(0.74, 0.72, 0.62))
	_box(Vector3(0.090, 1.73, 2.60), Vector3(0.01, 0.06, 0.26), Color(0.48, 0.16, 0.16))

	_cyl(Vector3(2.18, 0.60, 3.78), 0.05, 0.06, 0.04, Color(0.28, 0.22, 0.16))
	_cyl(Vector3(2.18, 0.66, 3.78), 0.08, 0.11, 0.11, Color(0.78, 0.64, 0.42),
		0.0, null, true)
	_cyl(Vector3(2.18, 0.72, 3.78), 0.030, 0.030, 0.02, Color(0.94, 0.84, 0.60),
		0.0, null, true)

	_box(Vector3(2.40, 0.64, 3.53), Vector3(0.36, 0.18, 0.14), Color(0.08, 0.08, 0.09))
	_box(Vector3(2.40, 0.59, 3.53), Vector3(0.40, 0.02, 0.18), Color(0.12, 0.12, 0.13))
	_box(Vector3(2.40, 0.64, 3.462), Vector3(0.30, 0.13, 0.005), Color(0.03, 0.05, 0.07))
	_box(Vector3(2.24, 0.59, 3.462), Vector3(0.014, 0.014, 0.005), Color(0.90, 0.14, 0.10))

	_box(Vector3(0.55, 0.028, 1.30), Vector3(0.30, 0.05, 0.21), Color(0.52, 0.14, 0.16))
	_box(Vector3(0.58, 0.070, 1.28), Vector3(0.27, 0.04, 0.19), Color(0.16, 0.30, 0.52))
	_box(Vector3(0.53, 0.105, 1.32), Vector3(0.24, 0.03, 0.17), Color(0.22, 0.42, 0.28))
	_box(Vector3(1.85, 0.15, 3.10), Vector3(0.30, 0.28, 0.20), Color(0.14, 0.20, 0.32))
	_box(Vector3(1.85, 0.24, 3.20), Vector3(0.07, 0.22, 0.035), Color(0.09, 0.13, 0.22))
	_box(Vector3(2.95, 0.055, 3.35), Vector3(0.20, 0.11, 0.15), Color(0.58, 0.18, 0.20))
	_box(Vector3(2.95, 0.12, 3.35), Vector3(0.16, 0.03, 0.11), Color(0.72, 0.56, 0.22))
	_box(Vector3(1.55, 0.04, 1.32), Vector3(0.12, 0.06, 0.22), Color(0.32, 0.22, 0.18))
	_box(Vector3(1.75, 0.04, 1.36), Vector3(0.12, 0.06, 0.22), Color(0.32, 0.22, 0.18))

	_ceiling_fixture(2.40, 2.40, 0.20, Color(0.92, 0.80, 0.58))

	# The streetlight on the ceiling: the first shot needs a blue pool.
	var ceil_spot := SpotLight3D.new()
	ceil_spot.name = "CeilingStreetlight"
	ceil_spot.position = Vector3(2.0, 1.15, 0.40)
	ceil_spot.rotation_degrees = Vector3(132.0, 0.0, 0.0)
	ceil_spot.light_color = Color(0.44, 0.60, 1.0)
	ceil_spot.light_energy = 3.30
	ceil_spot.spot_range = 6.0
	ceil_spot.spot_angle = 50.0
	ceil_spot.spot_attenuation = 0.9
	ceil_spot.shadow_enabled = false
	add_child(ceil_spot)

	# Ceiling detail: hatch, cracks, stain. Underside of the ceiling is H-0.05.
	var hatch := Color(0.46, 0.44, 0.40)
	_box(Vector3(3.55, H - 0.055, 1.55), Vector3(0.68, 0.010, 0.68), hatch)
	_box(Vector3(3.55, H - 0.060, 1.55), Vector3(0.60, 0.008, 0.60), Color(0.40, 0.38, 0.35))
	_box(Vector3(3.55, H - 0.064, 1.55), Vector3(0.66, 0.006, 0.02), Color(0.22, 0.20, 0.18))
	_box(Vector3(3.55, H - 0.064, 1.55), Vector3(0.02, 0.006, 0.66), Color(0.22, 0.20, 0.18))
	var crack := Color(0.19, 0.18, 0.17)
	_box(Vector3(0.80, H - 0.058, 1.85), Vector3(0.010, 0.006, 1.05), crack, 0.38)
	_box(Vector3(1.25, H - 0.058, 3.10), Vector3(0.010, 0.006, 0.65), crack, -0.62)
	_box(Vector3(4.10, H - 0.058, 2.90), Vector3(0.010, 0.006, 0.52), crack, 1.05)
	_cyl(Vector3(0.50, H - 0.059, 3.60), 0.18, 0.18, 0.004, Color(0.24, 0.22, 0.19))

	# Hallway runner, photos, console, coat rack.
	_box(Vector3(5.60, 0.012, 2.60), Vector3(0.72, 0.02, 2.60), Color(0.34, 0.16, 0.14))
	_box(Vector3(5.60, 0.018, 2.60), Vector3(0.56, 0.006, 2.35), Color(0.42, 0.21, 0.17))
	for i in range(5):
		var z := 0.90 + i * 0.95
		_box(Vector3(6.24, 1.65, z), Vector3(0.03, 0.32, 0.26), Color(0.20, 0.14, 0.10))
		_box(Vector3(6.225, 1.65, z), Vector3(0.02, 0.24, 0.19),
			Color(0.34, 0.32, 0.29) if i % 2 == 0 else Color(0.30, 0.33, 0.31))
		_box(Vector3(6.215, 1.67, z), Vector3(0.01, 0.10, 0.10), Color(0.08, 0.07, 0.07))

	_box(Vector3(6.10, 0.42, 5.00), Vector3(0.28, 0.04, 0.72), Color(0.34, 0.23, 0.16))
	for sx in [-0.09, 0.09]:
		for sz in [-0.30, 0.30]:
			_box(Vector3(6.10 + sx, 0.20, 5.00 + sz), Vector3(0.04, 0.40, 0.04),
				Color(0.28, 0.18, 0.12))
	_box(Vector3(6.10, 0.49, 4.96), Vector3(0.13, 0.09, 0.16), Color(0.10, 0.10, 0.12))
	_box(Vector3(6.10, 0.55, 5.03), Vector3(0.17, 0.035, 0.06), Color(0.10, 0.10, 0.12))
	_box(Vector3(6.10, 0.455, 4.70), Vector3(0.20, 0.01, 0.14), Color(0.70, 0.68, 0.62))

	_cyl(Vector3(6.15, 1.00, 0.70), 0.02, 0.025, 2.00, Color(0.26, 0.18, 0.12))
	_box(Vector3(6.15, 1.06, 0.68), Vector3(0.30, 0.68, 0.16), Color(0.14, 0.13, 0.15))
	_box(Vector3(6.13, 1.15, 0.80), Vector3(0.24, 0.54, 0.12), Color(0.18, 0.14, 0.13))
	_box(Vector3(6.11, 1.23, 0.59), Vector3(0.20, 0.46, 0.10), Color(0.12, 0.12, 0.14))

	_ceiling_fixture(5.60, 2.40, 0.16, Color(0.92, 0.80, 0.58))

	# Kitchen clutter.
	_box(Vector3(11.10, 0.94, 7.52), Vector3(0.22, 0.03, 0.16), Color(0.68, 0.66, 0.60))
	_box(Vector3(11.10, 0.98, 7.52), Vector3(0.16, 0.06, 0.12), Color(0.52, 0.20, 0.18))
	# A mug on the counter. Optional interaction: it is still warm.
	_cyl(Vector3(8.55, 0.96, 7.50), 0.05, 0.045, 0.10, Color(0.80, 0.78, 0.70))


# ---------------------------------------------------------------- trim

func _wainscot_x(z: float, x0: float, x1: float, room: Color) -> void:
	var w := x1 - x0
	if w <= 0.01:
		return
	var panel := DADO.lerp(room, 0.35)
	_box(Vector3((x0 + x1) * 0.5, 0.36, z), Vector3(w, 0.72, 0.02), panel)
	_box(Vector3((x0 + x1) * 0.5, 0.74, z), Vector3(w, 0.05, 0.035), DADO_LIGHT)
	var n := int(max(1.0, w / 0.50))
	for i in range(n + 1):
		var x := x0 + (w * i / float(n))
		_box(Vector3(x, 0.36, z + 0.012), Vector3(0.025, 0.72, 0.02), DADO_LIGHT)


func _wainscot_z(x: float, z0: float, z1: float, room: Color) -> void:
	var d := z1 - z0
	if d <= 0.01:
		return
	var panel := DADO.lerp(room, 0.35)
	_box(Vector3(x, 0.36, (z0 + z1) * 0.5), Vector3(0.02, 0.72, d), panel)
	_box(Vector3(x, 0.74, (z0 + z1) * 0.5), Vector3(0.035, 0.05, d), DADO_LIGHT)
	var n := int(max(1.0, d / 0.50))
	for i in range(n + 1):
		var z := z0 + (d * i / float(n))
		_box(Vector3(x + 0.012, 0.36, z), Vector3(0.02, 0.72, 0.025), DADO_LIGHT)


func _skirting() -> void:
	# Bedroom.
	_skirt_x(0.075, 0.075, 4.725)
	_skirt_x(BED_Z1 - 0.075, 0.075, 4.725)
	_skirt_z(0.075, 0.075, BED_Z1 - 0.075)
	_skirt_z(BED_X1 - 0.135, 0.075, 1.68)
	_skirt_z(BED_X1 - 0.135, 2.72, BED_Z1 - 0.075)
	# Hallway.
	_skirt_x(0.075, 4.875, 6.325)
	_skirt_z(HALL_X0 + 0.075, 0.075, 1.68)
	_skirt_z(HALL_X0 + 0.075, 2.72, HALL_Z1 - 0.075)
	_skirt_z(HALL_X1 - 0.155, 0.075, 2.28)
	_skirt_z(HALL_X1 - 0.155, 3.32, HALL_Z1 - 0.075)
	# Living.
	_skirt_x(0.075, 6.475, 11.925)
	_skirt_z(LIVE_X0 + 0.075, 0.075, 2.28)
	_skirt_z(LIVE_X0 + 0.075, 3.32, LIVE_Z1 - 0.075)
	_skirt_z(LIVE_X1 - 0.075, 0.075, LIVE_Z1 - 0.075)
	_skirt_x(LIVE_Z1 - 0.075, 6.475, 10.08)
	_skirt_x(LIVE_Z1 - 0.075, 11.12, 11.925)
	# Kitchen.
	_skirt_x(KITCHEN_Z1 - 0.075, 6.475, 11.925)
	_skirt_z(LIVE_X0 + 0.075, KITCHEN_Z0 + 0.075, KITCHEN_Z1 - 0.075)
	_skirt_z(LIVE_X1 - 0.075, KITCHEN_Z0 + 0.075, KITCHEN_Z1 - 0.075)
	_skirt_x(KITCHEN_Z0 + 0.075, 6.475, 10.08)
	_skirt_x(KITCHEN_Z0 + 0.075, 11.12, 11.925)


func _skirt_x(z: float, x0: float, x1: float) -> void:
	var w := x1 - x0
	if w <= 0.01:
		return
	_box(Vector3((x0 + x1) * 0.5, 0.060, z), Vector3(w, 0.12, 0.028), TRIM)


func _skirt_z(x: float, z0: float, z1: float) -> void:
	var d := z1 - z0
	if d <= 0.01:
		return
	_box(Vector3(x, 0.060, (z0 + z1) * 0.5), Vector3(0.028, 0.12, d), TRIM)


func _door_trim_all() -> void:
	_door_trim(Vector3(BED_X1 - 0.145, 0.0, 2.2), true)
	_door_trim(Vector3(LIVE_X0 + 0.02, 0.0, 2.8), true)
	_door_trim(Vector3(10.6, 0.0, LIVE_Z1 - 0.08), false)
	_door_trim(Vector3(5.6, 0.0, HALL_Z1 - 0.05), false)


func _door_trim(center: Vector3, along_z: bool) -> void:
	if along_z:
		_box(Vector3(center.x, DOOR_H * 0.5, center.z - DOOR_W * 0.5 - 0.03),
			Vector3(0.08, DOOR_H, 0.10), TRIM)
		_box(Vector3(center.x, DOOR_H * 0.5, center.z + DOOR_W * 0.5 + 0.03),
			Vector3(0.08, DOOR_H, 0.10), TRIM)
		_box(Vector3(center.x, DOOR_H + 0.045, center.z),
			Vector3(0.08, 0.09, DOOR_W + 0.16), TRIM)
	else:
		_box(Vector3(center.x - DOOR_W * 0.5 - 0.03, DOOR_H * 0.5, center.z),
			Vector3(0.10, DOOR_H, 0.08), TRIM)
		_box(Vector3(center.x + DOOR_W * 0.5 + 0.03, DOOR_H * 0.5, center.z),
			Vector3(0.10, DOOR_H, 0.08), TRIM)
		_box(Vector3(center.x, DOOR_H + 0.045, center.z),
			Vector3(DOOR_W + 0.16, 0.09, 0.08), TRIM)


# ---------------------------------------------------------------- primitives

func _box(pos: Vector3, size: Vector3, col: Color, rot_y := 0.0,
		parent: Node3D = null, rough := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation.y = rot_y
	mi.material_override = _mat(col, rough)
	if parent == null:
		add_child(mi)
	else:
		parent.add_child(mi)
	return mi


func _glow_box(pos: Vector3, size: Vector3, col: Color) -> MeshInstance3D:
	var mi := _box(pos, size, col)
	var m := _mat(col)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.65
	mi.material_override = m
	return mi


func _cyl(pos: Vector3, top_r: float, bottom_r: float, height: float,
		col: Color, rot_x := 0.0, parent: Node3D = null,
		glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bottom_r
	cm.height = height
	cm.radial_segments = 12
	mi.mesh = cm
	mi.position = pos
	mi.rotation.x = rot_x
	if glow:
		var gm := _mat(col)
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.emission_enabled = true
		gm.emission = col
		gm.emission_energy_multiplier = 0.9
		mi.material_override = gm
	else:
		mi.material_override = _mat(col)
	if parent == null:
		add_child(mi)
	else:
		parent.add_child(mi)
	return mi


func _sphere(pos: Vector3, radius: float, col: Color,
		parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.position = pos
	mi.material_override = _mat(col)
	if parent == null:
		add_child(mi)
	else:
		parent.add_child(mi)
	return mi


func _glow_sphere(pos: Vector3, radius: float, col: Color,
		parent: Node3D = null) -> MeshInstance3D:
	var mi := _sphere(pos, radius, col, parent)
	var m := _mat(col)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.2
	mi.material_override = m
	return mi


func _collider(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _omni(pos: Vector3, col: Color, energy: float, reach: float,
		shadow := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = col
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.35
	light.shadow_enabled = shadow
	light.set_meta("base_energy", energy)
	add_child(light)
	return light


func _ceiling_fixture(x: float, z: float, radius: float, col: Color,
		cold := false) -> void:
	_cyl(Vector3(x, H - 0.06, z), radius * 0.55, radius * 0.55, 0.03,
		Color(0.50, 0.48, 0.44))
	_cyl(Vector3(x, H - 0.10, z), 0.012, 0.012, 0.16, Color(0.30, 0.30, 0.30))
	_cyl(Vector3(x, H - 0.21, z), radius * 0.45, radius, 0.16, col, 0.0, null, true)
	_glow_sphere(Vector3(x, H - 0.28, z), radius * 0.24,
		Color(0.94, 0.90, 0.78) if not cold else Color(0.78, 0.90, 0.88))


func _mat(c: Color, rough := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


# ---------------------------------------------------------------- lighting

func _lights() -> void:
	var amb := WorldEnvironment.new()
	amb.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.006, 0.007, 0.012)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.15, 0.17, 0.24)
	env.ambient_light_energy = 0.28
	env.fog_enabled = true
	env.fog_light_color = Color(0.02, 0.025, 0.045)
	env.fog_light_energy = 0.30
	env.fog_density = 0.020
	env.fog_height = 1.2
	env.fog_height_density = 0.08
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.02
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.16
	env.adjustment_saturation = 1.15
	amb.environment = env
	add_child(amb)

	var sun := DirectionalLight3D.new()
	sun.name = "Streetlight"
	sun.light_color = Color(0.52, 0.62, 0.88)
	sun.light_energy = 0.20
	sun.shadow_enabled = false
	sun.rotation_degrees = Vector3(-38.0, 145.0, 0.0)
	sun.position = Vector3(6.0, 4.0, 1.0)
	add_child(sun)

	_street_spot = SpotLight3D.new()
	_street_spot.name = "WindowLight"
	_street_spot.position = Vector3(2.0, 2.02, 0.10)
	_street_spot.rotation_degrees = Vector3(-132.0, 0.0, 0.0)
	_street_spot.light_color = Color(0.44, 0.58, 0.92)
	_street_spot.light_energy = 2.45
	_street_spot.spot_range = 11.0
	_street_spot.spot_angle = 58.0
	_street_spot.spot_attenuation = 1.0
	_street_spot.shadow_enabled = false
	add_child(_street_spot)

	_lamp_omni = _omni(Vector3(2.18, 0.78, 3.78), Color(1.0, 0.70, 0.38), 0.62, 4.0)
	_hall_omni = _omni(Vector3(5.60, 2.52, 2.60), Color(1.0, 0.78, 0.46), 0.70, 5.0)
	_hall_far = _omni(Vector3(5.60, 2.10, 5.20), Color(1.0, 0.66, 0.36), 0.30, 3.0)
	_living_omni = _omni(Vector3(9.20, 2.52, 2.40), Color(1.0, 0.76, 0.46), 1.55, 9.0)
	_floor_lamp = _omni(Vector3(7.20, 1.20, 4.80), Color(1.0, 0.68, 0.38), 0.55, 4.2)
	_fluor = _omni(Vector3(9.20, 2.48, 6.70), Color(0.70, 0.86, 0.80), 0.75, 6.0)
	_leak_omni = _omni(Vector3(5.60, 0.16, 5.70), Color(1.0, 0.66, 0.32), 0.24, 2.0)

	_omni(Vector3(9.20, 1.16, 2.20), Color(1.0, 0.62, 0.26), 0.45, 2.6)
	# A low warm fill so the cake is readable even with the torch off. The
	# ceiling light alone grazes the sides and leaves the cake a silhouette.
	_omni(Vector3(9.20, 1.35, 2.75), Color(1.0, 0.70, 0.40), 0.45, 3.2)
