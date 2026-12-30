class_name Level
extends RefCounted
# The level schema and every piece's local-space shape, shared by the physics (sim.gd) and the drawing
# (pieces.gd). A level is the parsed JSON: a Dictionary whose `pieces` are Dictionaries. docs/levels.md.

# Units: 1 on x/z is one placement-grid cell; 1 on y is one platform thickness, one height layer.
const PLATFORM_THICKNESS := 1.0
const PLATFORM_EDGE_INSET := 0.45
const PLATFORM_EDGE_DROP := 0.28
# Where two platforms meet, the physics floor's lip only dips this far; open edges keep PLATFORM_EDGE_DROP.
const PLATFORM_SEAM_DROP := 0.015
const PLATFORM_LIP := {"inset": PLATFORM_EDGE_INSET, "drop": PLATFORM_EDGE_DROP, "border": 0.04}
const BALL_RADIUS := 0.5
const SPINNER_HEIGHT := 0.6
const SPINNER_WIDTH := 0.4
const SPINNER_HUB_R := 0.35
const BLOCKADE_W := 2.0
const BLOCKADE_H := 1.5
const BLOCKADE_D := 2.0
const BLOCKADE_R := 0.18
const BLOCK_R := 0.3
const PILLAR_R := 0.6
const PILLAR_H := 2.6
const PILLAR_CAP := 0.3
const PILLAR_COLLAR := {"r": 0.05, "h": 0.12}
const PILLAR_RING := {"r": 0.04, "h": 0.12}
const BARRIER_W := 2.5
const BARRIER_H := 1.4
const BARRIER_D := 0.5
const BARRIER_LEG := 0.16
const BARRIER_R := 0.2
const BARRIER_LEG_R := 0.12
const BARRIER_LEG_X := BARRIER_W / 2 - 0.85
const CRATE_W := 2.0
const CRATE_H := 1.2
const CRATE_D := 2.0
const CUBE_S := 2 * BALL_RADIUS
const BARREL_R := 0.4
const BARREL_H := 1.4
const GOAL_DISC_H := 0.1
const GOAL_RING := {"gap": 0.06, "tube": 0.07, "y": 0.08}
const GOAL_BEAM_H := 20.0
const GOAL_R := 1.0
const STOOL_W := 2.0
const STOOL_H := 1.2
const STOOL_D := 1.0
const STOOL_TRACK := 8.0
const JUMP_W := 4.0
const JUMP_D := 4.0
const JUMP_RISE := 6.0
const JUMP_PAD := 0.3
const JUMP_H := 0.35
const JUMP_RUN := 1.0
const JUMP_REACH := 0.5
const JUMP_CORNER := 0.28
const START_PAD_R := 1.03
const START_PAD_H := 0.22
const START_PAD_BOWL := 0.75
const START_PAD_DIP := 0.16
const START_PAD_REST := START_PAD_H - START_PAD_DIP + BALL_RADIUS
const START_PAD_EDGE := 0.12
const START_PAD_EDGE_N := 6
const LAYER_H := PLATFORM_THICKNESS
const HEIGHT_STEP := LAYER_H / 2
const RAMP_RISE := 4.0
const RAMP_FLAT := 0.25
const BRIDGE_PITCH := 1.0
const BRIDGE_PLANK_T := 0.16
const BRIDGE_PLANK_GAP := 0.14
const BRIDGE_HINGE_DROP := PLATFORM_EDGE_DROP + BRIDGE_PLANK_T / 2
const BRIDGE_SLACK := 0.025
const BRIDGE_BARREL := {"r": 0.06, "inset": 0.25}
const BRIDGE_LUG := {"w": 0.22, "h": 0.26, "d": 0.4, "r": 0.04, "x": 0.45, "z": 0.12}
const RAIL_R := 0.11
const RAILS_GAUGE := 0.92
const RAILS_EMBED := 0.4
const RAILS_WALL_REACH := 1.5
const RAILS_STUB := 0.9
const RAILS_STUB_BEND := 1.0
const RAILS_SINK := 0.005
const RAILS_TOP_Y := 0.45
const PLANK_T := 0.12
const PLANK_HINGE_H := PLANK_T / 2 + 0.01
const SIDE_PLANK_HINGE_Z := -(PLANK_T / 2 + 0.04)
const PLANK_MOUNT_R := 0.05
const PLANK_BARREL := 0.35
const SEESAW_T := 0.1
const SEESAW_PIVOT_H := 1.2
const SEESAW_POST_W := 0.36
const SEESAW_POST_D := 0.8
const SEESAW_POST_R := 0.16
const SEESAW_POST_ABOVE := 0.3
const SEESAW_STUB := {"r": 0.09, "l": SEESAW_POST_W + 0.2, "into": 0.03}
# A detail lies this far proud of the face it is painted on: a line, not a ledge.
const PAINT := 0.005
const KICKER_W := 2.5
const KICKER_D := 3.0
const KICKER_H := 1.0
# A kicker's slope and a jump pad's ramps carry on this far below the surface, so they meet it in a crease.
const KICKER_SINK := 0.2
const KICKER_TRACK := 8.0
const SUPPORT_W := 0.8
const SUPPORT_D := 0.7
const SUPPORT_RISE := 4.0
const SUPPORT_REACH := 0.5
const SUPPORT_GAP := SUPPORT_REACH - SUPPORT_D / 2
const SUPPORT_FOOT := 0.05
const SUPPORT_MIN_REACH := SUPPORT_D / 2 + 0.05
const COLUMN_R := SUPPORT_W
const COLUMN_H := 4.0
const BUMPER_R := 1.0
const BUMPER_H := 1.0
const MAGNET_R := 1.0
const MAGNET_H := 1.0
const MAGNET_REACH := 5.0
const PILLAR_EAR := {"out": 0.22, "d": 0.48, "r": 0.05}
const GATE_H := 5.0
const GATE_D := 6.0
const GATE_CORNER := 0.6
const GATE_ROUND := 0.07
const GATE_GAP := 0.5
const GATE_BEND_R := 0.3
const GATE_CUBE := CUBE_S
const GATE_CUBE_LIFT := 0.25
const GATE_LINK := {"r": 0.19, "t": 0.06, "straight": 0.16}
const GATE_CHAIN_R := 0.19 + 0.06
const TUBE_R := 0.51
const TUBE_SOLID_WALL := 0.08
const TUBE_SKIN_SIDES := 20
const TUBE_WALL_SIDES := 20
const TUBE_BEND := 1.5
const RING_T := 0.08
const RING_R := TUBE_R + RING_T
const RING_SIDES := 16
const RING_SEGMENTS := 48
const SMOOTH_STEP := 0.25
const MOVER_SPEED := 3.0
const BEAN_R := BALL_RADIUS
const BEAN_LEN := 2.0
const BEAN_SPEED := 6.0
const BEAN_LIFT := 0.05
const BEAN_EASE := 1.5
const FENCE_RAIL_INSET := 0.32
const FENCE_RAIL_Y := 0.6
const FENCE_RAIL_CORNER := 0.2
const FENCE_RAIL_FOOT := 0.1
const LANE_WIDTH := 8.0
const SHAPE_STEP := 1.0
const BELT_FRAME := PLATFORM_EDGE_INSET * 1.5
const BELT_PITCH := 0.95
const BELT_GAP := 0.04
const BELT_MIN := 2.0
const CURL_DEFAULT := 180.0
const CURL_MAX := 360.0
const CURL_MIN_R := 2.0
const CURVE_SEGMENTS := 24
const CURVE_STRAIGHT := 2.0
const CURVE_SWEEPS: Array[float] = [90.0, 180.0, 270.0]
const CURVE_34_MIN_INNER := 2 * CURVE_STRAIGHT
const RESPAWN_DROP := 8.0
const OVERLAP_EPS := 0.02

const PIECE_TYPES: Array[String] = ["slab", "curve", "ramp", "bridge", "rails", "fence", "plank", "seesaw", "board", "support", "gate", "kicker", "jump", "hole", "blockade", "barrier", "pillar", "column", "bumper", "magnet", "crate", "barrel", "cube", "stool", "bean", "block", "spinner", "tube", "hoop", "goal", "start"]
const STRUCTURES: Array[String] = ["block", "blockade", "pillar", "hole", "barrier", "crate", "barrel", "cube", "stool", "kicker", "jump", "hoop", "column", "bumper", "magnet"]
# Props that turn `roll` about their own z and then `tilt` about their own x, before `rot`.
const ROLLED_PROPS: Array[String] = ["blockade", "barrier", "pillar", "column", "bumper", "magnet", "hoop", "crate", "barrel", "cube"]
const MIRRORED: Array[String] = ["kicker"]
const PATH_TYPES: Array[String] = ["tube", "rails", "fence", "bean"]
# What a moving platform carries when the level stands it on its top.
const RIDES: Array[String] = ["fence", "block", "blockade", "pillar", "bumper", "magnet", "barrier", "crate", "barrel", "cube", "stool", "kicker", "jump", "hoop", "plank", "seesaw"]

const WORLDS := [{"id": "classic", "name": "Classic", "tag": "C"}, {"id": "neo", "name": "Neo", "tag": "N"}, {"id": "workshop", "name": "Workshop", "tag": "W"}]


static func world_of(level: Dictionary) -> String:
	return level.get("world", "classic")


# A level's label in its world's list: the world's tag and its number there, C3 or N1.
static func level_code(level: Dictionary, n: int) -> String:
	for w: Dictionary in WORLDS:
		if w.id == world_of(level):
			return "%s%d" % [w.tag, n]
	return str(n)


static func is_structure(p: Dictionary) -> bool:
	return p.type in STRUCTURES


static func is_platform(p: Dictionary) -> bool:
	return p.type == "slab" or p.type == "curve" or p.type == "ramp"


static func is_path(p: Dictionary) -> bool:
	return p.type in PATH_TYPES


static func is_moving(p: Dictionary) -> bool:
	return p.type == "slab" and p.has("move")


# A tilted or rolled slab, or a rolled curve: solid all round but out of the welded floor.
static func is_tilted(p: Dictionary) -> bool:
	return (p.type == "slab" and (p.tilt != 0.0 or p.get("roll", 0.0) != 0.0)) or (p.type == "curve" and p.get("roll", 0.0) != 0.0)


static func is_belt(p: Dictionary) -> bool:
	return p.type == "slab" and p.get("belt", false)


static func is_glass(p: Dictionary) -> bool:
	return p.type == "slab" and p.get("glass", false)


static func is_twisted(p: Dictionary) -> bool:
	return p.type == "slab" and p.get("twist", 0.0) != 0.0


static func is_curled(p: Dictionary) -> bool:
	return p.type == "slab" and p.get("curl", 0.0) != 0.0


static func is_sliding(p: Dictionary) -> bool:
	return p.get("track", 0.0) != 0.0


static func is_prop(p: Dictionary) -> bool:
	return p.type == "crate" or p.type == "barrel" or p.type == "cube"


static func is_shaped(p: Dictionary) -> bool:
	if p.type != "slab" or not p.has("shape"):
		return false
	for side: Dictionary in p.shape.values():
		for v: float in side.values():
			if v != 0.0:
				return true
	return false


static func rot_xz(x: float, z: float, deg: float) -> Vector2:
	var t := deg_to_rad(deg)
	var c := cos(t)
	var s := sin(t)
	return Vector2(x * c + z * s, -x * s + z * c)


static func yaw_basis(deg: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(deg))


# Roll about z, then tilt about x, then turn about y: how every piece is turned.
static func turn_basis(rot: float, tilt: float, roll: float) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(tilt), deg_to_rad(rot), deg_to_rad(roll)), EULER_ORDER_YXZ)


static func origin_of(p: Dictionary) -> Vector3:
	return Vector3(p.x, p.y, p.z)


static func piece_rot(p: Dictionary) -> float:
	# A hole turns its own cut (hole_footprint), so its group is never turned.
	return p.get("rot", 0.0) if p.type != "hole" else 0.0


static func piece_roll(p: Dictionary) -> float:
	return p.get("roll", 0.0) if p.type in ROLLED_PROPS else 0.0


static func piece_tilt(p: Dictionary) -> float:
	return p.get("tilt", 0.0) if p.type in ROLLED_PROPS else 0.0


# A point in a slab's, hole's, kicker's or jump pad's own frame out to the world.
static func frame_of(p: Dictionary) -> Transform3D:
	return Transform3D(turn_basis(p.get("rot", 0.0), p.get("tilt", 0.0), p.get("roll", 0.0)), origin_of(p))


# Corner rounding of a crate or stool of the given size, drawn and solid alike.
static func prop_round(w: float, h: float, d: float) -> float:
	return minf(minf(0.08, w / 2), minf(h / 2, d / 2)) * 0.99


static func crate_round(w: float, h: float, d: float) -> float:
	return minf(minf(0.22, w / 2), minf(h / 2, d / 2)) * 0.99


# A barrel's outline as [radius, y] about its centre, bottom centre round to top centre.
static func barrel_profile(r: float, h: float) -> PackedVector2Array:
	var rr := prop_round(2 * r, h, 2 * r)
	var n := 6
	var out := PackedVector2Array([Vector2(0, -h / 2)])
	for k in n + 1:
		var a := -PI / 2 + (float(k) / n) * (PI / 2)
		out.push_back(Vector2(r - rr + rr * cos(a), -h / 2 + rr + rr * sin(a)))
	for k in n + 1:
		var a := (float(k) / n) * (PI / 2)
		out.push_back(Vector2(r - rr + rr * cos(a), h / 2 - rr + rr * sin(a)))
	out.push_back(Vector2(0, h / 2))
	return out


static func jump_pad_size(p: Dictionary) -> float:
	return JUMP_PAD * minf(p.w, p.d)


static func jump_corner(p: Dictionary) -> float:
	return maxf(minf(p.w, p.d) * JUMP_CORNER, JUMP_RUN + 0.12)


# A jump pad's solid: corners pulled in by `r`, to be rounded back out by `r`.
static func jump_hull(p: Dictionary) -> Dictionary:
	var r := prop_round(p.w, JUMP_H, p.d)
	var length := Vector2(JUMP_H, JUMP_RUN).length()
	var top := (r * (JUMP_RUN - length)) / JUMP_H
	var toe := (JUMP_RUN * (JUMP_H + KICKER_SINK) - r * (length + JUMP_RUN)) / JUMP_H
	var corners := _jump_ring(p, toe, r - KICKER_SINK)
	corners.append_array(_jump_ring(p, top, JUMP_H - r))
	return {"corners": corners, "r": r}


