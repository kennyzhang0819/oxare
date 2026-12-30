class_name Mats
# Every material a level wears, made from the palette the first time it is asked for.

# These throw no shadow: lit strips painted on a prop, see-through panes and unlit effects. A tube wears "shade" as
# well, which is nothing but its shadow.
const SHADOWLESS: Array[StringName] = [&"glow", &"plank_glow", &"magnet_glow", &"orange", &"stripe", &"glass", &"tube", &"aura", &"holo", &"holo_fill", &"beam", &"start_wire", &"hole", &"hole_line", &"route"]

static var _made := {}


static func of(key: StringName) -> Material:
	if not _made.has(key):
		_made[key] = _make(key)
	return _made[key]


static func bean(r: float, length: float) -> Material:
	var key := StringName("bean %s %s" % [r, length])
	if not _made.has(key):
		_made[key] = _solid(Color.WHITE, 0.5, 0.08, Textures.bean(r, length))
	return _made[key]


static func _make(key: StringName) -> Material:
	var c := Palette.PROPS
	match key:
		&"platform": return _solid(Color.WHITE, 0.85, 0, Textures.of(&"tiles"))
		&"block": return _solid(Palette.PLATFORM.block, 0.8, 0, Textures.of(&"tiles"))
		&"plank": return _solid(Palette.PLATFORM.plank, 0.85, 0, Textures.of(&"tiles"))
		&"edge":
			# Softer than the rest: sharpened along the wall, its thin lines break up where they are seen edge on.
			var edge := _lit(_solid(Color.WHITE, 0.6, 0, Textures.of(&"edge")), 0.9, Textures.of(&"edge_glow"))
			edge.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			return edge
		&"rim": return _solid(Palette.PLATFORM.rim, 0.35, 0.05)
		&"border": return _solid(Palette.PLATFORM.border, 0.7)
		&"body": return _solid(c.white, 0.45, 0.05)
		&"top": return _solid(c.grey, 0.7)
		&"hinge": return _solid(c.hinge, 0.5, 0.3)
		# A shade lighter and less metallic than hinge.
		&"tread": return _solid(c.tread, 0.6, 0.15)
		&"slide_tread": return _solid(Palette.KICKER.slide_tread, 0.6, 0.15)
		&"slate": return _solid(Palette.PILLAR.slate, 0.5, 0.05)
		&"pale": return _solid(Palette.PILLAR.pale, 0.5, 0.05)
		&"screen": return _solid(Palette.STOOL.screen, 0.35, 0.2)
		&"rubber": return _solid(Palette.BUMPER.rubber, 0.45)
		&"magnet_lower": return _solid(Palette.MAGNET.lower, 0.35, 0.4)
		&"magnet_groove": return _solid(Palette.MAGNET.groove, 0.6)
		&"magnet_upper": return _solid(Palette.MAGNET.upper, 0.35, 0.4)
		&"spinner": return _solid(Palette.SPINNER, 0.6)
		&"panel": return _lit(_solid(Color.WHITE, 0.5, 0, Textures.of(&"panel")), 0.9, Textures.of(&"panel_glow"))
		&"pillar": return _solid(Color.WHITE, 0.5, 0.05, Textures.of(&"pillar"))
		&"crate": return _lit(_solid(Color.WHITE, 0.6, 0, Textures.of(&"crate")), 0.8, Textures.of(&"crate_glow"))
		&"disc": return _solid(Color.WHITE, 0.7, 0, Textures.of(&"goal_disc"))
		&"pad_top": return _lit(_solid(Color.WHITE, 0.5, 0, Textures.of(&"pad_top")), 0.9, Textures.of(&"pad_glow"))
		&"pad_centre": return _solid(Color.WHITE, 0.6, 0, Textures.of(&"pad_centre"))
		&"pad_side": return _solid(Palette.START_PAD.side, 0.7)
		&"barrier_panel", &"stool_top", &"barrel_panel", &"bumper_top": return _solid(Color.WHITE, 0.55, 0, Textures.of(key))
		&"grille": return _solid(Color.WHITE, 0.7, 0, Textures.of(&"grille"))
		&"cube_face": return _lit(_solid(Color.WHITE, 0.55, 0, Textures.of(&"cube_face")), 0.8, Textures.of(&"cube_face_glow"))
		&"cube_top": return _lit(_solid(Color.WHITE, 0.55, 0, Textures.of(&"cube_top")), 0.8, Textures.of(&"cube_top_glow"))
		&"glow": return _lit(_solid(c.cyan, 0.4), 0.9)
		&"plank_glow": return _lit(_solid(c.green, 0.4), 0.8)
		&"magnet_glow": return _lit(_solid(Palette.MAGNET.glow, 0.4), 0.9)
		&"orange": return _lit(_solid(Palette.KICKER.light, 0.45), 0.6)
		&"rail": return _solid(Palette.RAILS.rail, 0.45, 0.05)
		&"stripe": return _lit(_solid(Palette.RAILS.stripe, 0.4), 0.8)
		&"rod": return _lit(_solid(Color.WHITE, 0.5, 0.05, Textures.of(&"belt")), 0.6, Textures.of(&"belt_glow"))
		&"bed":
			# A box seen from inside.
			var bed := _solid(Palette.TREADMILL.bed, 0.8)
			bed.cull_mode = BaseMaterial3D.CULL_FRONT
			return bed
		&"glass": return _glass(Palette.PLATFORM.glass, 0.28, 0.1, 0.08)
		&"tube":
			# Its far wall first, then its near one over it.
			var near := _glass(Palette.TUBE.glass, 0.38, 0.12, 0.1)
			var far: StandardMaterial3D = near.duplicate()
			far.cull_mode = BaseMaterial3D.CULL_FRONT
			near.render_priority = 1
			far.next_pass = near
			return far
		&"shade":
			var shade := _flat(Color.BLACK)
			shade.cull_mode = BaseMaterial3D.CULL_DISABLED
			return shade
		&"aura":
			var aura := _flat(Color.WHITE)
			aura.albedo_texture = Textures.of(&"aura")
			aura.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			return aura
		&"holo": return _shader("holo", {"tint": Color(Palette.JUMP_HOLO, over_pale(0.45))})
		&"holo_fill": return _shader("holo", {"tint": Color(Palette.JUMP_HOLO, over_pale(0.05))})
		&"beam": return _shader("beam", {"height": Level.GOAL_BEAM_H})
		&"start_wire": return _flat(Color("ffd23f"))
		&"hole":
			var hole := _flat(Color(Palette.CYAN, 0.18))
			hole.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hole.cull_mode = BaseMaterial3D.CULL_DISABLED
			return hole
		&"hole_line": return _flat(Palette.CYAN)
		&"route":
			var route := _flat(Color(Color("5dffa8"), 0.9))
			route.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			route.no_depth_test = true
			route.render_priority = 9
			return route
		&"overlap":
			var bad := _solid(Color("e0392b"), 0.85, 0, Textures.of(&"tiles"))
			bad.emission_enabled = true
			bad.emission = Color("5a0a05")
			return bad
		&"ball": return _shader("ball", {"paint": Textures.of(&"ball"), "glow": Textures.of(&"ball_glow"), "rough": Textures.of(&"ball_rough")})
	push_error("no material called %s" % key)
	return null


# The web version mixes see-through colours as the screen shows them, Godot as light adds up. Over the pale floor and
# sky this share of a darker colour looks like that share did there.
static func over_pale(alpha: float) -> float:
	return 1 - pow(1 - alpha, 1.72)


static func _solid(col: Color, rough: float, metal := 0.0, map: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = map
	m.roughness = rough
	m.metallic = metal
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


# Adds its own light: `glow`'s picture, or its own colour all over.
static func _lit(m: StandardMaterial3D, energy: float, glow: Texture2D = null) -> StandardMaterial3D:
	m.emission_enabled = true
	m.emission = Color.WHITE if glow else m.albedo_color
	m.emission_texture = glow
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY if glow else BaseMaterial3D.EMISSION_OP_ADD
	m.emission_energy_multiplier = energy
	return m


static func _flat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m


static func _glass(col: Color, alpha: float, rough: float, coat_rough: float) -> StandardMaterial3D:
	var m := _solid(Color(col, over_pale(alpha)), rough)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.clearcoat_enabled = true
	m.clearcoat = 1
	m.clearcoat_roughness = coat_rough
	return m


static func _shader(file: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % file)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m
