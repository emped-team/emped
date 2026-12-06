class_name VfxQualityFlags
extends RefCounted

## EMPED #6 VFX Anime Quality Gate & Feature-Flag Registry (2026-12-03 CEO Directive)
## Principle: "어색한 이펙트를 넣을 바엔 없는 게 낫다."
##   - A-grade (Anime Cel standard) & B->A polished effects: ENABLED (true)
##   - C-grade (blurry glow, generic particle cubes, primitive capsules/spheres/cones,
##     hula-hoop toruses, flat sprite clutter): DISABLED via feature flags (false).
##   - Underlying code & API signatures remain intact so all QA suites & callers stay safe.

# ==============================================================================
# C-GRADE VISUAL FLAGS (DEFAULT = false -> CODE PRESERVED, HIDDEN ON SCREEN)
# ==============================================================================
const ENABLE_GPU_CUBE_PARTICLES: bool = false        # spawn_gpu_particles (floating BoxMesh glow cubes)
const ENABLE_WEB_SPARK_STICKS: bool = false          # spawn_web_sparks (outline-free cylinder sticks)
const ENABLE_GENERIC_BURST_ORB: bool = false         # spawn_burst (translucent sphere + Saturn ring + blurry flare)
const ENABLE_SHOCKWAVE_WHEEL_RING: bool = false      # spawn_shockwave_ring / _exact / spawn_bounce_ring (bicycle-wheel + torus)
const ENABLE_CAPSULE_AFTERIMAGE: bool = false        # spawn_afterimage (translucent pill capsule)
const ENABLE_PRIMITIVE_DASH_GHOST: bool = false      # spawn_dash_ghost (noisy capsule + sphere + flat box fin)
const ENABLE_PUNCH_THRUST_CONE: bool = false         # spawn_punch_thrust / _exact (orange nested cones + vertical hoops)
const ENABLE_RISING_LAUNCH_BEAM: bool = false        # spawn_rising_launch_vortex (cyan UFO beam cone + 3 toruses)
const ENABLE_PRIMITIVE_RUBBER_ARM: bool = false      # spawn_rubber_arm (cylinder stick + red sphere ball)
const ENABLE_GATLING_BUBBLE_FISTS: bool = false      # spawn_gatling_fists (floating translucent bubble spheres)
const ENABLE_SNOWMAN_SHADOW_CLONE: bool = false      # spawn_shadow_clone_rush / _strike (glowing cyan capsule+sphere)
const ENABLE_BOX_CROW_SWARM: bool = false            # spawn_crow_swarm (flat red BoxMesh V-boomerangs)
const ENABLE_BLURRY_FLAME_PILLAR: bool = false       # spawn_flame_pillar (translucent peach cone + fuzzy flame cards)
const ENABLE_BLOCKY_MAGMA_FIST: bool = false         # spawn_magma_fist (boxy palm + stretched triangle cone)
const ENABLE_PRIMITIVE_MAGMA_METEOR: bool = false    # spawn_magma_meteor (red-tinted ice shard + blurry plume)
const ENABLE_NOISY_ENERGY_DOME: bool = false         # spawn_energy_dome (water-noise disco sphere + magic wheels)
const ENABLE_CYLINDER_BEAMS: bool = false            # spawn_energy_beam / spawn_light_beam / spawn_final_spark_beam (rigid glass tubes)
const ENABLE_BLURRY_ENERGY_ORBS: bool = false        # spawn_double_shell_orb / spawn_rasengan_vortex (giant blurry swirl quads)
const ENABLE_BOSS_ENRAGE_GLASS_CYLINDER: bool = false # spawn_boss_enrage_windup translucent cylinder & halo torus (floor ring kept!)
const ENABLE_CLUTTER_SUBLAYERS: bool = false         # C-grade sub-meshes inside A/B effects (hula-hoop rings, 2D sprite cards, BoxMesh rocks, glints)
const ENABLE_PROJECTILE_SPARKLE_TRAIL: bool = false  # CombatProjectile._emit_flight_trail 0.085s sparkle spam
const ENABLE_UNAUDITED_PROTOTYPE_BOSS_RIG: bool = false # Legacy prototype boss meshes permanently disabled
const ENABLE_RFC006_TRIAL_VFX: bool = false             # RFC-006 isolated pilot flag (Burnt Fish Lite + Obssidian Free opt-in trial; default OFF)