# The pad's top outline moved out by `u`, at height `y`.
static func _jump_ring(p: Dictionary, u: float, y: float) -> PackedVector3Array:
	var w: float = p.w - 2 * JUMP_RUN + 2 * u
	var d: float = p.d - 2 * JUMP_RUN + 2 * u
	var rr := maxf(0.0, jump_corner(p) - JUMP_RUN + u)
	var n := 12 if rr > 0 else 0
	var out := PackedVector3Array()
	for q: Array in [[1, 1, 0], [-1, 1, 90], [-1, -1, 180], [1, -1, 270]]:
		var cx: float = q[0] * (w / 2 - rr)
		var cz: float = q[1] * (d / 2 - rr)
		for k in n + 1:
			var a := deg_to_rad(q[2] + (90.0 * k) / 12)
			out.push_back(Vector3(cx + rr * cos(a), y, cz + rr * sin(a)))
	return out


# The start pad's outline as [radius, y], outside in: the side rounding onto the rim (up to index
# START_PAD_EDGE_N + 1), the rim, then the bowl down to the centre.
static func start_pad_profile() -> PackedVector2Array:
	var a := START_PAD_BOWL
	var s := START_PAD_DIP
	var rho := (a * a + s * s) / (2 * s)
	var out := PackedVector2Array([Vector2(START_PAD_R, 0)])
	for k in START_PAD_EDGE_N + 1:
		var t := (float(k) / START_PAD_EDGE_N) * (PI / 2)
		out.push_back(Vector2(START_PAD_R - START_PAD_EDGE + START_PAD_EDGE * cos(t), START_PAD_H - START_PAD_EDGE + START_PAD_EDGE * sin(t)))
	out.push_back(Vector2(a, START_PAD_H))
	for k in 10:
		var r := a * (1 - (k + 1) / 10.0)
		out.push_back(Vector2(r, START_PAD_H - s + (rho - sqrt(rho * rho - r * r))))
	return out


# A knock-down plank's hinge relative to the piece origin before yaw.
static func plank_hinge(p: Dictionary) -> Vector3:
	if p.get("side", false):
		return Vector3(0, -(PLATFORM_EDGE_DROP + PLANK_T / 2), SIDE_PLANK_HINGE_Z)
	return Vector3(0, PLANK_HINGE_H + p.get("base", 0.0), 0)


