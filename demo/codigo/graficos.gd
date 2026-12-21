extends RefCounted
class_name Graficos
## Dos perfiles de imagen en un solo lugar. En el navegador el motor usa el renderizador de
## compatibilidad (WebGL 2) y aqui no se agrega nada. En PC usa Forward+ y aqui se prenden
## los efectos que solo existen ahi: luz global, oclusion, niebla con volumen y mejor borde.
## El juego no cambia: solo cuanto se ve.

## true cuando el motor corre con Forward+ (PC con Vulkan o DirectX)
static func es_pc() -> bool:
	return RenderingServer.get_rendering_device() != null

static func perfil() -> String:
	return "pc" if es_pc() else "web"

## tipo: "exterior" (campus), "interior" (cuartos) o "cine" (vientre y sala, ya iluminados)
static func ajustar_entorno(e: Environment, tipo := "exterior") -> void:
	if not es_pc():
		return
	e.ssao_enabled = true
	e.ssao_radius = 1.2 if tipo != "cine" else 0.4
	e.ssao_intensity = 1.6
	e.ssil_enabled = tipo != "cine"
	if tipo == "exterior":
		e.sdfgi_enabled = true
		e.sdfgi_use_occlusion = true
		e.sdfgi_cascades = 4
		e.volumetric_fog_enabled = true
		e.volumetric_fog_density = 0.006
		e.volumetric_fog_anisotropy = 0.6
		e.volumetric_fog_length = 90.0
	if tipo == "cine":
		e.volumetric_fog_enabled = e.fog_enabled
		e.volumetric_fog_density = e.fog_density * 0.5
		e.volumetric_fog_albedo = e.fog_light_color
	e.glow_enabled = true

static func ajustar_sol(l: DirectionalLight3D) -> void:
	if not es_pc():
		return
	l.light_angular_distance = 0.6
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	l.light_volumetric_fog_energy = 1.0

static func ajustar_vista(v: Viewport) -> void:
	if not es_pc():
		return
	v.msaa_3d = Viewport.MSAA_4X
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	v.use_taa = false
	v.mesh_lod_threshold = 0.5