# ==============================================================================
# A / B->A POLISHED ANIME-GRADE FLAGS (DEFAULT = true)
# ==============================================================================
const ENABLE_IMPACT_FRAME_AND_SPEEDLINES: bool = true # 1-2 frame Wano/JJK monochrome impact frame + 24fps speedlines
const ENABLE_ANIME_SLASH_ARCS: bool = true            # BladeTrail3D, spawn_slash_arc*, elemental dual crescent arcs, melee_smear arcs
const ENABLE_ANIME_HIT_STARBURST: bool = true         # spawn_hit_sparks & spawn_elemental_hit_burst (ink-outlined hard cel starburst)
const ENABLE_ANIME_CEL_DUST: bool = true              # spawn_dust & spawn_foot_dust (2-tier cel cloud + crisp ink contour)
const ENABLE_ANIME_HAKI_AND_LIGHTNING: bool = false   # Disabled per Co-Founders P0 (1943_P0): bans neon magenta/purple haki lightning bolts!
const ENABLE_ANIME_BLACK_FLAMES: bool = true          # spawn_black_flames & spawn_amaterasu_flames (obsidian tongues + crimson rim)
const ENABLE_ANIME_ICE_CRYSTALS: bool = true          # spawn_ice_spikes, spawn_ice_prison, spawn_glacier_spikes (faceted cel prisms)
const ENABLE_ANIME_WIND_BLADES: bool = true           # spawn_tornado_vortex & spawn_dragon_twister (spiral crescent blades)
const ENABLE_ANIME_ROOM_DOME: bool = true             # spawn_room_dome (crisp cyan Fresnel rim + ROOM floor grid)
const ENABLE_ANIME_GROUND_DECALS: bool = true         # spawn_floor_decal & spawn_ground_slam_impact (cleave arc + crater decal)
const ENABLE_PVE_TELEGRAPHS: bool = true              # spawn_ground_telegraph, create_pve_telegraph_visual, boss enrage floor/ribbons
const ENABLE_TITAN_QUAKE_CRACK: bool = true           # Titan Colossus anime air-fracture crack web + safezone ring detonation
const ENABLE_ANIME_PROJECTILES: bool = true           # CombatProjectile 3D sculpted cel projectiles
const ENABLE_COMBAT_TEXT_POPUPS: bool = true          # spawn_damage_popup & spawn_floating_text
const ENABLE_AUTO_REACH_VFX: bool = true              # pixel-forged pressure rings / grit puffs limb -> hit point on long-reach martial hits (play_reach_vfx)

static var _runtime_overrides: Dictionary = {}

static func is_enabled(flag_name: String, default_value: bool = false) -> bool:
	if _runtime_overrides.has(flag_name):
		return bool(_runtime_overrides[flag_name])
	return default_value

static func set_override(flag_name: String, enabled: bool) -> void:
	_runtime_overrides[flag_name] = enabled

static func clear_overrides() -> void:
	_runtime_overrides.clear()