# The fixed mounts a plank's hinge barrel turns in, as {at, size} boxes local to the piece before yaw.
static func plank_mounts(p: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hinge := plank_hinge(p)
	for s: float in [1.0, -1.0]:
		if p.get("side", false):
			out.append({"at": Vector3(s * (p.w / 2 + 0.05 + 0.3), hinge.y - 0.06, 0.08 - 0.17), "size": Vector3(0.6, 0.42, 0.34)})
		else:
			var h := hinge.y + 0.12
			out.append({"at": Vector3(s * (p.w / 2 + 0.05 + 0.25), h / 2, 0), "size": Vector3(0.5, h, 0.34)})
	return out


# A plank's centre relative to the piece origin before yaw, and its clamped start tilt in degrees.
static func plank_pose(p: Dictionary) -> Dictionary:
	var tilt: float = clampf(p.tilt, 0, 180) if p.get("side", false) else clampf(p.tilt, -90, 90)
	var a := deg_to_rad(tilt)
	var hinge := plank_hinge(p)
	return {"at": Vector3(0, hinge.y + (p.h / 2) * cos(a), hinge.z - (p.h / 2) * sin(a)), "tilt": tilt}


static func seesaw_post_h(p: Dictionary) -> float:
	return p.h + SEESAW_POST_ABOVE


# Steepest a seesaw can sit before an end meets the surface, in degrees.
static func seesaw_max_tilt(p: Dictionary) -> float:
	var lo := 0.0
	var hi := PI / 2
	for i in 40:
		var m := (lo + hi) / 2
		if p.h - (p.d / 2) * sin(m) - (SEESAW_T / 2) * cos(m) > 0:
			lo = m
		else:
			hi = m
	return rad_to_deg(lo)


# The angles a seesaw can turn through in degrees; with `dips` only toward that end going down.
static func seesaw_range(p: Dictionary) -> Vector2:
	var m := seesaw_max_tilt(p)
	match p.get("dips", ""):
		"+z": return Vector2(0, m)
		"-z": return Vector2(-m, 0)
	return Vector2(-m, m)


static func seesaw_tilt(p: Dictionary) -> float:
	var r := seesaw_range(p)
	return clampf(p.tilt, r.x, r.y)


# The world up's share along a turned box's own x, y and z.
static func _up_shares(roll: float, tilt: float) -> Vector3:
	var r := deg_to_rad(roll)
	var t := deg_to_rad(tilt)
	return Vector3(absf(cos(t) * sin(r)), absf(cos(t) * cos(r)), absf(sin(t)))


# How far a loose board's centre is above its y, so its lowest corner rests on y.
static func board_lift(p: Dictionary) -> float:
	return _up_shares(p.get("roll", 0.0), p.tilt).dot(Vector3(p.w / 2, PLANK_T / 2, p.d / 2))


# How high above its y a crate's, barrel's or cube's centre rests when rolled and tilted.
static func prop_lift(p: Dictionary) -> float:
	var u := _up_shares(piece_roll(p), piece_tilt(p))
	if p.type == "crate":
		return u.dot(Vector3(p.w / 2, p.h / 2, p.d / 2))
	if p.type == "cube":
		return (CUBE_S / 2) * (u.x + u.y + u.z)
	return (p.h / 2) * u.y + p.r * sqrt(maxf(0, 1 - u.y * u.y))


# A kicker's [left, right] x at height fraction `s` (0 foot, 1 top); a side kicker narrows toward its wall side.
static func kicker_span(p: Dictionary, s: float) -> Vector2:
	var width: float = p.w + (p.get("top", p.w) - p.w) * clampf(s, 0, 1)
	if p.get("mirror", false):
		return Vector2(-p.w / 2, -p.w / 2 + width)
	return Vector2(p.w / 2 - width, p.w / 2)


# A kicker's solid: corners pulled in by `r`, to be rounded back out by `r`.
static func kicker_hull(p: Dictionary) -> Dictionary:
	var r := prop_round(p.w, p.h, p.d)
	var f: float = p.get("flat", 0.0)
	var front: float = (p.d + f) / 2
	var back := -front
	var toe: float = front + (KICKER_SINK * p.d) / p.h
	var prof := PackedVector2Array([Vector2(toe, -KICKER_SINK)])
	if f > 0:
		prof.push_back(Vector2(front - p.d, p.h))
	prof.push_back(Vector2(back, p.h))
	prof.push_back(Vector2(back, -KICKER_SINK))
	var n := prof.size()
	var area := 0.0
	for i in n:
		area += prof[i].cross(prof[(i + 1) % n])
	var at := PackedVector2Array()
	var dir := PackedVector2Array()
	for i in n:
		var d := (prof[(i + 1) % n] - prof[i]).normalized()
		var normal := Vector2(-d.y, d.x) if area > 0 else Vector2(d.y, -d.x)
		at.push_back(prof[i] + normal * r)
		dir.push_back(d)
	var corners := PackedVector3Array()
	for i in n:
		var a := (i + n - 1) % n
		var q := at[a] + dir[a] * ((at[i] - at[a]).cross(dir[i]) / dir[a].cross(dir[i]))
		var span := kicker_span(p, q.y / p.h)
		var m := (span.x + span.y) / 2
		corners.push_back(Vector3(minf(m - 0.01, span.x + r), q.y, q.x))
		corners.push_back(Vector3(maxf(m + 0.01, span.y - r), q.y, q.x))
	return {"corners": corners, "r": r}


# How far a slider's centre can move each way from its track's centre, and where it starts: {lo, hi, at}.
static func _slide(track: float, size: float, offset: float) -> Dictionary:
	var half := maxf(0, (track - size) / 2)
	return {"lo": -half, "hi": half, "at": clampf(offset, -half, half)}


static func kicker_slide(p: Dictionary) -> Dictionary:
	return _slide(p.get("track", 0.0), p.w, p.get("offset", 0.0))


static func stool_along_z(p: Dictionary) -> bool:
	return p.get("slide", "") == "z"


static func stool_slide(p: Dictionary) -> Dictionary:
	return _slide(p.track, p.d if stool_along_z(p) else p.w, p.offset)


static func _arc(c: Vector2, rr: float, ry: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n + 1:
		var a := a0 + ((a1 - a0) * k) / n
		out.push_back(c + Vector2(rr * cos(a), ry * sin(a)))
	return out


# The bumper's outline as [radius, y] in its four drawn bands: base, rubber, rim, flat top.
static func bumper_profile() -> Array[PackedVector2Array]:
	var inner := BUMPER_R - 0.08
	var band := _arc(Vector2(inner, 0.43), BUMPER_R - inner, 0.19, -PI / 2, PI / 2, 10)
	var rim := _arc(Vector2(inner - 0.16, 0.62), 0.16, BUMPER_H - 0.62, 0, PI / 2, 8)
	return [PackedVector2Array([Vector2(inner - 0.02, 0), Vector2(inner, 0.24)]), band, rim, PackedVector2Array([rim[rim.size() - 1], Vector2(0, BUMPER_H)])]


# The magnet's outline in its drawn bands: foot, lower disc, groove, upper disc, glow, rim, sunk top.
static func magnet_profile() -> Array[PackedVector2Array]:
	var r := MAGNET_R
	var h := MAGNET_H
	var b := 0.03
	var g := r - 0.1
	var rim := 0.18
	var top := r - 0.26
	var arc := _arc(Vector2(r - rim, 0.76), rim, h - 0.76, 0, PI / 2, 8)
	arc.push_back(Vector2(top, h))
	return [
		PackedVector2Array([Vector2(r - b, 0), Vector2(r, b), Vector2(r, 0.1)]),
		PackedVector2Array([Vector2(r, 0.1), Vector2(r, 0.4), Vector2(r - b, 0.43)]),
		PackedVector2Array([Vector2(r - b, 0.43), Vector2(g, 0.45), Vector2(g, 0.49), Vector2(r - b, 0.51)]),
		PackedVector2Array([Vector2(r - b, 0.51), Vector2(r, 0.54), Vector2(r, 0.68)]),
		PackedVector2Array([Vector2(r, 0.68), Vector2(r, 0.76)]),
		arc,
		PackedVector2Array([Vector2(top, h), Vector2(top - b, h - b), Vector2(0, h - b)]),
	]


# The bands of a profile joined into one line, for the physics.
static func join_bands(bands: Array[PackedVector2Array]) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in bands.size():
		out.append_array(bands[i] if i == 0 else bands[i].slice(1))
	return out


static func support_reach(p: Dictionary) -> float:
	return p.get("reach", SUPPORT_REACH)


static func support_bend(p: Dictionary) -> float:
	return maxf(0.05, support_reach(p) - SUPPORT_D / 2 - SUPPORT_FOOT)


static func support_over(p: Dictionary) -> bool:
	return fposmod(p.get("roll", 0.0), 360.0) == 180.0


# Each pillar's stem as {x, z, y0, y1}; below y0 the bend (support_hulls) carries on.
static func support_pillars(p: Dictionary) -> Array[Dictionary]:
	var e: float = p.w / 2 - SUPPORT_W / 2
	var out: Array[Dictionary] = []
	for x: float in [-e, 0.0, e]:
		out.append({"x": x, "z": support_reach(p), "y0": -PLATFORM_THICKNESS / 2 + SUPPORT_D / 2 + support_bend(p), "y1": p.h * LAYER_H - PLATFORM_THICKNESS})
	return out


# Each pillar's foot and bend as convex hulls in local space, turned over with the support.
static func support_hulls(p: Dictionary) -> Array[PackedVector3Array]:
	var t := PLATFORM_THICKNESS
	var ri := support_bend(p)
	var yc := -t / 2 + SUPPORT_D / 2 + ri
	var zc := support_reach(p) - SUPPORT_D / 2 - ri
	var over := support_over(p)
	var n := 8
	var secs: Array[PackedVector2Array] = [PackedVector2Array([Vector2(0, -t / 2 + SUPPORT_D / 2), Vector2(0, -t / 2 - SUPPORT_D / 2)])]
	for k in n + 1:
		var a := -PI / 2 + (PI / 2) * (float(k) / n)
		var u := Vector2(cos(a), sin(a))
		secs.append(PackedVector2Array([Vector2(zc, yc) + u * ri, Vector2(zc, yc) + u * (ri + SUPPORT_D)]))
	var out: Array[PackedVector3Array] = []
	for c in support_pillars(p):
		for k in secs.size() - 1:
			var pts := PackedVector3Array()
			for q in secs[k] + secs[k + 1]:
				for sx: float in [-1.0, 1.0]:
					var x: float = c.x + (sx * SUPPORT_W) / 2
					pts.push_back(Vector3(-x, -t - q.y, q.x) if over else Vector3(x, q.y, q.x))
			out.append(pts)
	return out


# The stretches of a pillar's stem between its collars, each {ym, ph}: middle and panel height.
static func pillar_stretches(yb: float, top: float) -> Array[Dictionary]:
	var z0 := yb + 0.45
	var z1 := top - 0.6
	var n := maxi(1, roundi((z1 - z0) / 2.6))
	var seg := (z1 - z0) / n
	var out: Array[Dictionary] = []
	for k in n:
		var ph := minf(seg * 0.72, 2)
		if ph >= 0.4:
			out.append({"ym": z0 + (k + 0.5) * seg, "ph": ph})
	return out


# One ear's hull points on the `side` (+1 or -1) of x, to be rounded by PILLAR_EAR.r.
static func pillar_ear(s: Dictionary, side: float) -> PackedVector3Array:
	var r: float = PILLAR_EAR.r
	var eh: float = s.ph * 0.34
	var xi := SUPPORT_W / 2 - 0.15
	var xo: float = SUPPORT_W / 2 + PILLAR_EAR.out - r
	var z: float = PILLAR_EAR.d / 2 - r
	var out := PackedVector3Array()
	for q: Vector2 in [Vector2(xi, -eh - 0.11 + r), Vector2(xo, -eh + 0.03 + r), Vector2(xo, eh - 0.03 - r), Vector2(xi, eh + 0.11 - r)]:
		out.push_back(Vector3(side * q.x, s.ym + q.y, z))
		out.push_back(Vector3(side * q.x, s.ym + q.y, -z))
	return out


static func support_ear_hulls(p: Dictionary) -> Array[PackedVector3Array]:
	var over := support_over(p)
	var out: Array[PackedVector3Array] = []
	for c in support_pillars(p):
		for s in pillar_stretches(c.y0, c.y1):
			for side: float in [-1.0, 1.0]:
				var pts := pillar_ear(s, side)
				for i in pts.size():
					var v := pts[i]
					pts[i] = Vector3(-(v.x + c.x), -PLATFORM_THICKNESS - v.y, v.z + c.z) if over else Vector3(v.x + c.x, v.y, v.z + c.z)
				out.append(pts)
	return out


# A gate's frame as cross-sections from the right leg's foot over the beam to the left one's: two parallel
# lists of (x, y) points, outer and inner, `inset` in from both edges.
static func gate_strip(p: Dictionary, inset := 0.0) -> Array[PackedVector2Array]:
	var t := PLATFORM_THICKNESS
	var d := SUPPORT_D
	var ri := GATE_BEND_R
	var rc := GATE_CORNER
	var xi: float = p.w / 2 + GATE_GAP
	var xw: float = p.w / 2 - 0.05
	var yl0 := -t / 2 - d / 2
	var yl1 := -t / 2 + d / 2
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var sec := func(o: Vector2, i: Vector2) -> void:
		var u := (i - o).normalized() * inset
		outer.push_back(o + u)
		inner.push_back(i - u)
	var arc := func(c: Vector2, ro: float, rin: float, a0: float, a1: float, n: int) -> void:
		for k in n + 1:
			var a := a0 + ((a1 - a0) * k) / n
			var u := Vector2(cos(a), sin(a))
			sec.call(c + u * ro, c + u * rin)
	sec.call(Vector2(xw, yl0), Vector2(xw, yl1))
	arc.call(Vector2(xi - ri, yl1 + ri), ri + d, ri, -PI / 2, 0.0, 8)
	arc.call(Vector2(xi - rc, p.h - d - rc), rc + d, rc, 0.0, PI / 2, 10)
	for i in range(outer.size() - 1, -1, -1):
		outer.push_back(Vector2(-outer[i].x, outer[i].y))
		inner.push_back(Vector2(-inner[i].x, inner[i].y))
	return [outer, inner]


# The gate's frames as hulls to be rounded by GATE_ROUND, one per pair of neighbouring sections.
static func gate_hulls(p: Dictionary) -> Array[PackedVector3Array]:
	var z := SUPPORT_W / 2 - GATE_ROUND
	var s := gate_strip(p, GATE_ROUND)
	var out: Array[PackedVector3Array] = []
	for at: float in [p.d / 2, -p.d / 2]:
		for k in s[0].size() - 1:
			var pts := PackedVector3Array()
			for q: Vector2 in [s[0][k], s[1][k], s[0][k + 1], s[1][k + 1]]:
				pts.push_back(Vector3(q.x, q.y, at + z))
				pts.push_back(Vector3(q.x, q.y, at - z))
			out.append(pts)
	return out


static func gate_leg_top(p: Dictionary) -> float:
	return p.h - SUPPORT_D - GATE_CORNER + 0.4


static func gate_ear_hulls(p: Dictionary) -> Array[PackedVector3Array]:
	var yb := -PLATFORM_THICKNESS / 2 + SUPPORT_D / 2 + GATE_BEND_R
	var cx: float = p.w / 2 + GATE_GAP + SUPPORT_D / 2
	var out: Array[PackedVector3Array] = []
	for at: float in [p.d / 2, -p.d / 2]:
		for leg: float in [1.0, -1.0]:
			for s in pillar_stretches(yb, gate_leg_top(p)):
				for side: float in [1.0, -1.0]:
					var pts := pillar_ear(s, side)
					for i in pts.size():
						var v := pts[i]
						pts[i] = Vector3(leg * (v.z + cx), v.y, at - leg * v.x)
					out.append(pts)
	return out


# Heights above the surface of the bar's axis and the cube's centre, and the chain's length between.
static func gate_hang(p: Dictionary) -> Dictionary:
	var pivot: float = p.h - SUPPORT_D / 2
	var cube := GATE_CUBE_LIFT + GATE_CUBE / 2
	return {"pivot": pivot, "cube": cube, "chain": pivot - (cube + GATE_CUBE / 2)}


# The links' centres as heights from the pivot, top first.
static func gate_links(p: Dictionary) -> PackedFloat64Array:
	var l := GATE_LINK
	var outer: float = l.straight + l.r + l.t
	var inner: float = l.straight + l.r - l.t
	var pitch: float = 2 * (l.straight + l.r) - 2 * l.t
	var top := RAIL_R - inner
	var bottom: float = -gate_hang(p).chain + outer
	var n := maxi(2, roundi((top - bottom) / pitch) + 1)
	var out := PackedFloat64Array()
	for k in n:
		out.push_back(top + ((bottom - top) * k) / (n - 1))
	return out


# --- Slabs, curves and ramps ---

# A slab's four sides in local space, clockwise seen from above (n, e, s, w), each from its first corner to
# its last; a bowed side is a quadratic curve through its ends, sampled.
static func slab_sides(p: Dictionary) -> Dictionary:
	var hx: float = p.w / 2
	var hz: float = p.d / 2
	var sh: Dictionary = p.get("shape", {})
	var g := func(side: String, key: String) -> float: return sh.get(side, {}).get(key, 0.0)
	var nw := Vector2(-(hx + g.call("w", "n")), -(hz + g.call("n", "w")))
	var ne := Vector2(hx + g.call("e", "n"), -(hz + g.call("n", "e")))
	var se := Vector2(hx + g.call("e", "s"), hz + g.call("s", "e"))
	var sw := Vector2(-(hx + g.call("w", "s")), hz + g.call("s", "w"))
	return {
		"n": _bowed(nw, ne, g.call("n", "bow"), Vector2(0, -1)),
		"e": _bowed(ne, se, g.call("e", "bow"), Vector2(1, 0)),
		"s": _bowed(se, sw, g.call("s", "bow"), Vector2(0, 1)),
		"w": _bowed(sw, nw, g.call("w", "bow"), Vector2(-1, 0)),
	}


static func _bowed(a: Vector2, b: Vector2, bow: float, outward: Vector2) -> PackedVector2Array:
	var length := a.distance_to(b)
	if bow == 0.0 or length < 1e-6:
		return PackedVector2Array([a, b])
	var normal := Vector2(b.y - a.y, a.x - b.x) / length
	if normal.dot(outward) < 0:
		normal = -normal
	var c := (a + b) / 2 + normal * (2 * bow)
	var n := clampi(ceili(length / SHAPE_STEP), 2, 32)
	var out := PackedVector2Array()
	for k in n + 1:
		var t := float(k) / n
		var u := 1 - t
		out.push_back(a * (u * u) + c * (2 * u * t) + b * (t * t))
	return out


static func slab_outline(p: Dictionary) -> PackedVector2Array:
	var s := slab_sides(p)
	var out := PackedVector2Array()
	for key: String in ["n", "e", "s", "w"]:
		var side: PackedVector2Array = s[key]
		out.append_array(side.slice(0, side.size() - 1))
	return out


# A treadmill's opening half sizes, each rod's centre z, radius and half length: {ox, oz, z, r, half}.
static func belt_rods(p: Dictionary) -> Dictionary:
	var ox: float = p.w / 2 - BELT_FRAME
	var oz: float = p.d / 2 - BELT_FRAME
	var n := maxi(1, roundi((2 * oz) / BELT_PITCH))
	var pitch := (2 * oz) / n
	var z := PackedFloat64Array()
	for i in n:
		z.push_back(-oz + pitch * (i + 0.5))
	return {"ox": ox, "oz": oz, "z": z, "r": minf(PLATFORM_THICKNESS - BELT_GAP, pitch - BELT_GAP) / 2, "half": ox - 0.02}


# A twisted slab's roll at local z, in radians: none at its near end, all of it at its far one.
static func twist_at(p: Dictionary, z: float) -> float:
	return deg_to_rad(p.get("twist", 0.0)) * clampf((p.d / 2 - z) / p.d, 0, 1)


static func twist_point(p: Dictionary, v: Vector3) -> Vector3:
	var a := twist_at(p, v.z)
	var c := cos(a)
	var s := sin(a)
	return Vector3(v.x * c - v.y * s, v.x * s + v.y * c, v.z)


static func curl_radius(p: Dictionary) -> float:
	return p.d / deg_to_rad(p.get("curl", 0.0))


# A local point carried round a curled slab's bend with the cross-section it is in.
static func curl_point(p: Dictionary, v: Vector3) -> Vector3:
	if not is_curled(p):
		return v
	var r := curl_radius(p)
	var a: float = (p.d / 2 - v.z) / r
	return Vector3(v.x, r * (1 - cos(a)) + v.y * cos(a), p.d / 2 - r * sin(a) + v.y * sin(a))


static func curl_reach(p: Dictionary) -> float:
	return absf(curl_radius(p)) * sin(minf(deg_to_rad(absf(p.curl)), PI / 2))


static func slab_point(p: Dictionary, v: Vector3) -> Vector3:
	return curl_point(p, twist_point(p, v))


# A ramp's height above its base at fraction `t` along it (0 at local +z): level landings, an S-curve between.
static func ramp_height(p: Dictionary, t: float) -> float:
	var s := clampf((t - RAMP_FLAT) / (1 - 2 * RAMP_FLAT), 0, 1)
	return p.rise * LAYER_H * s * s * (3 - 2 * s)


# A curve laid along its centre line, `length` long from end a (local +x) to end b. at(u, r) is the local
# point u along it and r out from the corner it turns round; param() maps a local point back to u.
class Strip:
	var s: float
	var length: float
	var sweep: float
	var inner: float
	var outer: float
	var big: float
	var arc: float
	var cs: float
	var sn: float

	func _init(p: Dictionary) -> void:
		inner = p.inner
		outer = p.outer
		s = minf(CURVE_STRAIGHT, maxf(0, inner))
		big = (inner + outer) / 2 - s
		sweep = deg_to_rad(p.get("sweep", 90.0))
		arc = big * sweep
		length = 2 * s + arc
		cs = cos(sweep)
		sn = sin(sweep)

	func at(u: float, r: float) -> Vector2:
		if u <= s:
			return Vector2(r, -u)
		if u >= s + arc:
			var e := u - s - arc
			return Vector2(s + (r - s) * cs - e * sn, -s - (r - s) * sn - e * cs)
		var a := (u - s) / big
		return Vector2(s + (r - s) * cos(a), -s - (r - s) * sin(a))

	# The nearest of the three runs, each clamped to its own length: past a half turn the straights share the
	# arc's open quarter, so a half-plane test can't tell them apart.
	func param(x: float, z: float) -> float:
		var dx := x - s
		var dz := z + s
		var a := atan2(-dz, dx)
		if a < 0:
			a += TAU
		var us := [clampf(-z, 0, s), s + big * minf(sweep, a), s + arc + clampf(-dx * sn - dz * cs, 0, s)]
		var rs := [clampf(x, inner, outer), clampf(s + Vector2(dx, dz).length(), inner, outer), clampf(s + dx * cs - dz * sn, inner, outer)]
		var best := 0.0
		var near := INF
		for i in 3:
			var d := at(us[i], rs[i]).distance_to(Vector2(x, z))
			if d < near - 1e-6:
				near = d
				best = us[i]
		return best


static func curve_sweep(p: Dictionary) -> float:
	return p.get("sweep", 90.0)


static func curve_segments(p: Dictionary) -> int:
	return roundi((CURVE_SEGMENTS * curve_sweep(p)) / 90)


# Stations along a curve's centre line: its ends, both ends of its arc, and `n` even steps round the arc.
static func curve_stations(strip: Strip, n: int) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	if strip.s > 0:
		out.push_back(0)
	for i in n + 1:
		out.push_back(strip.s + (strip.arc * i) / n)
	if strip.s > 0:
		out.push_back(strip.length)
	return out


# A rolled curve turns about the centre line of one end, which stays put, while the other end swings round
# and is nudged onto the grid. docs/levels.md. Build one per curve, then bend points with `at`.
class CurveRoll:
	var strip: Strip
	var turn: Basis
	var pivot: Vector3
	var nudge: Vector3
	var from_b: bool

	func _init(p: Dictionary) -> void:
		strip = Strip.new(p)
		from_b = p.get("rollAt", "a") == "b"
		var m: float = (p.inner + p.outer) / 2
		var axis := Vector3(0, 0, 1)
		pivot = Vector3(m, 0, 0)
		if from_b:
			var q := strip.at(strip.length, m)
			pivot = Vector3(q.x, 0, q.y)
			axis = Vector3(-strip.sn, 0, -strip.cs)
		var roll := deg_to_rad(p.get("roll", 0.0))
		turn = Basis(axis, roll)
		# The swinging end's offset from the pivot, along the end's own line and up. 64-bit scalars: 32-bit ones
		# round an exact half the other way from the web version, half a layer off.
		var s := strip.s
		var px := m if not from_b else s + (m - s) * strip.cs - s * strip.sn
		var pz := 0.0 if not from_b else -s - (m - s) * strip.sn - s * strip.cs
		var ex := m if from_b else s + (m - s) * strip.cs - s * strip.sn
		var ez := 0.0 if from_b else -s - (m - s) * strip.sn - s * strip.cs
		var kx := 0.0 if not from_b else -strip.sn
		var kz := 1.0 if not from_b else -strip.cs
		var wx := ex - px
		var wz := ez - pz
		var along := (kx * wx + kz * wz) * (1 - cos(roll))
		var rx := px + wx * cos(roll) + kx * along
		var ry := (kz * wx - kx * wz) * sin(roll)
		var rz := pz + wz * cos(roll) + kz * along
		var t := deg_to_rad(p.rot)
		var x: float = p.x + rx * cos(t) + rz * sin(t)
		var y: float = p.y + ry
		var z: float = p.z - rx * sin(t) + rz * cos(t)
		var d := Level.rot_xz(floorf(x + 0.5) - x, floorf(z + 0.5) - z, -p.rot)
		nudge = turn.inverse() * Vector3(d.x, floorf(y * 2 + 0.5) / 2 - y, d.y)

	func at(v: Vector3) -> Vector3:
		var u := strip.param(v.x, v.z) / strip.length
		var t := clampf(1 - u if from_b else u, 0, 1)
		return pivot + turn * (v + nudge * (t * t * (3 - 2 * t)) - pivot)


# --- Fences ---

# One fenceable side of a platform, clockwise round it seen from above. `at(s, inset)` is the local point
# `s` along it (degrees on a curve's arcs), `inset` in from the edge, with y the surface height there.
class FenceSide:
	var key: String
	var length: float
	var arc := false
	var knots := PackedFloat64Array()
	var _p: Dictionary
	var _strip: Strip
	var _pts: PackedVector2Array
	var _cum: PackedFloat64Array

	func _init(p: Dictionary, side_key: String, side_length: float) -> void:
		_p = p
		key = side_key
		length = side_length

	func at(s: float, k: float) -> Vector3:
		if _strip:
			var c := _strip
			var q := Vector2.ZERO
			match key:
				"a": q = Vector2(clampf(c.inner + s, c.inner + k, c.outer - k), -k)
				"b": q = c.at(c.length - k, clampf(c.outer - s, c.inner + k, c.outer - k))
				"outer": q = _edge(s, c.outer - k, k)
				"inner": q = _edge(90 - s, c.inner + k, k)
			return Vector3(q.x, 0, q.y)
		if not _pts.is_empty():
			var t := clampf(s, k, length - k)
			var i := 0
			while i < _pts.size() - 2 and _cum[i + 1] < t:
				i += 1
			var a := _pts[i]
			var l := _cum[i + 1] - _cum[i]
			var d := (_pts[i + 1] - a) / l
			var q := a + d * (t - _cum[i])
			return Vector3(q.x - d.y * k, 0, q.y + d.x * k)
		var hx: float = _p.w / 2
		var hz: float = _p.d / 2
		var v := Vector2.ZERO
		match key:
			"n": v = Vector2(clampf(-hx + s, -hx + k, hx - k), -hz + k)
			"e": v = Vector2(hx - k, clampf(-hz + s, -hz + k, hz - k))
			"s": v = Vector2(clampf(hx - s, -hx + k, hx - k), hz - k)
			"w": v = Vector2(-hx + k, clampf(hz - s, -hz + k, hz - k))
		return Vector3(v.x, Level.ramp_height(_p, (hz - v.y) / _p.d) if _p.type == "ramp" else 0.0, v.y)

	func _edge(q: float, r: float, k: float) -> Vector2:
		var e := minf(k, _strip.s)
		return _strip.at(clampf((clampf(q, 0, 90) / 90) * _strip.length, e, _strip.length - e), r)


static func fence_sides(p: Dictionary) -> Array[FenceSide]:
	var out: Array[FenceSide] = []
	if p.type == "curve":
		var c := Strip.new(p)
		var knot := (90 * c.s) / c.length
		for key: String in ["a", "outer", "b", "inner"]:
			var arc := key == "outer" or key == "inner"
			var side := FenceSide.new(p, key, 90.0 if arc else c.outer - c.inner)
			side._strip = c
			side.arc = arc
			if arc:
				side.knots = PackedFloat64Array([knot, 90 - knot])
			out.append(side)
		return out
	if is_shaped(p):
		var sides := slab_sides(p)
		for key: String in ["n", "e", "s", "w"]:
			var pts: PackedVector2Array = sides[key]
			var cum := PackedFloat64Array([0.0])
			for i in range(1, pts.size()):
				cum.push_back(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
			var side := FenceSide.new(p, key, cum[cum.size() - 1])
			side._pts = pts
			side._cum = cum
			side.knots = cum.slice(1, cum.size() - 1)
			out.append(side)
		return out
	for key: String in (["e", "w"] if p.type == "ramp" else ["n", "e", "s", "w"]):
		out.append(FenceSide.new(p, key, p.w if key == "n" or key == "s" else p.d))
	return out


# A side's fenced spans, sorted, clipped to the side and with empty ones dropped.
static func _fence_spans(f: Variant, length: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if f is bool:
		if f:
			out.append(Vector2(0, length))
		return out
	for q: Vector2 in f:
		var v := Vector2(maxf(0, minf(q.x, q.y)), minf(length, maxf(q.x, q.y)))
		if v.y - v.x > 1e-6:
			out.append(v)
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return out


# Where along a side a rail from `a` to `b` bends.
static func _fence_samples(p: Dictionary, side: FenceSide, a: float, b: float) -> PackedFloat64Array:
	var n := 1
	if side.arc:
		n = maxi(1, ceili(((b - a) / 90) * 12))
	elif p.type == "ramp":
		n = maxi(1, ceili(b - a))
	elif is_twisted(p) or is_curled(p):
		n = maxi(1, ceili((b - a) * 2))
	var out := PackedFloat64Array()
	for k in n + 1:
		out.push_back(a + ((b - a) * k) / n)
	for k in side.knots:
		if k > a + 1e-6 and k < b - 1e-6:
			var fresh := true
			for s in out:
				if absf(s - k) <= 1e-6:
					fresh = false
			if fresh:
				out.push_back(k)
	out.sort()
	return out


# A fence piece along the whole of one side of platform `p` (a key from fence_sides).
static func platform_fence(p: Dictionary, key: String) -> Array[Dictionary]:
	return legacy_fences(p, {key: true})


static func _r3(v: float) -> float:
	return roundf(v * 1000) / 1000


# An older level's fenced sides as fence pieces: spans that meet at a corner join into one fence, each
# running clockwise so its inside is on its right. A tilted slab's are dropped.
static func legacy_fences(p: Dictionary, spec: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if is_tilted(p):
		return out
	var sides := fence_sides(p)
	var rot := piece_rot(p)
	var bent := is_twisted(p) or is_curled(p)
	var base := func(side: FenceSide, at: float) -> Vector3:
		var q := side.at(at, FENCE_RAIL_INSET)
		if not bent:
			return q
		return slab_point(p, q + Vector3(0, FENCE_RAIL_Y, 0)) - Vector3(0, FENCE_RAIL_Y, 0)
	# Each span: {side, nodes: [{v, mid?}], start, end}.
	var spans: Array[Dictionary] = []
	for k in sides.size():
		var side := sides[k]
		for span in _fence_spans(spec.get(side.key, false), side.length):
			var a := span.x
			var b := span.y
			var cuts := PackedFloat64Array()
			if side.arc:
				cuts.push_back(a)
				for q in side.knots:
					if q > a + 1e-6 and q < b - 1e-6:
						cuts.push_back(q)
				cuts.push_back(b)
			else:
				cuts = _fence_samples(p, side, a, b)
			var nodes: Array[Dictionary] = [{"v": base.call(side, cuts[0])}]
			for i in range(1, cuts.size()):
				var node := {"v": base.call(side, cuts[i])}
				if side.arc and cuts[i - 1] >= side.knots[0] - 1e-6 and cuts[i] <= side.knots[1] + 1e-6:
					node.mid = base.call(side, (cuts[i - 1] + cuts[i]) / 2)
				nodes.append(node)
			spans.append({"side": k, "nodes": nodes, "start": a < 1e-6, "end": b > side.length - 1e-6})
	var n := spans.size()
	if n == 0:
		return out
	var links := func(i: int) -> bool:
		var s := spans[i]
		var t := spans[(i + 1) % n]
		var ps: Vector3 = s.nodes[-1].v
		var pt: Vector3 = t.nodes[0].v
		return s.end and t.start and t.side == (s.side + 1) % sides.size() and Vector2(ps.x - pt.x, ps.z - pt.z).length() < 1
	var all := true
	for i in n:
		all = all and links.call(i)
	var world := func(v: Vector3) -> Vector3: return origin_of(p) + yaw_basis(rot) * v
	for i in n:
		if not all and links.call((i + n - 1) % n):
			continue
		var run: Array[Dictionary] = []
		run.append_array(spans[i].nodes)
		var j := i
		while links.call(j % n) and j - i < n - 1:
			run.append_array(spans[(j + 1) % n].nodes.slice(1))
			j += 1
		var o: Vector3 = world.call(run[0].v)
		var rel := func(v: Vector3) -> Dictionary:
			var d: Vector3 = world.call(v) - o
			return {"x": _r3(d.x), "y": _r3(d.y), "z": _r3(d.z)}
		var path: Array = []
		for q in run.slice(1):
			var node: Dictionary = rel.call(q.v)
			node.bend = FENCE_RAIL_CORNER
			if q.has("mid"):
				node.mid = rel.call(q.mid)
			path.append(node)
		out.append({"type": "fence", "x": _r3(o.x), "y": _r3(o.y), "z": _r3(o.z), "rot": 0.0, "path": path})
		if all:
			break
	return out


# --- Node paths: tubes, rails, fences and beans ---

static func _v3(n: Dictionary) -> Vector3:
	return Vector3(n.x, n.y, n.z)


static func _node(v: Vector3, bend := 0.0, mid: Variant = null) -> Dictionary:
	var out := {"x": v.x, "y": v.y, "z": v.z, "bend": bend}
	if mid != null:
		out.mid = {"x": mid.x, "y": mid.y, "z": mid.z}
	return out


# Centreline nodes in the piece's local space, first end first, `lift` above the node points.
static func tube_nodes(p: Dictionary, lift := TUBE_R) -> PackedVector3Array:
	var up := Vector3(0, lift, 0)
	var out := PackedVector3Array([up])
	for n: Dictionary in p.path:
		out.push_back(_v3(n) + up)
	return out


# Each segment's centreline from its start node to its end one: its two ends, or with `mid` a curve through
# that point, round as seen from above with the height changing smoothly along it.
static func tube_segments(p: Dictionary, lift := TUBE_R) -> Array[PackedVector3Array]:
	var c := tube_nodes(p, lift)
	var out: Array[PackedVector3Array] = []
	for i in p.path.size():
		var a := c[i]
		var b := c[i + 1]
		if not p.path[i].has("mid"):
			out.append(PackedVector3Array([a, b]))
			continue
		out.append(_curved_segment(a, _v3(p.path[i].mid) + Vector3(0, lift, 0), b))
	return out


static func _curved_segment(a: Vector3, m: Vector3, b: Vector3) -> PackedVector3Array:
	var ax: float = a.x
	var az: float = a.z
	var bx: float = b.x
	var bz: float = b.z
	var mx: float = m.x
	var mz: float = m.z
	var dd := 2 * (ax * (mz - bz) + mx * (bz - az) + bx * (az - mz))
	var span := Vector2(bx - ax, bz - az).length() + Vector2(mx - ax, mz - az).length()
	var out := PackedVector3Array([a])
	if absf(dd) > 1e-3 * maxf(1, span * span):
		var sa := ax * ax + az * az
		var sm := mx * mx + mz * mz
		var sb := bx * bx + bz * bz
		var ux := (sa * (mz - bz) + sm * (bz - az) + sb * (az - mz)) / dd
		var uz := (sa * (bx - mx) + sm * (ax - bx) + sb * (mx - ax)) / dd
		var r := Vector2(ax - ux, az - uz).length()
		var t0 := atan2(az - uz, ax - ux)
		var tm := atan2(mz - uz, mx - ux)
		var t1 := atan2(bz - uz, bx - ux)
		# Sweep from a to b the way round that passes through m.
		var ccw := fposmod(tm - t0, TAU) < fposmod(t1 - t0, TAU)
		var total := fposmod(t1 - t0, TAU) if ccw else -fposmod(t0 - t1, TAU)
		var fm := (fposmod(tm - t0, TAU) if ccw else fposmod(t0 - tm, TAU)) / absf(total)
		var steps := maxi(maxi(8, ceili(absf(total) / (PI / 24))), ceili((absf(total) * r) / 0.5))
		for k in range(1, steps):
			var f := float(k) / steps
			var t := t0 + total * f
			var y: float = (a.y * (f - fm) * (f - 1)) / fm + (m.y * f * (f - 1)) / (fm * (fm - 1)) + (b.y * f * (f - fm)) / (1 - fm)
			out.push_back(Vector3(ux + r * cos(t), y, uz + r * sin(t)))
	else:
		var q := m * 2 - (a + b) * 0.5
		var steps := maxi(8, ceili((m.distance_to(a) + b.distance_to(m)) / 0.5))
		for k in range(1, steps):
			var f := float(k) / steps
			var g := 1 - f
			out.push_back(a * (g * g) + q * (2 * g * f) + b * (f * f))
	out.push_back(b)
	return out


# The box segment `k` and its curve keep to: between its two nodes on every axis, as an AABB.
static func mid_bounds(p: Dictionary, k: int) -> AABB:
	var c := tube_nodes(p, 0)
	return AABB(c[k], Vector3.ZERO).expand(c[k + 1])


# A curve point for segment `k` as close to `want` as keeps the whole curve inside mid_bounds.
static func fit_mid(p: Dictionary, k: int, want: Vector3) -> Vector3:
	var box := mid_bounds(p, k)
	var c := tube_nodes(p, 0)
	var centre := (c[k] + c[k + 1]) / 2
	var goal := want.clamp(box.position, box.end).snappedf(0.001)
	var fits := func(m: Vector3, axes: Array) -> bool:
		for q in _curved_segment(c[k], m, c[k + 1]):
			for i: int in axes:
				if q[i] < box.position[i] - 1e-3 or q[i] > box.end[i] + 1e-3:
					return false
		return true
	# The furthest from `from` toward `to` that still fits on `axes`.
	var furthest := func(from: Vector3, to: Vector3, axes: Array) -> Vector3:
		if fits.call(to, axes):
			return to
		var ok := 0.0
		var bad := 1.0
		for i in 24:
			var t := (ok + bad) / 2
			if fits.call(from.lerp(to, t).snappedf(0.001), axes):
				ok = t
			else:
				bad = t
		return from.lerp(to, ok).snappedf(0.001)
	var flat: Vector3 = furthest.call(Vector3(centre.x, goal.y, centre.z), goal, [0, 2])
	return furthest.call(Vector3(flat.x, centre.y, flat.z), flat, [1])


# One curve through every point with no corner anywhere, leaving along `d0` and arriving along `d1` if given.
static func smooth_curve(pts: PackedVector3Array, d0 := Vector3.ZERO, d1 := Vector3.ZERO) -> PackedVector3Array:
	var q := PackedVector3Array()
	for i in pts.size():
		if i == 0 or pts[i].distance_to(pts[i - 1]) > 1e-6:
			q.push_back(pts[i])
	if q.size() < 2:
		return q
	var n := q.size() - 1
	var tan := PackedVector3Array()
	for i in n + 1:
		if i == 0:
			tan.push_back((d0 if d0 != Vector3.ZERO else q[1] - q[0]).normalized())
		elif i == n:
			tan.push_back((d1 if d1 != Vector3.ZERO else q[n] - q[n - 1]).normalized())
		else:
			tan.push_back((q[i + 1] - q[i - 1]).normalized())
	var out := PackedVector3Array([q[0]])
	for i in n:
		var h := q[i].distance_to(q[i + 1])
		var steps := maxi(2, ceili(h / SMOOTH_STEP))
		for k in range(1, steps):
			var s := float(k) / steps
			var s2 := s * s
			var s3 := s2 * s
			out.push_back(q[i] * (2 * s3 - 3 * s2 + 1) + tan[i] * (h * (s3 - 2 * s2 + s)) + q[i + 1] * (-2 * s3 + 3 * s2) + tan[i + 1] * (h * (s3 - s2)))
		out.push_back(q[i + 1])
	return out


# Turns under this many degrees are float noise, not corners.
const TURN_EPS := 2e-3


# From the cross product, in 64-bit scalars: acos of a 32-bit dot loses every turn under 0.02 degrees.
static func _angle(a: Vector3, b: Vector3) -> float:
	var x := a.y * b.z - a.z * b.y
	var y := a.z * b.x - a.x * b.z
	var z := a.x * b.y - a.y * b.x
	return rad_to_deg(atan2(sqrt(x * x + y * y + z * z), a.x * b.x + a.y * b.y + a.z * b.z))


static func _tangent_in(s: PackedVector3Array) -> Vector3:
	return (s[s.size() - 1] - s[s.size() - 2]).normalized()


static func _tangent_out(s: PackedVector3Array) -> Vector3:
	return (s[1] - s[0]).normalized()


# Turn in degrees at each node, 0 at the two ends.
static func tube_turns(p: Dictionary, segs: Array[PackedVector3Array] = tube_segments(p)) -> PackedFloat64Array:
	var out := PackedFloat64Array([0.0])
	for k in range(1, segs.size()):
		out.push_back(_angle(_tangent_in(segs[k - 1]), _tangent_out(segs[k])))
	out.push_back(0.0)
	return out


# How far each node's arc reaches back and forward, shrunk where two arcs would overlap on one segment.
static func _tube_reach(p: Dictionary, c: PackedVector3Array, turns: PackedFloat64Array) -> PackedFloat64Array:
	var a := PackedFloat64Array()
	a.resize(c.size())
	for k in range(1, c.size() - 1):
		var n: Dictionary = p.path[k - 1]
		if n.bend > 0 and turns[k] >= TURN_EPS and turns[k] <= 179 and not n.has("mid") and not p.path[k].has("mid"):
			a[k] = n.bend * tan(deg_to_rad(turns[k]) / 2)
	for k in c.size() - 1:
		var l := c[k].distance_to(c[k + 1])
		var need := a[k] + a[k + 1]
		if need > l:
			a[k] = (a[k] * l) / need
			a[k + 1] = (a[k + 1] * l) / need
	return a


# The path's rings in local space from one end to the other. A path the sweep can't follow yields none.
static func tube_rings(p: Dictionary, lift := TUBE_R) -> Array[Geo.Ring]:
	if p.get("smooth", false):
		var pts := smooth_curve(tube_nodes(p, lift))
		var path: Array = []
		for v in pts.slice(1):
			path.append(_node(Vector3(v.x - pts[0].x, v.y - lift, v.z - pts[0].z)))
		return tube_rings({"path": path}, lift)
	var out: Array[Geo.Ring] = []
	var c := tube_nodes(p, lift)
	if c.size() < 2:
		return out
	for k in range(1, c.size()):
		if c[k].distance_to(c[k - 1]) < 1e-6:
			return out
	var segs := tube_segments(p, lift)
	var turns := tube_turns(p, segs)
	var reach := _tube_reach(p, c, turns)
	var first := _tangent_out(segs[0])
	out.append(Geo.Ring.new(c[0], first, first))
	for k in range(1, c.size()):
		var seg := segs[k - 1]
		for i in range(1, seg.size() - 1):
			var d := (seg[i + 1] - seg[i - 1]).normalized()
			out.append(Geo.Ring.new(seg[i], d, d))
		var din := _tangent_in(seg)
		if k == segs.size():
			out.append(Geo.Ring.new(c[k], din, din))
			break
		var next := segs[k]
		var dout := _tangent_out(next)
		if turns[k] < TURN_EPS:
			if seg.size() > 2 or next.size() > 2:
				out.append(Geo.Ring.new(c[k], din, din))
			continue
		if turns[k] > 179:
			out.append(Geo.Ring.new(c[k], din, din))
			out.append(Geo.Ring.new(c[k], dout, dout))
			continue
		var a := reach[k]
		if a <= 0:
			out.append(Geo.Ring.new(c[k], din, (din + dout).normalized()))
			continue
		var end := c[k] - din * a
		out.append(Geo.Ring.new(end, din, din))
		var th := deg_to_rad(turns[k])
		var rho := a / tan(th / 2)
		var u := (dout - din * din.dot(dout)).normalized()
		var centre := end + u * rho
		var n := maxi(2, ceili(th / (PI / 16)))
		for i in range(1, n + 1):
			var f := (th * i) / n
			var d := (din * cos(f) + u * sin(f)).normalized()
			out.append(Geo.Ring.new(centre - u * (rho * cos(f)) + din * (rho * sin(f)), d, d))
	return out


static func rings_to_world(p: Dictionary, rings: Array[Geo.Ring]) -> Array[Geo.Ring]:
	var b := yaw_basis(p.rot)
	var o := origin_of(p)
	var out: Array[Geo.Ring] = []
	for q in rings:
		out.append(Geo.Ring.new(o + b * q.c, b * q.d, b * q.m))
	return out


# World position of a path node (its surface point), node 0 being the piece's own origin.
static func tube_node_world(p: Dictionary, k: int) -> Vector3:
	return origin_of(p) + (yaw_basis(p.rot) * _v3(p.path[k - 1]) if k > 0 else Vector3.ZERO)


# A hoop's ring centre, unturned: where a tube mouth on that surface would be, a hair higher so its
# opening's bottom clears the floor.
static func hoop_ring(p: Dictionary) -> Geo.Ring:
	var d := yaw_basis(p.rot) * Vector3(0, 0, 1)
	return Geo.Ring.new(origin_of(p) + Vector3(0, TUBE_R + 0.01, 0), d, d)


# A fence's rail: over its nodes at FENCE_RAIL_Y, each end turning straight down into the surface.
static func fence_rings(p: Dictionary) -> Array[Geo.Ring]:
	var none: Array[Geo.Ring] = []
	if p.path.is_empty():
		return none
	var top := tube_nodes(p, FENCE_RAIL_Y)
	var first := top[0]
	var last := top[top.size() - 1]
	var down := Vector3(0, FENCE_RAIL_Y + FENCE_RAIL_FOOT, 0)
	var foot := first - down
	var up := Vector3(0, FENCE_RAIL_Y, 0) - foot
	var smooth: bool = p.get("smooth", false)
	var path: Array = [_node(first - foot, FENCE_RAIL_CORNER)]
	if smooth:
		var line := smooth_curve(top)
		for v in line.slice(1, line.size() - 1):
			path.append(_node(v - foot))
	else:
		for n: Dictionary in p.path.slice(0, p.path.size() - 1):
			path.append(_node(_v3(n) + up, n.bend, _v3(n.mid) + up if n.has("mid") else null))
	var end: Dictionary = p.path[-1]
	path.append(_node(last - foot, FENCE_RAIL_CORNER, _v3(end.mid) + up if end.has("mid") and not smooth else null))
	path.append(_node(last - down - foot))
	var out := tube_rings({"path": path}, 0)
	for q in out:
		q.c += foot
	return out


# --- Rails ---

static func rails_axis_y(lines: int) -> float:
	return -RAIL_R if lines == 1 else BALL_RADIUS - sqrt(pow(BALL_RADIUS + RAIL_R, 2) - pow(RAILS_GAUGE / 2, 2))


# The angle from straight up at which the ball touches a rail.
static func rails_contact(lines: int) -> float:
	return 0.0 if lines == 1 else atan2(RAILS_GAUGE / 2, BALL_RADIUS - rails_axis_y(2))


# Where an end's axis sits relative to the top of the platform it attaches to.
static func rail_end_axis(end: String) -> float:
	return RAILS_TOP_Y if end == "top" else -PLATFORM_THICKNESS / 2


# The way each end's stub heads, from the end toward the rails, in local space: [a, b].
static func _rails_end_dirs(p: Dictionary, level: Variant) -> Array[Vector3]:
	var m: int = p.path.size()
	var last: Dictionary = p.path[m - 1]
	var toward_a := _v3(p.path[0].mid) if p.path[0].has("mid") else _v3(p.path[0])
	var toward_b := _v3(last.mid) if last.has("mid") else (_v3(p.path[m - 2]) if m > 1 else Vector3.ZERO)
	var dir := func(kind: String, node: Vector3, toward: Vector3, yaw: Variant) -> Vector3:
		if yaw != null:
			return yaw_basis(yaw) * Vector3(0, 0, -1)
		if kind == "side" and level != null:
			var o := rot_xz(node.x, node.z, p.rot)
			var n := _wall_inward(level, p.x + o.x, p.z + o.y)
			if n != Vector2.ZERO:
				var l := rot_xz(-n.x, -n.y, -p.rot)
				return Vector3(l.x, 0, l.y)
		var v := toward - node
		v.y = 0
		return v.normalized() if v.length() > 1e-6 else Vector3(0, 0, -1)
	return [dir.call(p.a, Vector3.ZERO, toward_a, p.get("aYaw")), dir.call(p.b, _v3(last), toward_b, p.get("bYaw"))]


# An end's current heading as a yaw in degrees, 0 toward local -z, whether set or worked out.
static func rails_end_yaw(p: Dictionary, end: String, level: Variant = null) -> float:
	var d := _rails_end_dirs(p, level)[0 if end == "a" else 1]
	return _r3(rad_to_deg(atan2(-d.x, -d.z)))


# The rails' centre line in local space. Each end meets its platform square through a level stub; `level`
# supplies the wall and surface it meets. docs/levels.md "rails".
static func rails_rings(p: Dictionary, level: Variant = null) -> Array[Geo.Ring]:
	var none: Array[Geo.Ring] = []
	var m: int = p.path.size()
	if m == 0:
		return none
	var lift := rails_axis_y(p.lines) - RAILS_SINK
	var last: Dictionary = p.path[m - 1]
	var dirs := _rails_end_dirs(p, level)
	# Each end: its node lifted to the rail's axis level, the stub's far node, and the node past it.
	var end := func(kind: String, node: Vector3, outward: Vector3) -> Dictionary:
		var roll := 0.0 if kind == "end" else rail_end_axis(kind) - lift
		var at := node + Vector3(0, roll, 0)
		var out := {"at": at, "stub": at + outward * RAILS_STUB, "bend": 0.0}
		if kind == "side":
			out.past = at - outward * RAILS_EMBED
		elif kind == "top":
			var o := rot_xz(at.x, at.z, p.rot)
			var ground: Variant = surface_at(level, p.x + o.x, p.z + o.y) if level != null else null
			var y: float = (p.y + node.y if ground == null else ground) - p.y - FENCE_RAIL_FOOT - lift
			out.past = Vector3(at.x, y, at.z)
			out.bend = FENCE_RAIL_CORNER
		return out
	var a: Dictionary = end.call(p.a, Vector3.ZERO, dirs[0])
	var b: Dictionary = end.call(p.b, _v3(last), dirs[1])
	var head: Vector3 = a.get("past", a.at)
	var path: Array = []
	if a.has("past"):
		path.append(_node(a.at - head, a.bend))
	if p.get("smooth", false):
		var pts := PackedVector3Array([a.stub])
		for n: Dictionary in p.path.slice(0, m - 1):
			pts.push_back(_v3(n))
		pts.push_back(b.stub)
		for v in smooth_curve(pts, dirs[0], -dirs[1]):
			path.append(_node(v - head))
	else:
		path.append(_node(a.stub - head, RAILS_STUB_BEND))
		for n: Dictionary in p.path.slice(0, m - 1):
			path.append(_node(_v3(n) - head, n.bend, _v3(n.mid) - head if n.has("mid") else null))
		path.append(_node(b.stub - head, RAILS_STUB_BEND, _v3(last.mid) - head if last.has("mid") else null))
	path.append(_node(b.at - head, b.bend))
	if b.has("past"):
		path.append(_node(b.past - head))
	var out := tube_rings({"path": path}, lift)
	for q in out:
		q.c += head
	return out


# Each rail as {rings, off} for Geo.rail_sweep, and the points a single rail's closed ends are capped at.
static func rails_lines(p: Dictionary, rings: Array[Geo.Ring]) -> Dictionary:
	var lines: Array[Dictionary] = []
	var caps := PackedVector3Array()
	if rings.size() >= 2:
		var close_a: bool = p.a == "end"
		var close_b: bool = p.b == "end"
		if p.lines == 1:
			lines.append({"rings": rings, "off": 0.0})
			if close_a:
				caps.push_back(rings[0].c)
			if close_b:
				caps.push_back(rings[-1].c)
		elif close_a or close_b:
			lines.append({"rings": Geo.rails_loop(rings, RAILS_GAUGE / 2, close_a, close_b), "off": 0.0})
		else:
			lines.append({"rings": rings, "off": -RAILS_GAUGE / 2})
			lines.append({"rings": rings, "off": RAILS_GAUGE / 2})
	return {"lines": lines, "caps": caps}


# The inward normal of the platform side wall nearest (x, z) within RAILS_WALL_REACH, or zero.
static func _wall_inward(level: Dictionary, x: float, z: float) -> Vector2:
	var best := INF
	var out := Vector2.ZERO
	var v := Vector2(x, z)
	for q: Dictionary in level.pieces:
		if not is_platform(q):
			continue
		for poly in platform_footprint(q):
			var c := Vector2.ZERO
			for w in poly:
				c += w / poly.size()
			for i in poly.size():
				var a := poly[i]
				var b := poly[(i + 1) % poly.size()]
				if a.distance_to(b) < 1e-6:
					continue
				var d := v.distance_to(Geometry2D.get_closest_point_to_segment(v, a, b))
				if d < RAILS_WALL_REACH and d < best:
					best = d
					var e := (b - a).normalized()
					out = Vector2(-e.y, e.x)
					if out.dot(c - a) < 0:
						out = -out
	return out


# --- Things that move on a schedule ---

# A moving platform's route worked out once: where it is, relative to its start, at any time.
class Route:
	var piece: Dictionary
	var home: Vector3
	var yaw: Basis
	var _wait: float
	var _shift: float
	var _period: float
	# Per leg: from, to, travel seconds, wait seconds on arrival.
	var _legs: Array[Array] = []

	func _init(p: Dictionary) -> void:
		piece = p
		home = Level.origin_of(p)
		yaw = Level.yaw_basis(p.rot)
		var m: Dictionary = p.move
		_wait = m.wait
		_shift = m.offset
		var start := {"x": 0.0, "y": 0.0, "z": 0.0, "wait": m.wait}
		var order: Array = [start]
		order.append_array(m.stops)
		if m.loop == "loop":
			order.append(start)
		else:
			for k in range(m.stops.size() - 1, -1, -1):
				order.append(start if k == 0 else m.stops[k - 1])
		for k in order.size() - 1:
			var a := Vector3(order[k].x, order[k].y, order[k].z)
			var b := Vector3(order[k + 1].x, order[k + 1].y, order[k + 1].z)
			# The cosine ease peaks at pi/2 times the mean speed, so a leg takes that much longer.
			_legs.append([a, b, (a.distance_to(b) / maxf(1e-3, m.speed)) * (PI / 2), order[k + 1].wait])
		# The cycle opens with the wait at the start, so arriving back there adds none.
		if not _legs.is_empty():
			_legs[-1][3] = 0.0
		_period = _wait
		for l in _legs:
			_period += l[2] + l[3]

	# The offset from the start at time `t`, before `rot`.
	func offset(t: float) -> Vector3:
		if _legs.is_empty() or _period <= 1e-9:
			return Vector3.ZERO
		var u := fposmod(t + _shift, _period)
		if u < _wait:
			return Vector3.ZERO
		u -= _wait
		for l in _legs:
			if u < l[2]:
				return l[0].lerp(l[1], (1 - cos((PI * u) / l[2])) / 2)
			u -= l[2]
			if u < l[3]:
				return l[1]
			u -= l[3]
		return Vector3.ZERO

	# How far it has carried what rides it, and where its top's centre is, in the world.
	func shift(t: float) -> Vector3:
		return yaw * offset(t)

	func at(t: float) -> Vector3:
		return home + shift(t)


static func new_move() -> Dictionary:
	return {"speed": MOVER_SPEED, "wait": 0.0, "offset": 0.0, "loop": "pingpong", "stops": [{"x": 0.0, "y": 0.0, "z": -12.0, "wait": 0.0}]}


# What each moving platform carries: piece index to the index of the platform under it.
static func riders(level: Dictionary) -> Dictionary:
	var out := {}
	for si in level.pieces.size():
		var s: Dictionary = level.pieces[si]
		if not is_moving(s) or is_tilted(s):
			continue
		for pi in level.pieces.size():
			var p: Dictionary = level.pieces[pi]
			if not p.type in RIDES or absf(p.y - s.y) > 1e-3:
				continue
			var l := rot_xz(p.x - s.x, p.z - s.z, -s.rot)
			if absf(l.x) <= s.w / 2 + 1e-3 and absf(l.y) <= s.d / 2 + 1e-3:
				out[pi] = si
	return out


# A bean's centre line in the world and where it is on it at any time.
class BeanTrack:
	var piece: Dictionary
	var pts := PackedVector3Array()
	var s := PackedFloat64Array()
	var length: float
	var _heads := PackedVector3Array()
	var _closed: bool

	func _init(p: Dictionary) -> void:
		piece = p
		var yaw := Level.yaw_basis(p.rot)
		var o := Level.origin_of(p)
		for v in Level._bean_line(p):
			pts.push_back(o + yaw * v)
		s.push_back(0)
		for i in range(1, pts.size()):
			s.push_back(s[i - 1] + pts[i].distance_to(pts[i - 1]))
		length = s[s.size() - 1]
		var fwd := yaw * Vector3(0, 0, -1)
		for k in pts.size() - 1:
			var d := pts[k + 1] - pts[k]
			d.y = 0
			_heads.push_back(d.normalized() if d.length() > 1e-6 else fwd)
		if _heads.is_empty():
			_heads.push_back(fwd)
		_closed = pts.size() > 2 and pts[0].distance_to(pts[pts.size() - 1]) < 1e-5

	# How far along the track it is at time `t`: round and round on a loop; out and back on a ping-pong,
	# easing from and to rest at each end.
	func dist(t: float) -> float:
		var v := maxf(1e-3, piece.speed)
		var tt: float = t + piece.offset
		if length < 1e-9:
			return 0.0
		if piece.loop == "loop":
			return fposmod(tt, length / v) * v
		var e := minf(length / 2, Level.BEAN_EASE)
		var te := (2 * e) / v
		var run_t := (length + 2 * e) / v
		var wait := maxf(0, piece.wait)
		var u := fposmod(tt, 2 * (wait + run_t))
		if u < wait:
			return 0.0
		u -= wait
		if u < run_t:
			return _run(u, v, e, te, run_t)
		u -= run_t
		return length if u < wait else length - _run(u - wait, v, e, te, run_t)

	func _run(u: float, v: float, e: float, te: float, run_t: float) -> float:
		if u < te:
			return (v * u * u) / (2 * te)
		if u < run_t - te:
			return e + v * (u - te)
		return length - (v * (run_t - u) * (run_t - u)) / (2 * te)

	# Its centre and turn at time `t`, lying along local y of the returned basis.
	func at(t: float) -> Transform3D:
		var d := dist(t)
		var n := pts.size()
		var m := n - 1
		if m < 1:
			return Transform3D(_lie(_heads[0]), pts[0])
		var i := clampi(s.bsearch(d) - 1, 0, m - 1)
		var l := s[i + 1] - s[i]
		var f := (d - s[i]) / l if l > 1e-9 else 0.0
		var along := _heads[0]
		if piece.get("face", "") == "follow":
			# The track turns at each point of its line, so blend each segment's heading with its neighbour's.
			var k := i - 1 if f < 0.5 else i + 1
			k = posmod(k, m) if _closed else clampi(k, 0, m - 1)
			var w := absf(f - 0.5)
			var b := _heads[i] * (1 - w) + _heads[k] * w
			along = b.normalized() if b.length() > 1e-6 else _heads[i]
			# Which way it is travelling; held at a stop, the way it came in.
			var dir := signf(dist(t + 1e-3) - d)
			if dir == 0:
				dir = signf(d - dist(t - 1e-3))
			if dir < 0:
				along = -along
		return Transform3D(_lie(along), pts[i].lerp(pts[i + 1], f))

	# Laid flat along +x, then yawed to its axis: a shortest-arc turn would roll its pattern.
	func _lie(along: Vector3) -> Basis:
		var axis := Level.rot_xz(along.x, along.z, piece.get("turn", 0.0))
		return Basis(Vector3.UP, atan2(-axis.y, axis.x)) * Basis(Vector3(0, 0, -1), PI / 2)


# A bean's centre line in local space. A loop is the path wrapped round on itself so every corner rounds as an
# inside corner does, then cut where the round repeats.
static func _bean_line(p: Dictionary) -> PackedVector3Array:
	var lift := BEAN_R + BEAN_LIFT
	var c := tube_nodes(p, lift)
	if c.size() < 2:
		return PackedVector3Array([c[0]])
	var line := PackedVector3Array()
	if p.loop != "loop":
		for q in tube_rings(p, lift):
			line.push_back(q.c)
		return line if not line.is_empty() else PackedVector3Array([c[0]])
	var closed := c[c.size() - 1].distance_to(c[0]) < 1e-6
	var up := Vector3(0, lift, 0)
	var nodes: Array = [_node(up)]
	for n: Dictionary in p.path:
		nodes.append(_node(_v3(n) + up, n.bend, _v3(n.mid) + up if n.has("mid") else null))
	var last: Dictionary = nodes.pop_back() if closed else nodes[-1]
	if nodes.size() < 2:
		return PackedVector3Array([c[0]])
	var k := nodes.size() - 1
	var first: Dictionary = nodes[0].duplicate()
	first.bend = last.bend
	if closed and last.has("mid"):
		first.mid = last.mid
	var cut := _v3(first)
	if p.get("smooth", false):
		var pts := PackedVector3Array([_v3(nodes[k - 1]), _v3(nodes[k]), cut])
		for n: Dictionary in nodes.slice(1):
			pts.push_back(_v3(n))
		pts.push_back(cut)
		pts.push_back(_v3(nodes[1]))
		line = smooth_curve(pts)
	else:
		var middle := _node((_v3(nodes[k]) + _v3(first)) / 2)
		var turn: Array = [first] if first.has("mid") else [middle, first]
		if not first.has("mid"):
			cut = _v3(middle)
		var seq: Array = [nodes[k - 1], nodes[k]] + turn + nodes.slice(1) + turn + [nodes[1]]
		var o := _v3(seq[0])
		var path: Array = []
		for n: Dictionary in seq.slice(1):
			path.append(_node(_v3(n) - o, n.bend, _v3(n.mid) - o if n.has("mid") else null))
		for q in tube_rings({"path": path}, 0):
			line.push_back(q.c + o)
	# The segments of the line through the cut point: the round runs from the first to the last.
	var i1 := -1
	var i2 := -1
	for i in line.size() - 1:
		if Geometry3D.get_closest_point_to_segment(cut, line[i], line[i + 1]).distance_to(cut) < 1e-4:
			if i1 < 0:
				i1 = i
			i2 = i
	if i1 < 0 or i2 <= i1:
		return PackedVector3Array([c[0]])
	var out := PackedVector3Array([cut])
	for i in range(i1 + 1, i2 + 1):
		if line[i].distance_to(out[out.size() - 1]) > 1e-4:
			out.push_back(line[i])
	if out[out.size() - 1].distance_to(cut) > 1e-4:
		out.push_back(cut)
	else:
		out[out.size() - 1] = cut
	return out


# A bridge's rest pose in local space: hinge points (y, z) from the near anchor (local +z) to the far one,
# on a circular arc through the anchors so every link is exactly `seg` long, and each plank between them.
static func bridge_chain(p: Dictionary) -> Dictionary:
	var n := maxi(1, roundi(p.d / BRIDGE_PITCH))
	var seg: float = (p.d * (1 + (BRIDGE_SLACK if n > 1 else 0.0))) / n
	# Half-angle each link subtends at the arc centre: sin(n b) / sin(b) = d / seg.
	var b := 0.0
	if n > 1:
		var want: float = p.d / seg
		var lo := 1e-6
		var hi := PI / (2 * n)
		if sin(n * hi) / sin(hi) < want:
			for i in 60:
				var m := (lo + hi) / 2
				if sin(n * m) / sin(m) > want:
					lo = m
				else:
					hi = m
		b = (lo + hi) / 2
	var big := seg / (2 * sin(b)) if b > 0 else INF
	var hinges: Array[Vector3] = []
	for k in n + 1:
		if b == 0:
			hinges.append(Vector3(0, -BRIDGE_HINGE_DROP, p.d / 2 - k * seg))
		else:
			var phi := (n - 2 * k) * b
			hinges.append(Vector3(0, -BRIDGE_HINGE_DROP - big * (cos(phi) - cos(n * b)), big * sin(phi)))
	var planks: Array[Dictionary] = []
	for k in n:
		var a := hinges[k]
		var c := hinges[k + 1]
		planks.append({"at": (a + c) / 2, "tilt": rad_to_deg(atan2(c.y - a.y, a.z - c.z)), "len": seg - BRIDGE_PLANK_GAP})
	return {"seg": seg, "hinges": hinges, "planks": planks}


# --- Solid parts, holes and footprints ---

# A piece's boxes in local space, before its turn and place: {at, size, r}.
static func piece_boxes(p: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match p.type:
		"block":
			out.append({"at": Vector3(0, p.h / 2, 0), "size": Vector3(p.w, p.h, p.d), "r": minf(minf(BLOCK_R, p.w / 2), minf(p.h / 2, p.d / 2))})
		"blockade":
			out.append({"at": Vector3(0, BLOCKADE_H / 2, 0), "size": Vector3(BLOCKADE_W, BLOCKADE_H, BLOCKADE_D), "r": BLOCKADE_R})
		"barrier":
			var h := BARRIER_H - BARRIER_LEG
			out.append({"at": Vector3(0, BARRIER_LEG + h / 2, 0), "size": Vector3(BARRIER_W, h, BARRIER_D), "r": BARRIER_R})
		"support":
			for c in support_pillars(p):
				var mid: float = (c.y0 + c.y1) / 2
				out.append({"at": Vector3(c.x, -PLATFORM_THICKNESS - mid if support_over(p) else mid, c.z), "size": Vector3(SUPPORT_W, c.y1 - c.y0, SUPPORT_D), "r": 0.0})
	return out


# Upright cylinders standing on the piece's y: {r, h, x, y0}.
static func piece_cylinders(p: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match p.type:
		"barrier":
			for x: float in [BARRIER_LEG_X, -BARRIER_LEG_X]:
				out.append({"r": BARRIER_LEG_R, "h": BARRIER_LEG + 0.1, "x": x, "y0": 0.0})
		"column":
			out.append({"r": COLUMN_R, "h": p.h, "x": 0.0, "y0": 0.0})
		"pillar":
			out.append({"r": PILLAR_R, "h": PILLAR_H - PILLAR_CAP, "x": 0.0, "y0": 0.0})
			out.append({"r": PILLAR_R + PILLAR_COLLAR.r, "h": PILLAR_COLLAR.h, "x": 0.0, "y0": PILLAR_H - PILLAR_CAP})
			out.append({"r": PILLAR_R + PILLAR_RING.r, "h": PILLAR_RING.h, "x": 0.0, "y0": 0.0})
		"spinner":
			out.append({"r": SPINNER_HUB_R, "h": SPINNER_HEIGHT + 0.05, "x": 0.0, "y0": 0.0})
		"goal":
			out.append({"r": GOAL_R, "h": GOAL_DISC_H, "x": 0.0, "y0": 0.0})
	return out


static func _rect(w: float, d: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-w / 2, -d / 2), Vector2(w / 2, -d / 2), Vector2(w / 2, d / 2), Vector2(-w / 2, d / 2)])


static func _place(p: Dictionary, rot: float, pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in pts:
		var o := rot_xz(v.x, v.y, rot)
		out.push_back(Vector2(p.x + o.x, p.z + o.y))
	return out


# A hole's outline in world XZ.
static func hole_footprint(h: Dictionary) -> PackedVector2Array:
	return _place(h, h.get("rot", 0.0), _rect(h.w, h.d))


static func hole_turned(h: Dictionary) -> bool:
	return h.type == "hole" and (h.get("tilt", 0.0) != 0.0 or h.get("roll", 0.0) != 0.0)


static func _takes_holes(p: Dictionary) -> bool:
	return p.type == "slab" and not is_moving(p) and not is_twisted(p) and not is_curled(p) and not is_belt(p)


# Holes cut into a tilted or rolled slab: those lying flat on its top, as outlines in the slab's own x-z.
static func hole_cuts(level: Dictionary, p: Dictionary) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if not _takes_holes(p) or not is_tilted(p):
		return out
	var inv := frame_of(p).affine_inverse()
	for h: Dictionary in level.pieces:
		if h.type != "hole":
			continue
		var f := inv * frame_of(h)
		var pts := PackedVector2Array()
		var flat := true
		for v in _rect(h.w, h.d):
			var l := f * Vector3(v.x, 0, v.y)
			flat = flat and absf(l.y) < 1e-3
			pts.push_back(Vector2(l.x, l.z))
		if flat:
			out.append(pts)
	return out


# Holes cut into a level slab, in world XZ: those resting on its top surface.
static func holes_on(level: Dictionary, p: Dictionary) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if not _takes_holes(p) or is_tilted(p):
		return out
	for h: Dictionary in level.pieces:
		if h.type == "hole" and not hole_turned(h) and absf(h.y - p.y) < 1e-6:
			out.append(hole_footprint(h))
	return out


# A platform's top as convex polygons in world XZ (a curve is a row of quads along it).
static func platform_footprint(p: Dictionary) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if is_tilted(p):
		return out
	var rot := piece_rot(p)
	if is_shaped(p):
		var o := _place(p, rot, slab_outline(p))
		var t := Geometry2D.triangulate_polygon(o)
		for k in range(0, t.size(), 3):
			out.append(PackedVector2Array([o[t[k]], o[t[k + 1]], o[t[k + 2]]]))
	elif p.type == "slab" or p.type == "ramp":
		var q := _rect(p.w, p.d)
		if is_curled(p):
			q[0].y = p.d / 2 - curl_reach(p)
			q[1].y = q[0].y
		out.append(_place(p, rot, q))
	elif p.type == "curve":
		var c := Strip.new(p)
		var us := curve_stations(c, curve_segments(p))
		for i in us.size() - 1:
			out.append(_place(p, rot, PackedVector2Array([c.at(us[i], c.inner), c.at(us[i], c.outer), c.at(us[i + 1], c.outer), c.at(us[i + 1], c.inner)])))
	return out


static func _bounds(poly: PackedVector2Array) -> Rect2:
	var out := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		out = out.expand(v)
	return out


# Separating-axis test that treats edge-to-edge contact (the normal seam) as not overlapping.
static func _convex_overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for poly: PackedVector2Array in [a, b]:
		for i in poly.size():
			var e := poly[(i + 1) % poly.size()] - poly[i]
			if e.length() < 1e-9:
				continue
			var n := Vector2(e.y, -e.x).normalized()
			var min_a := INF
			var max_a := -INF
			var min_b := INF
			var max_b := -INF
			for v in a:
				var d := v.dot(n)
				min_a = minf(min_a, d)
				max_a = maxf(max_a, d)
			for v in b:
				var d := v.dot(n)
				min_b = minf(min_b, d)
				max_b = maxf(max_b, d)
			if max_a <= min_b + OVERLAP_EPS or max_b <= min_a + OVERLAP_EPS:
				return false
	return true


# Lowest and highest top-surface y of a platform.
static func y_range(p: Dictionary) -> Vector2:
	var far: float = p.y
	if is_curled(p):
		far += curl_radius(p) * (1 - cos(minf(deg_to_rad(absf(p.curl)), PI)))
	elif p.type == "ramp":
		far += p.rise * LAYER_H
	return Vector2(minf(p.y, far), maxf(p.y, far))


# Index pairs of platforms whose bodies intersect. Pieces that merely touch are fine.
static func platform_overlaps(level: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var at := PackedInt32Array()
	var polys: Array = []
	var boxes: Array = []
	var bounds: Array[Rect2] = []
	var ys := PackedVector2Array()
	for i in level.pieces.size():
		var p: Dictionary = level.pieces[i]
		if not is_platform(p):
			continue
		var fp := platform_footprint(p)
		if fp.is_empty():
			continue
		var rects: Array[Rect2] = []
		var all := _bounds(fp[0])
		for q in fp:
			rects.append(_bounds(q))
			all = all.merge(rects[-1])
		at.push_back(i)
		polys.append(fp)
		boxes.append(rects)
		bounds.append(all)
		ys.push_back(y_range(p))
	for i in at.size():
		for j in range(i + 1, at.size()):
			if minf(ys[i].y, ys[j].y) - maxf(ys[i].x, ys[j].x) + PLATFORM_THICKNESS <= OVERLAP_EPS or not bounds[i].intersects(bounds[j]):
				continue
			if _any_overlap(polys[i], boxes[i], bounds[j], polys[j], boxes[j]):
				out.append(Vector2i(at[i], at[j]))
	return out


static func _any_overlap(pa: Array, ba: Array, bound: Rect2, pb: Array, bb: Array) -> bool:
	for i in pa.size():
		if not ba[i].intersects(bound):
			continue
		for j in pb.size():
			if ba[i].intersects(bb[j]) and _convex_overlap(pa[i], pb[j]):
				return true
	return false


static func _in_convex(poly: PackedVector2Array, v: Vector2) -> bool:
	var side := 0.0
	for i in poly.size():
		var a := poly[i]
		var c := (poly[(i + 1) % poly.size()] - a).cross(v - a)
		if absf(c) < 1e-6:
			continue
		if side == 0:
			side = signf(c)
		elif signf(c) != side:
			return false
	return true


# Top-surface y of a platform at world (x, z), assuming the point is on it.
static func platform_height_at(p: Dictionary, x: float, z: float) -> float:
	if p.type == "curve":
		return p.y
	var l := rot_xz(x - p.x, z - p.z, -p.get("rot", 0.0))
	if is_curled(p):
		var r := curl_radius(p)
		var a := minf(asin(clampf((p.d / 2 - l.y) / absf(r), 0, 1)), deg_to_rad(absf(p.curl)))
		return p.y + r * (1 - cos(a))
	if is_twisted(p):
		return p.y + l.x * tan(clampf(twist_at(p, l.y), -1.55, 1.55))
	if p.type == "ramp":
		return p.y + ramp_height(p, (p.d / 2 - l.y) / p.d)
	return p.y


# Top-surface y of the highest platform under (x, z), or null over open air.
static func surface_at(level: Dictionary, x: float, z: float) -> Variant:
	var best: Variant = null
	var v := Vector2(x, z)
	for p: Dictionary in level.pieces:
		if not is_platform(p):
			continue
		# No platform reaches further from its origin than this.
		var reach: float = p.outer * 1.5 + 4 if p.type == "curve" else p.w + p.d + 32
		if absf(p.x - x) > reach or absf(p.z - z) > reach:
			continue
		for q in platform_footprint(p):
			if _in_convex(q, v):
				var y := platform_height_at(p, x, z)
				if best == null or y > best:
					best = y
				break
	return best


# The height below which a fallen ball respawns: RESPAWN_DROP under the lowest thing in the level.
static func respawn_y(level: Dictionary) -> float:
	var low := INF
	for p: Dictionary in level.pieces:
		low = minf(low, p.y)
		if p.type == "ramp" or is_curled(p):
			low = minf(low, y_range(p).x)
		if is_path(p):
			for n: Dictionary in p.path:
				low = minf(low, p.y + n.y)
		if is_moving(p):
			for s: Dictionary in p.move.stops:
				low = minf(low, p.y + s.y)
	return (low if is_finite(low) else 0.0) - RESPAWN_DROP


static func start_of(level: Dictionary) -> Dictionary:
	for p: Dictionary in level.pieces:
		if p.type == "start":
			return p
	return {}


# --- Making, checking and reading levels ---

static func new_piece(type: String, x := 0.0, y := 0.0, z := 0.0) -> Dictionary:
	var out := {"type": type, "x": x, "y": y, "z": z}
	var more := {}
	match type:
		"slab": more = {"w": LANE_WIDTH, "d": 16.0, "rot": 0.0, "tilt": 0.0}
		"curve": more = {"inner": 8.0, "outer": 8 + LANE_WIDTH, "rot": 0.0}
		"ramp": more = {"w": LANE_WIDTH, "d": 24.0, "rot": 0.0, "rise": RAMP_RISE}
		"fence": more = {"rot": 0.0, "path": [_node(Vector3(0, 0, -8), FENCE_RAIL_CORNER)]}
		"bridge": more = {"w": 4.0, "d": 8.0, "rot": 0.0}
		"rails": more = {"rot": 0.0, "path": [_node(Vector3(0, 0, -12))], "smooth": true, "lines": 2, "a": "top", "b": "top"}
		"plank": more = {"w": 4.0, "h": 8.0, "rot": 0.0, "tilt": 0.0}
		"seesaw": more = {"w": 4.0, "d": 8.0, "h": SEESAW_PIVOT_H, "rot": 0.0, "tilt": 10.0}
		"board": more = {"w": 4.0, "d": 8.0, "rot": 0.0, "tilt": 0.0}
		"support": more = {"w": 6.0, "h": SUPPORT_RISE, "rot": 0.0}
		"gate": more = {"w": LANE_WIDTH, "d": GATE_D, "h": GATE_H, "rot": 0.0}
		"kicker": more = {"w": KICKER_W, "d": KICKER_D, "h": KICKER_H, "rot": 0.0}
		"hole": more = {"w": 4.0, "d": 4.0, "rot": 0.0}
		"block": more = {"w": 4.0, "h": 1.2, "d": 4.0, "rot": 0.0}
		"blockade", "barrier", "cube", "hoop": more = {"rot": 0.0}
		"column": more = {"h": COLUMN_H}
		"crate": more = {"w": CRATE_W, "h": CRATE_H, "d": CRATE_D, "rot": 0.0}
		"barrel": more = {"r": BARREL_R, "h": BARREL_H, "rot": 0.0}
		"jump": more = {"w": JUMP_W, "d": JUMP_D, "rot": 0.0, "rise": JUMP_RISE}
		"stool": more = {"w": STOOL_W, "h": STOOL_H, "d": STOOL_D, "rot": 0.0, "track": STOOL_TRACK, "offset": 0.0}
		"bean": more = {"rot": 0.0, "r": BEAN_R, "len": BEAN_LEN, "speed": BEAN_SPEED, "wait": 0.0, "offset": 0.0, "loop": "pingpong", "path": [_node(Vector3(0, 0, -12))]}
		"spinner": more = {"length": 8.0, "speed": 1.2}
		"goal": more = {"r": GOAL_R}
		"tube": more = {"rot": 0.0, "path": [_node(Vector3(0, 0, -3), TUBE_BEND), _node(Vector3(0, 3, -3), TUBE_BEND), _node(Vector3(0, 3, -9), TUBE_BEND), _node(Vector3(0, 0, -9), TUBE_BEND), _node(Vector3(0, 0, -12))]}
	out.merge(more)
	return out


# Extra add buttons in the editor: a named preset of an existing type, listed after that type.
const PIECE_VARIANTS := [
	{"name": "long kicker", "base": "kicker", "set": {"h": 1.5, "flat": 6.0}},
	{"name": "side kicker", "base": "kicker", "set": {"w": 1.0, "top": 0.4}},
	{"name": "sliding kicker", "base": "kicker", "set": {"track": KICKER_TRACK, "offset": 0.0}},
	{"name": "treadmill", "base": "slab", "set": {"d": 8.0, "belt": true}},
	{"name": "glass", "base": "slab", "set": {"glass": true}},
	{"name": "curl", "base": "slab", "set": {"curl": CURL_DEFAULT}},
	{"name": "C curve", "base": "curve", "set": {"sweep": 180.0}},
	{"name": "3/4 curve", "base": "curve", "set": {"sweep": 270.0}},
]


# What stops a level loading or saving, in words for the editor.
static func problems(level: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for t: String in ["start", "goal"]:
		var n := 0
		for p: Dictionary in level.pieces:
			if p.type == t:
				n += 1
		if n != 1:
			out.append("needs exactly one %s, has %d" % [t, n])
	for i in level.pieces.size():
		for why in piece_problems(level.pieces[i]):
			out.append("piece %d: %s" % [i, why])
	for pair in platform_overlaps(level):
		out.append("platforms %d and %d overlap" % [pair.x, pair.y])
	return out


static func piece_problems(p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var check := func(bad: bool, why: String) -> void:
		if bad:
			out.append(why)
	if p.get("mirror", false):
		check.call(not p.type in MIRRORED, "a %s can't be mirrored" % p.type)
	if (is_platform(p) or p.type in ["bridge", "plank", "seesaw", "board", "support", "gate"]):
		check.call(absf(p.y / HEIGHT_STEP - roundf(p.y / HEIGHT_STEP)) > 1e-6, "%s y must be a multiple of %s" % [p.type, HEIGHT_STEP])
	match p.type:
		"slab":
			if is_belt(p):
				check.call(is_tilted(p) or is_moving(p) or is_twisted(p) or is_curled(p), "a treadmill can't tilt, roll, twist, curl or move")
				check.call(minf(p.w, p.d) < BELT_MIN, "treadmill w and d must be at least %s" % BELT_MIN)
			if is_curled(p):
				check.call(is_tilted(p) or is_twisted(p) or is_moving(p), "a curled slab can't tilt, roll, twist or move")
				if absf(p.curl) > CURL_MAX:
					out.append("curl must be within ±%d°" % CURL_MAX)
				elif absf(curl_radius(p)) < CURL_MIN_R:
					out.append("a slab curled %s° must be at least %s deep" % [p.curl, ceilf(CURL_MIN_R * deg_to_rad(absf(p.curl)) * 2) / 2])
			if is_shaped(p):
				_shape_problems(p, check)
		"curve":
			check.call(p.inner >= p.outer, "curve inner must be less than outer")
			check.call(p.inner < 0, "curve inner must be >= 0")
			check.call(not curve_sweep(p) in CURVE_SWEEPS, "curve sweep must be 90, 180, 270")
			check.call(curve_sweep(p) == 270 and p.inner < CURVE_34_MIN_INNER, "a 3/4 curve's inner must be at least %s, or its two ends cross" % CURVE_34_MIN_INNER)
		"ramp":
			check.call(p.rise != roundf(p.rise), "ramp rise must be a whole number of layers")
		"support":
			check.call(fposmod(p.get("roll", 0.0), 180.0) != 0, "a support rolls 0 or 180, nothing between")
			check.call(support_reach(p) < SUPPORT_MIN_REACH - 1e-9, "a support's reach must be at least %s" % SUPPORT_MIN_REACH)
			var c := support_pillars(p)[0]
			check.call(c.y0 > c.y1 - 0.3, "a support's reach is too big for its height: its bend would reach past the top")
		"crate":
			check.call(minf(p.w, minf(p.h, p.d)) <= 0, "crate w, h and d must be positive")
		"barrel":
			check.call(minf(p.r, p.h) <= 0, "barrel r and h must be positive")
		"stool":
			var along := stool_along_z(p)
			check.call(minf(p.w, minf(p.h, p.d)) <= 0, "stool w, h and d must be positive")
			check.call(p.track < (p.d if along else p.w), "stool track must be at least its %s" % ("depth" if along else "width"))
		"bean":
			check.call(p.len < 2 * BEAN_R, "bean len must be at least twice its r")
			check.call(p.speed <= 0, "bean speed must be positive")
			check.call(p.wait < 0, "bean wait can't be negative")
		"jump":
			check.call(minf(p.w, p.d) < 2 * JUMP_RUN + 1, "jump pad w and d must be at least %s" % (2 * JUMP_RUN + 1))
			check.call(p.rise <= 0, "jump pad rise must be positive")
		"kicker":
			if is_sliding(p):
				check.call(p.track < p.w, "kicker track must be at least its width")
				check.call(p.get("roll", 0.0) != 0 or p.get("tilt", 0.0) != 0, "a sliding kicker can't roll or tilt")
			if p.has("top"):
				check.call(p.top <= 0 or p.top > p.w, "a side kicker's top must be above 0 and at most its width")
		"gate":
			var chain: float = gate_hang(p).chain
			check.call(chain < 1, "gate h must be at least %s" % (p.h - chain + 1))
			check.call(p.w <= 0 or p.d < SUPPORT_W + 2 * GATE_CHAIN_R, "gate w must be positive and d at least %s" % (SUPPORT_W + 2 * GATE_CHAIN_R))
		"plank":
			check.call(p.get("base", 0.0) < 0, "plank base can't be negative")
		"seesaw":
			check.call(p.h < SEESAW_T, "seesaw h must be at least %s" % SEESAW_T)
		"bridge":
			check.call(p.d < 2 * BRIDGE_PITCH, "bridge must span at least %s" % (2 * BRIDGE_PITCH))
	return out


static func _shape_problems(p: Dictionary, check: Callable) -> void:
	var g := func(side: String, key: String) -> float: return p.shape.get(side, {}).get(key, 0.0)
	check.call(is_tilted(p) or is_twisted(p) or is_curled(p) or is_belt(p) or is_moving(p), "a shaped slab can't tilt, roll, twist, curl, move or be a treadmill")
	check.call(p.w + g.call("e", "n") + g.call("w", "n") < 1, "the slab's north end must stay at least 1 across")
	check.call(p.w + g.call("e", "s") + g.call("w", "s") < 1, "the slab's south end must stay at least 1 across")
	check.call(p.d + g.call("n", "e") + g.call("s", "e") < 1, "the slab's east end must stay at least 1 across")
	check.call(p.d + g.call("n", "w") + g.call("s", "w") < 1, "the slab's west end must stay at least 1 across")
	check.call(g.call("n", "bow") + g.call("s", "bow") <= -(p.d - 1) or g.call("e", "bow") + g.call("w", "bow") <= -(p.w - 1), "the slab's sides bow in so far they meet")


# Fields each type reads from a file, in the order they are written: [required], {optional: default}, and the
# numbers kept only when they are not zero.
const FIELDS := {
	"start": [[], {}, []],
	"slab": [["w", "d"], {"rot": 0.0, "tilt": 0.0}, ["roll", "twist", "curl"]],
	"curve": [["inner", "outer"], {"rot": 0.0}, []],
	"ramp": [["w", "d"], {"rot": 0.0}, []],
	"fence": [[], {"rot": 0.0}, []],
	"bridge": [["w", "d"], {"rot": 0.0}, []],
	"rails": [[], {"rot": 0.0}, []],
	"plank": [["w", "h"], {"rot": 0.0, "tilt": 0.0}, []],
	"board": [[], {"w": 4.0, "d": 8.0, "rot": 0.0, "tilt": 0.0}, ["roll"]],
	"seesaw": [["w", "d"], {"h": SEESAW_PIVOT_H, "rot": 0.0, "tilt": 0.0}, []],
	"kicker": [[], {"w": KICKER_W, "d": KICKER_D, "h": KICKER_H, "rot": 0.0}, []],
	"support": [["w", "h"], {"rot": 0.0}, ["roll"]],
	"gate": [[], {"w": LANE_WIDTH, "d": GATE_D, "h": GATE_H, "rot": 0.0}, []],
	"block": [["w", "h", "d"], {"rot": 0.0}, []],
	"blockade": [[], {"rot": 0.0}, ["roll", "tilt"]],
	"pillar": [[], {}, ["rot", "roll", "tilt"]],
	"bumper": [[], {}, ["rot", "roll", "tilt"]],
	"magnet": [[], {}, ["rot", "roll", "tilt"]],
	"column": [[], {"h": COLUMN_H}, ["rot", "roll", "tilt"]],
	"barrier": [[], {"rot": 0.0}, ["roll", "tilt"]],
	"crate": [[], {"w": CRATE_W, "h": CRATE_H, "d": CRATE_D, "rot": 0.0}, ["roll", "tilt"]],
	"cube": [[], {"rot": 0.0}, ["roll", "tilt"]],
	"barrel": [[], {"r": BARREL_R, "h": BARREL_H, "rot": 0.0}, ["roll", "tilt"]],
	"jump": [[], {"w": JUMP_W, "d": JUMP_D, "rot": 0.0, "rise": JUMP_RISE}, ["roll", "tilt"]],
	"stool": [[], {"w": STOOL_W, "h": STOOL_H, "d": STOOL_D, "rot": 0.0, "track": STOOL_TRACK, "offset": 0.0}, []],
	"hole": [["w", "d"], {"rot": 0.0}, ["tilt", "roll"]],
	"bean": [[], {"rot": 0.0, "r": BEAN_R, "len": BEAN_LEN, "speed": BEAN_SPEED, "wait": 0.0, "offset": 0.0}, []],
	"spinner": [["length", "speed"], {}, []],
	"goal": [[], {}, []],
	"tube": [[], {"rot": 0.0}, []],
	"hoop": [[], {"rot": 0.0}, ["roll", "tilt"]],
}


class Reader:
	var errors: Array[String] = []

	func num(v: Variant, what: String) -> float:
		if (v is float or v is int) and is_finite(v):
			return float(v)
		errors.append("%s must be a finite number" % what)
		return 0.0

	func point(raw: Variant, what: String) -> Dictionary:
		var n: Dictionary = raw if raw is Dictionary else {}
		return {"x": num(n.get("x"), what + ".x"), "y": num(n.get("y"), what + ".y"), "z": num(n.get("z"), what + ".z")}

	func path(raw: Variant, i: int) -> Array:
		var out: Array = []
		if not raw is Array:
			errors.append("piece %d: needs a path array" % i)
			return out
		for k: int in raw.size():
			var node := point(raw[k], "piece %d.path[%d]" % [i, k])
			node.bend = num(raw[k].get("bend", 0.0), "bend")
			if raw[k].get("mid") is Dictionary:
				node.mid = point(raw[k].mid, "piece %d.path[%d].mid" % [i, k])
			out.append(node)
		return out

	func move(m: Dictionary, i: int) -> Dictionary:
		var stops: Array = []
		var raw: Variant = m.get("stops")
		for q: Dictionary in (raw if raw is Array else []):
			stops.append({"x": num(q.get("x", 0.0), "stop x"), "y": num(q.get("y", 0.0), "stop y"), "z": num(q.get("z", 0.0), "stop z"), "wait": num(q.get("wait", 0.0), "stop wait")})
		return {"speed": num(m.get("speed", MOVER_SPEED), "piece %d speed" % i), "wait": num(m.get("wait", 0.0), "wait"), "offset": num(m.get("offset", 0.0), "offset"), "loop": "loop" if m.get("loop") == "loop" else "pingpong", "stops": stops}

	# A slab's shape: each side's ends and bow, with zeros and unknown keys dropped.
	func shape(v: Variant) -> Dictionary:
		var out := {}
		if not v is Dictionary:
			return out
		for side: String in ["n", "e", "s", "w"]:
			var raw: Variant = v.get(side)
			if not raw is Dictionary:
				continue
			var s := {}
			for k: String in (["w", "e", "bow"] if side == "n" or side == "s" else ["n", "s", "bow"]):
				if raw.get(k, 0.0) != 0.0:
					s[k] = num(raw[k], "shape")
			if not s.is_empty():
				out[side] = s
		return out

	# An older level's fence on one side: true, or its [from, to] spans.
	func fence(v: Variant) -> Variant:
		if not v is Array:
			return v == true
		var spans: Array[Vector2] = []
		for q: Variant in v:
			if q is Array and q.size() == 2:
				spans.append(Vector2(q[0], q[1]))
		return false if spans.is_empty() else spans


# A level from parsed JSON, with every piece's fields checked and filled in. What is wrong goes in `errors`,
# and then the result is empty.
static func validate(raw: Variant, errors: Array[String] = []) -> Dictionary:
	if not raw is Dictionary:
		errors.append("level must be an object")
		return {}
	if not raw.get("id") is String or not raw.get("name") is String:
		errors.append("level needs string id and name")
		return {}
	if not raw.get("pieces") is Array:
		errors.append("level needs a pieces array")
		return {}
	var r := Reader.new()
	var pieces: Array = []
	var fenced: Array[Dictionary] = []
	for i: int in raw.pieces.size():
		var p: Dictionary = raw.pieces[i] if raw.pieces[i] is Dictionary else {}
		var q := _read_piece(p, i, r)
		pieces.append(q)
		if p.get("fences") is Dictionary and not q.is_empty() and is_platform(q):
			var spec := {}
			for key: String in p.fences:
				spec[key] = r.fence(p.fences[key])
			fenced.append_array(legacy_fences(q, spec))
	pieces.append_array(fenced)
	var level := {"id": raw.id, "name": raw.name}
	if raw.get("hidden", false) == true:
		level.hidden = true
	if raw.has("world"):
		var known := false
		for w: Dictionary in WORLDS:
			known = known or w.id == raw.world
		if not known:
			r.errors.append("unknown world %s" % raw.world)
		elif raw.world != "classic":
			level.world = raw.world
	if raw.get("thumb") is Dictionary:
		level.thumb = r.point(raw.thumb, "thumb")
		level.thumb.r = r.num(raw.thumb.get("r"), "thumb.r")
		if raw.thumb.get("yaw", 0.0) != 0.0:
			level.thumb.yaw = r.num(raw.thumb.yaw, "thumb.yaw")
	level.pieces = pieces
	if r.errors.is_empty():
		r.errors.append_array(problems(level))
	for e in r.errors:
		errors.append("level %s: %s" % [raw.id, e])
	return level if r.errors.is_empty() else {}


static func _read_piece(p: Dictionary, i: int, r: Reader) -> Dictionary:
	var type: String = p.get("type", "")
	# Older levels have moving platforms as their own "mover" piece: a slab with its schedule inline.
	var mover := type == "mover"
	if mover:
		type = "slab"
	if not FIELDS.has(type):
		r.errors.append("piece %d: unknown type %s" % [i, type])
		return {}
	var out := {"type": type}
	out.merge(r.point(p, "piece %d" % i))
	# An older side kicker's "wall": "left" is a mirror.
	if p.get("mirror", false) == true or p.get("wall") == "left":
		out.mirror = true
	var spec: Array = FIELDS[type]
	for key: String in spec[0]:
		out[key] = r.num(p.get(key), "piece %d.%s" % [i, key])
	for key: String in spec[1]:
		# Older levels give a crate's side as `s`.
		var fallback: Variant = p.s if type == "crate" and p.has("s") and key != "rot" else spec[1][key]
		out[key] = r.num(p.get(key, fallback), "piece %d.%s" % [i, key])
	if type == "kicker" and p.get("flat", 0.0) > 0:
		out.flat = r.num(p.flat, "flat")
	for key: String in (["roll", "tilt"] if type == "kicker" else spec[2]):
		if p.get(key, 0.0) != 0.0:
			out[key] = r.num(p[key], "piece %d.%s" % [i, key])
	match type:
		"slab":
			if p.get("belt", false) == true:
				out.belt = true
			if p.get("glass", false) == true:
				out.glass = true
			var shape := r.shape(p.get("shape"))
			if not shape.is_empty():
				out.shape = shape
			if mover:
				out.move = r.move(p, i)
			elif p.get("move") is Dictionary:
				out.move = r.move(p.move, i)
		"curve":
			if p.get("sweep", 90.0) != 90.0:
				out.sweep = r.num(p.sweep, "sweep")
			if p.get("roll", 0.0) != 0.0:
				out.roll = r.num(p.roll, "roll")
			if p.get("rollAt") == "b":
				out.rollAt = "b"
		"ramp":
			out.rise = r.num(p.get("rise"), "rise")
		"fence", "tube":
			out.path = r.path(p.get("path"), i)
		"rails":
			out.path = r.path(p.get("path"), i)
			if p.get("smooth", false) == true:
				out.smooth = true
			out.lines = 1 if p.get("lines") == 1 else 2
			for end: String in ["a", "b"]:
				out[end] = p[end] if p.get(end) in ["side", "end"] else "top"
			for key: String in ["aYaw", "bYaw"]:
				if p.has(key):
					out[key] = r.num(p[key], key)
		"plank":
			for key: String in ["side", "freeze"]:
				if p.get(key, false) == true:
					out[key] = true
			if p.get("base", 0.0) != 0.0:
				out.base = r.num(p.base, "base")
		"board", "seesaw":
			if p.get("freeze", false) == true:
				out.freeze = true
			if type == "seesaw" and p.get("dips") in ["+z", "-z"]:
				out.dips = p.dips
		"kicker":
			if p.get("track", 0.0) != 0.0:
				out.track = r.num(p.track, "track")
				out.offset = r.num(p.get("offset", 0.0), "offset")
			if p.has("top"):
				out.top = r.num(p.top, "top")
		"support":
			if p.get("reach", SUPPORT_REACH) != SUPPORT_REACH:
				out.reach = r.num(p.reach, "reach")
		"stool":
			if p.get("slide") == "z":
				out.slide = "z"
		"bean":
			out.r = BEAN_R
			out.loop = "loop" if p.get("loop") == "loop" else "pingpong"
			if p.get("turn", 0.0) != 0.0:
				out.turn = r.num(p.turn, "turn")
			if p.get("face") == "follow":
				out.face = "follow"
			out.path = r.path(p.get("path", []), i)
		"goal":
			out.r = GOAL_R
	if type in ["fence", "tube", "bean"] and p.get("smooth", false) == true:
		out.smooth = true
	return out
