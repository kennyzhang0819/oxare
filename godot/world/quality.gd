class_name Quality
# How much the graphics card is asked to do. Surroundings applies it to what it holds, and to the view it is seen in.

enum { LOW, MEDIUM, HIGH, ULTRA }

const NAMES: Array[String] = ["Low", "Medium", "High", "Ultra"]


# What to start with on this machine.
static func guess() -> int:
	if OS.has_feature("mobile"):
		return LOW
	return HIGH if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU else MEDIUM


static func apply(level: int, view: Viewport, environment: Environment, sun: DirectionalLight3D, sky: ShaderMaterial, mist: ShaderMaterial) -> void:
	# Drawn smaller and scaled up by FSR below High.
	view.scaling_3d_scale = [0.67, 0.85, 1.0, 1.0][level]
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if level < HIGH else Viewport.SCALING_3D_MODE_BILINEAR
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][level]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == LOW else Viewport.SCREEN_SPACE_AA_DISABLED

	environment.ssao_enabled = level > LOW
	environment.ssil_enabled = level == ULTRA
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][level], level < ULTRA, 0.5, 2, 50, 300)

	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level == LOW else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][level], level < HIGH)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][level])

	sky.set_shader_parameter(&"steps", [14, 24, 32, 48][level])
	mist.set_shader_parameter(&"steps", [9, 14, 20, 28][level])


# Share of a weather's particles that are drawn.
static func particles(level: int) -> float:
	return [0.35, 0.7, 1.0, 1.0][level]