static func get_all_flags() -> Dictionary:
	return {
		# C-grade (OFF by default)
		"ENABLE_GPU_CUBE_PARTICLES": is_enabled("ENABLE_GPU_CUBE_PARTICLES", ENABLE_GPU_CUBE_PARTICLES),
		"ENABLE_WEB_SPARK_STICKS": is_enabled("ENABLE_WEB_SPARK_STICKS", ENABLE_WEB_SPARK_STICKS),
		"ENABLE_GENERIC_BURST_ORB": is_enabled("ENABLE_GENERIC_BURST_ORB", ENABLE_GENERIC_BURST_ORB),
		"ENABLE_SHOCKWAVE_WHEEL_RING": is_enabled("ENABLE_SHOCKWAVE_WHEEL_RING", ENABLE_SHOCKWAVE_WHEEL_RING),
		"ENABLE_CAPSULE_AFTERIMAGE": is_enabled("ENABLE_CAPSULE_AFTERIMAGE", ENABLE_CAPSULE_AFTERIMAGE),
		"ENABLE_PRIMITIVE_DASH_GHOST": is_enabled("ENABLE_PRIMITIVE_DASH_GHOST", ENABLE_PRIMITIVE_DASH_GHOST),
		"ENABLE_PUNCH_THRUST_CONE": is_enabled("ENABLE_PUNCH_THRUST_CONE", ENABLE_PUNCH_THRUST_CONE),
		"ENABLE_RISING_LAUNCH_BEAM": is_enabled("ENABLE_RISING_LAUNCH_BEAM", ENABLE_RISING_LAUNCH_BEAM),
		"ENABLE_PRIMITIVE_RUBBER_ARM": is_enabled("ENABLE_PRIMITIVE_RUBBER_ARM", ENABLE_PRIMITIVE_RUBBER_ARM),
		"ENABLE_GATLING_BUBBLE_FISTS": is_enabled("ENABLE_GATLING_BUBBLE_FISTS", ENABLE_GATLING_BUBBLE_FISTS),
		"ENABLE_SNOWMAN_SHADOW_CLONE": is_enabled("ENABLE_SNOWMAN_SHADOW_CLONE", ENABLE_SNOWMAN_SHADOW_CLONE),
		"ENABLE_BOX_CROW_SWARM": is_enabled("ENABLE_BOX_CROW_SWARM", ENABLE_BOX_CROW_SWARM),
		"ENABLE_BLURRY_FLAME_PILLAR": is_enabled("ENABLE_BLURRY_FLAME_PILLAR", ENABLE_BLURRY_FLAME_PILLAR),
		"ENABLE_BLOCKY_MAGMA_FIST": is_enabled("ENABLE_BLOCKY_MAGMA_FIST", ENABLE_BLOCKY_MAGMA_FIST),
		"ENABLE_PRIMITIVE_MAGMA_METEOR": is_enabled("ENABLE_PRIMITIVE_MAGMA_METEOR", ENABLE_PRIMITIVE_MAGMA_METEOR),
		"ENABLE_NOISY_ENERGY_DOME": is_enabled("ENABLE_NOISY_ENERGY_DOME", ENABLE_NOISY_ENERGY_DOME),
		"ENABLE_CYLINDER_BEAMS": is_enabled("ENABLE_CYLINDER_BEAMS", ENABLE_CYLINDER_BEAMS),
		"ENABLE_BLURRY_ENERGY_ORBS": is_enabled("ENABLE_BLURRY_ENERGY_ORBS", ENABLE_BLURRY_ENERGY_ORBS),
		"ENABLE_BOSS_ENRAGE_GLASS_CYLINDER": is_enabled("ENABLE_BOSS_ENRAGE_GLASS_CYLINDER", ENABLE_BOSS_ENRAGE_GLASS_CYLINDER),
		"ENABLE_CLUTTER_SUBLAYERS": is_enabled("ENABLE_CLUTTER_SUBLAYERS", ENABLE_CLUTTER_SUBLAYERS),
		"ENABLE_PROJECTILE_SPARKLE_TRAIL": is_enabled("ENABLE_PROJECTILE_SPARKLE_TRAIL", ENABLE_PROJECTILE_SPARKLE_TRAIL),
		"ENABLE_UNAUDITED_PROTOTYPE_BOSS_RIG": is_enabled("ENABLE_UNAUDITED_PROTOTYPE_BOSS_RIG", ENABLE_UNAUDITED_PROTOTYPE_BOSS_RIG),
		"ENABLE_RFC006_TRIAL_VFX": is_enabled("ENABLE_RFC006_TRIAL_VFX", ENABLE_RFC006_TRIAL_VFX),
		# A / B->A (ON by default)
		"ENABLE_IMPACT_FRAME_AND_SPEEDLINES": is_enabled("ENABLE_IMPACT_FRAME_AND_SPEEDLINES", ENABLE_IMPACT_FRAME_AND_SPEEDLINES),
		"ENABLE_ANIME_SLASH_ARCS": is_enabled("ENABLE_ANIME_SLASH_ARCS", ENABLE_ANIME_SLASH_ARCS),
		"ENABLE_ANIME_HIT_STARBURST": is_enabled("ENABLE_ANIME_HIT_STARBURST", ENABLE_ANIME_HIT_STARBURST),
		"ENABLE_ANIME_CEL_DUST": is_enabled("ENABLE_ANIME_CEL_DUST", ENABLE_ANIME_CEL_DUST),
		"ENABLE_ANIME_HAKI_AND_LIGHTNING": is_enabled("ENABLE_ANIME_HAKI_AND_LIGHTNING", ENABLE_ANIME_HAKI_AND_LIGHTNING),
		"ENABLE_ANIME_BLACK_FLAMES": is_enabled("ENABLE_ANIME_BLACK_FLAMES", ENABLE_ANIME_BLACK_FLAMES),
		"ENABLE_ANIME_ICE_CRYSTALS": is_enabled("ENABLE_ANIME_ICE_CRYSTALS", ENABLE_ANIME_ICE_CRYSTALS),
		"ENABLE_ANIME_WIND_BLADES": is_enabled("ENABLE_ANIME_WIND_BLADES", ENABLE_ANIME_WIND_BLADES),
		"ENABLE_ANIME_ROOM_DOME": is_enabled("ENABLE_ANIME_ROOM_DOME", ENABLE_ANIME_ROOM_DOME),
		"ENABLE_ANIME_GROUND_DECALS": is_enabled("ENABLE_ANIME_GROUND_DECALS", ENABLE_ANIME_GROUND_DECALS),
		"ENABLE_PVE_TELEGRAPHS": is_enabled("ENABLE_PVE_TELEGRAPHS", ENABLE_PVE_TELEGRAPHS),
		"ENABLE_TITAN_QUAKE_CRACK": is_enabled("ENABLE_TITAN_QUAKE_CRACK", ENABLE_TITAN_QUAKE_CRACK),
		"ENABLE_ANIME_PROJECTILES": is_enabled("ENABLE_ANIME_PROJECTILES", ENABLE_ANIME_PROJECTILES),
		"ENABLE_COMBAT_TEXT_POPUPS": is_enabled("ENABLE_COMBAT_TEXT_POPUPS", ENABLE_COMBAT_TEXT_POPUPS),
		"ENABLE_AUTO_REACH_VFX": is_enabled("ENABLE_AUTO_REACH_VFX", ENABLE_AUTO_REACH_VFX),
	}
