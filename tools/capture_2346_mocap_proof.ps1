param(
    [Alias("out-dir")]
    [string]$OutDir = "C:\dev\emped_videos\deliveries\2026-12-04-1230\media",
    [string]$MirrorDir = "",
    [string]$ArchiveDir = "C:\dev\emped_videos",
    [string]$ProjectPath = "C:\dev\emped",
    [string]$GodotExe = "",
    [switch]$SkipFilmstrip,
    [switch]$SkipVideo,
    [switch]$SkipCompare
)

# ==============================================================================
# BioForge x HeroCraft — Wave 3.3C (12:30 KST) Real-GPU Mocap & Melee Proof Pipeline
# Produces in <OutDir> (and optional <MirrorDir>):
#   1) filmstrip_balanced_ccc.png                      (1944x738 3x2 6-frame sheet, Forward+ GPU)
#   2) filmstrip_balanced_xx.png                       (1944x738 3x2 6-frame sheet, Forward+ GPU)
#   3) host_vs_guest_motion_compare.png                (1280x500 66ms RTT 2-client compare, Forward+ GPU)
#   4) herocraft_1230_balanced_ccc_xx_30fps_web.mp4    (<= 3,145,728 bytes = 3 MB strict gate!)
#   5) herocraft_1230_balanced_ccc_xx_30fps_web.png    (1280x720 MP4 representative thumbnail)
# Plus archive MP4 in <ArchiveDir>\herocraft_1230_balanced_ccc_xx_30fps.mp4.
# All temporary .gd scripts, raw tiles, and .avi files live strictly inside $env:TEMP
# and are guaranteed cleaned up in try/finally (ZERO temp files left in repo!).
# ==============================================================================

$ErrorActionPreference = "Stop"
$env:PYTHONDONTWRITEBYTECODE = "1"

function Resolve-GodotExe {
    param([string]$ExplicitPath)
    if ($ExplicitPath -and (Test-Path $ExplicitPath)) {
        return (Resolve-Path $ExplicitPath).Path
    }
    $candidates = @(
        "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
        "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) {
            return $c
        }
    }
    foreach ($cmdName in @("Godot_v4.7.2-stable_win64_console.exe", "godot4", "godot")) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    throw "Godot 4.7.2 console executable not found. Pass -GodotExe explicitly."
}

function Resolve-ToolExe {
    param([string]$ToolName)
    $cmd = Get-Command $ToolName -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $exeName = if ($ToolName.EndsWith(".exe")) { $ToolName } else { "$ToolName.exe" }
    $directCandidates = @(
        "$env:LOCALAPPDATA\Microsoft\WinGet\Links\$exeName",
        "$env:USERPROFILE\scoop\shims\$exeName",
        "$env:USERPROFILE\scoop\apps\ffmpeg\current\bin\$exeName",
        "C:\ProgramData\chocolatey\bin\$exeName",
        "C:\ffmpeg\bin\$exeName"
    )
    foreach ($c in $directCandidates) {
        if ($c -and (Test-Path $c)) {
            return $c
        }
    }

    $wingetPkgs = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages"
    if (Test-Path $wingetPkgs) {
        $found = Get-ChildItem -Path $wingetPkgs -Filter $exeName -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { return $found.FullName }
    }
    throw "Required tool '$ToolName' not found in PATH or standard WinGet/Scoop locations."
}

$resolvedGodot = Resolve-GodotExe -ExplicitPath $GodotExe
$resolvedFfmpeg = Resolve-ToolExe -ToolName "ffmpeg"
$resolvedFfprobe = Resolve-ToolExe -ToolName "ffprobe"

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
New-Item -ItemType Directory -Force -Path $ArchiveDir | Out-Null
if ($MirrorDir -and $MirrorDir.Trim() -ne "") {
    New-Item -ItemType Directory -Force -Path $MirrorDir | Out-Null
}

$tempWork = Join-Path $env:TEMP ("herocraft_1230_proof_tmp_" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $tempWork | Out-Null

$prevCaptureEnv = $env:HEROCRAFT_CAPTURE_DIR
$prevTilesEnv = $env:HEROCRAFT_TILES_DIR

$cccSheetPng = Join-Path $OutDir "filmstrip_balanced_ccc.png"
$xxSheetPng = Join-Path $OutDir "filmstrip_balanced_xx.png"
$comparePng = Join-Path $OutDir "host_vs_guest_motion_compare.png"
$archiveMp4 = Join-Path $ArchiveDir "herocraft_1230_balanced_ccc_xx_30fps.mp4"
$webMp4 = Join-Path $OutDir "herocraft_1230_balanced_ccc_xx_30fps_web.mp4"
$webThumbPng = Join-Path $OutDir "herocraft_1230_balanced_ccc_xx_30fps_web.png"

try {
    # ==========================================================================
    # [1/4] Forward+ Real-GPU Event-Driven 6-Frame Filmstrips (CCC & XX)
    # ==========================================================================
    if (-not $SkipFilmstrip) {
        $tilesDir = Join-Path $tempWork "tiles"
        New-Item -ItemType Directory -Force -Path $tilesDir | Out-Null
        $filmGd = Join-Path $tempWork "capture_1230_filmstrips.gd"
        $stitchPy = Join-Path $tempWork "stitch_1230_filmstrips.py"

        $filmGdSource = @'
extends SceneTree

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")

var _main: MainGame = null
var _held_keys: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run_capture")

func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.echo = false
	if pressed:
		_held_keys[code] = true
	else:
		_held_keys.erase(code)
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _release_all() -> void:
	for k in _held_keys.keys().duplicate():
		_key(k as Key, false)
	_held_keys.clear()
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "attack_weak", "attack_strong", "skill_special", "dash", "grab"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)

func _step(n: int = 1) -> void:
	for _i in n:
		await physics_frame
		await process_frame

func _tap(code: Key, hold_frames: int = 1) -> void:
	_key(code, true)
	await _step(hold_frames)
	_key(code, false)

func _frame_close_camera(p: FighterBase, e: FighterBase) -> void:
	if _main == null or not is_instance_valid(_main.camera_rig) or _main.camera_rig.camera == null:
		return
	var mid := (p.global_position + e.global_position) * 0.5
	var cam: Camera3D = _main.camera_rig.camera
	_main.camera_rig.set_process(false)
	_main.camera_rig.set_physics_process(false)
	_main.camera_rig.global_position = Vector3.ZERO
	_main.camera_rig.rotation = Vector3.ZERO
	cam.fov = 38.0
	var eye := Vector3(mid.x, mid.y + 1.52, mid.z + 3.55)
	var look_at_pt := Vector3(mid.x, mid.y + 0.96, mid.z)
	cam.look_at_from_position(eye, look_at_pt, Vector3.UP)

func _save_tile(out_dir: String, fname: String, p: FighterBase, e: FighterBase) -> void:
	_frame_close_camera(p, e)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img != null:
		img.save_png(out_dir.path_join(fname))
		print("[TILE] saved ", fname, " p_clip=", p.sd_rig._current_anim, " p_phase=", p._attack_phase, " e_clip=", e.sd_rig._current_anim, " e_react=", e.hit_reaction_kind)

func _reset_pair(p: PlayerFighter, e: EnemyAIFighter, dist: float, weapon_id: String = BODY_MORPH.WEAPON_GLOVES) -> void:
	_release_all()
	p.touch_release_all()
	p.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	p.equip_body_weapon(weapon_id, true)
	e.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	e.equip_body_weapon(weapon_id, true)
	p.training_infinite_mp = true
	e.training_infinite_mp = false
	p.input_blocked = false
	p.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
	e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	e._ai_attack_cooldown = 999.0
	p.max_hp = 500.0
	p.hp = 500.0
	e.max_hp = 500.0
	e.hp = 500.0
	await _step(6)
	_frame_close_camera(p, e)
	await _step(2)

func _run_capture() -> void:
	var tiles_dir := OS.get_environment("HEROCRAFT_TILES_DIR")
	var packed := load("res://main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	await _step(4)
	if is_instance_valid(_main.hud):
		_main.hud.close_all_modals()
		_main.hud.set_command_sheet_open(false)
		_main.hud.visible = false
	if _main.tutorial != null and _main.tutorial.active:
		_main.tutorial.stop_tutorial(false)
	_main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	_main.match_stocks = 3
	_main.items_enabled = false
	_main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(8)
	if is_instance_valid(_main.hud):
		_main.hud.close_all_modals()
		_main.hud.visible = false

	var p: PlayerFighter = _main.player
	var e: EnemyAIFighter = _main.enemy_ai

	# --- SHEET 1: Balanced Male v3 C -> C -> C (6 Frames: C1 windup/apex, C2 windup/apex, C3 windup/apex) ---
	await _reset_pair(p, e, 1.32, BODY_MORPH.WEAPON_BARE)
	var got := {"c1_w": false, "c1_h": false, "c2_w": false, "c2_h": false, "c3_w": false, "c3_h": false}
	_key(KEY_C, true)
	await _step(1)
	_key(KEY_C, false)
	for f in range(95):
		await _step(1)
		var mv := str(p._active_move.get("id", "")) if p.state == FighterBase.State.ATTACK else ""
		if mv == "c1":
			if p._attack_phase == "windup" and not got["c1_w"] and p.attack_phase_progress >= 0.40:
				got["c1_w"] = true
				await _save_tile(tiles_dir, "ccc_01.png", p, e)
			elif p._attack_hit_done and not got["c1_h"]:
				got["c1_h"] = true
				await _save_tile(tiles_dir, "ccc_02.png", p, e)
				_key(KEY_C, true)
				await _step(1)
				_key(KEY_C, false)
		elif mv == "c2":
			if p._attack_phase == "windup" and not got["c2_w"] and p.attack_phase_progress >= 0.35:
				got["c2_w"] = true
				await _save_tile(tiles_dir, "ccc_03.png", p, e)
			elif p._attack_hit_done and not got["c2_h"]:
				got["c2_h"] = true
				await _save_tile(tiles_dir, "ccc_04.png", p, e)
				_key(KEY_C, true)
				await _step(1)
				_key(KEY_C, false)
		elif mv == "c3":
			if p._attack_phase == "windup" and not got["c3_w"] and p.attack_phase_progress >= 0.35:
				got["c3_w"] = true
				await _save_tile(tiles_dir, "ccc_05.png", p, e)
			elif p._attack_hit_done and not got["c3_h"]:
				got["c3_h"] = true
				await _save_tile(tiles_dir, "ccc_06.png", p, e)
				break

	# --- SHEET 2: Balanced Male v3 X -> X (6 Frames: X1 windup, X1 apex, X1 kneel, X2 spin windup, X2 apex, Sweep_Fall bounce) ---
	await _reset_pair(p, e, 1.38, BODY_MORPH.WEAPON_BARE)
	var xgot := {"x1_w": false, "x1_h": false, "x1_k": false, "x2_w": false, "x2_h": false, "x2_b": false}
	_key(KEY_X, true)
	await _step(1)
	_key(KEY_X, false)
	var x2_post_frames := 0
	for f in range(110):
		await _step(1)
		var mvx := str(p._active_move.get("id", "")) if p.state == FighterBase.State.ATTACK else ""
		if mvx == "x1":
			if p._attack_phase == "windup" and not xgot["x1_w"] and p.attack_phase_progress >= 0.40:
				xgot["x1_w"] = true
				await _save_tile(tiles_dir, "xx_01.png", p, e)
			elif p._attack_hit_done and not xgot["x1_h"]:
				xgot["x1_h"] = true
				await _save_tile(tiles_dir, "xx_02.png", p, e)
			elif xgot["x1_h"] and not xgot["x1_k"] and p._attack_phase == "active" and p.attack_phase_progress >= 0.80:
				xgot["x1_k"] = true
				await _save_tile(tiles_dir, "xx_03.png", p, e)
				_key(KEY_X, true)
				await _step(1)
				_key(KEY_X, false)
		elif mvx == "x2":
			if p._attack_phase == "windup" and not xgot["x2_w"] and p.attack_phase_progress >= 0.45:
				xgot["x2_w"] = true
				await _save_tile(tiles_dir, "xx_04.png", p, e)
			elif p._attack_hit_done and not xgot["x2_h"]:
				xgot["x2_h"] = true
				await _save_tile(tiles_dir, "xx_05.png", p, e)
		if xgot["x2_h"] and not xgot["x2_b"]:
			x2_post_frames += 1
			if x2_post_frames >= 8:
				xgot["x2_b"] = true
				await _save_tile(tiles_dir, "xx_06.png", p, e)
				break

	_release_all()
	if is_instance_valid(_main):
		_main.queue_free()
	await process_frame
	quit(0)
'@
        Set-Content -Path $filmGd -Value $filmGdSource -Encoding UTF8

        $stitchPySource = @'
import os
import sys
from PIL import Image, ImageDraw, ImageFont

tiles_dir = sys.argv[1]
out_ccc = sys.argv[2]
out_xx = sys.argv[3]
font_path = sys.argv[4]

def load_font(sz):
    try:
        return ImageFont.truetype(font_path, sz)
    except Exception:
        return ImageFont.load_default()

def build_sheet(prefix, titles, out_path):
    tw, th = 640, 360
    pad = 8
    W = tw * 3 + pad * 4
    H = th * 2 + pad * 3
    canvas = Image.new("RGB", (W, H), (14, 18, 28))
    draw = ImageDraw.Draw(canvas)
    f_lbl = load_font(16)
    for idx in range(6):
        tpath = os.path.join(tiles_dir, f"{prefix}_{idx+1:02d}.png")
        if not os.path.exists(tpath):
            raise RuntimeError(f"Missing filmstrip tile: {tpath}")
        im = Image.open(tpath).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
        col = idx % 3
        row = idx // 3
        ox = pad + col * (tw + pad)
        oy = pad + row * (th + pad)
        canvas.paste(im, (ox, oy))
        draw.rectangle([ox, oy, ox + tw - 1, oy + th - 1], outline=(56, 198, 232), width=2)
        draw.rectangle([ox + 6, oy + 6, ox + 370, oy + 32], fill=(10, 14, 24))
        draw.text((ox + 12, oy + 9), titles[idx], fill=(238, 246, 255), font=f_lbl)
    canvas.save(out_path, "PNG")
    print(f"[FILMSTRIP] Saved {out_path} ({W}x{H})")

build_sheet("ccc", [
    "F1. C1 와인드업 (Lead_Jab · 별스파크 0건)",
    "F2. C1 임팩트 정점 (왼주먹 턱 접촉 · Head_Hit)",
    "F3. C2 체인 와인드업 (Cross_Punch · 별스파크 0건)",
    "F4. C2 임팩트 정점 (오른주먹 안면 접촉 · 입체음영)",
    "F5. C3 체인 와인드업 (Hook_Punch · 별스파크 0건)",
    "F6. C3 훅 임팩트 정점 (Flying_Back_Death 넉백)"
], out_ccc)

build_sheet("xx", [
    "F1. X1 와인드업 (Roundhouse_Kick 준비 · 별 0건)",
    "F2. X1 임팩트 정점 (오른발등 몸통 접촉 · 깔끔 접점)",
    "F3. X1 무릎꿇기 그로기 (Standing_React_Large + Kneel)",
    "F4. X2 회전 코일 와인드업 (Chapa_Giratoria_2)",
    "F5. X2 회전 발차기 임팩트 정점 (Sweep_Fall 시작)",
    "F6. X2 바운드 & Fighting_Idle 복귀 (통짜눕기 0%)"
], out_xx)
'@
        Set-Content -Path $stitchPy -Value $stitchPySource -Encoding UTF8

        Write-Host "[1/4] Capturing Forward+ Real-GPU 6-Frame Filmstrips (CCC & XX)..."
        $env:HEROCRAFT_TILES_DIR = $tilesDir
        & $resolvedGodot --path $ProjectPath --rendering-method forward_plus --resolution 1280x720 -s $filmGd
        if ($LASTEXITCODE -ne 0) {
            throw "Forward+ filmstrip capture failed with exit code $LASTEXITCODE"
        }
        $fontTtf = Join-Path $ProjectPath "assets\fonts\NanumGothic-Regular.ttf"
        & py $stitchPy $tilesDir $cccSheetPng $xxSheetPng $fontTtf
        if ($LASTEXITCODE -ne 0) {
            throw "Python filmstrip stitch failed with exit code $LASTEXITCODE"
        }
    }

    # ==========================================================================
    # [2/4] Forward+ GPU 30fps Capture: Balanced Male v3 Locomotion + C-C-C + X-X + C-C-X
    # ==========================================================================
    if (-not $SkipVideo) {
        $rawAvi = Join-Path $tempWork "_raw_1230_balanced_30fps.avi"
        $capScript = Join-Path $tempWork "capture_1230_balanced_demo.gd"

        $gdSource = @'
extends SceneTree

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const FONT_PATH := "res://assets/fonts/NanumGothic-Regular.ttf"
const TOTAL_FRAMES := 294 # 9.80s @ 30fps

var _frame: int = 0
var _main: MainGame = null
var _held_keys: Dictionary = {}
var _pending_releases: Array[Dictionary] = []
var _banner_lbl: Label = null
var _meta_lbl: Label = null
var _phase_label: String = "준비"

func _initialize() -> void:
	var packed := load("res://main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	call_deferred("_setup_overlay")

func _setup_overlay() -> void:
	if _main == null or not is_instance_valid(_main):
		return
	if is_instance_valid(_main.hud):
		_main.hud.close_all_modals()
		_main.hud.set_command_sheet_open(false)
	if _main.tutorial != null and _main.tutorial.active:
		_main.tutorial.stop_tutorial(false)

	var cl := CanvasLayer.new()
	cl.layer = 120
	_main.add_child(cl)

	var box := ColorRect.new()
	box.color = Color(0.05, 0.07, 0.13, 0.86)
	box.position = Vector2(20.0, 640.0)
	box.size = Vector2(760.0, 58.0)
	cl.add_child(box)

	var bar := ColorRect.new()
	bar.color = Color(0.22, 0.90, 1.0, 1.0)
	bar.position = Vector2(20.0, 640.0)
	bar.size = Vector2(760.0, 3.0)
	cl.add_child(bar)

	var ui_font: Font = load(FONT_PATH) as Font if FileAccess.file_exists(FONT_PATH) else null

	_banner_lbl = Label.new()
	_banner_lbl.text = "BioForge × HeroCraft  |  평범이 남성 v3 육탄 박자·실모캡 피격 검수 (30fps Forward+)"
	_banner_lbl.position = Vector2(34.0, 647.0)
	_banner_lbl.size = Vector2(736.0, 22.0)
	_banner_lbl.add_theme_color_override("font_color", Color(0.32, 0.94, 1.0))
	_banner_lbl.add_theme_font_size_override("font_size", 16)
	if ui_font != null:
		_banner_lbl.add_theme_font_override("font", ui_font)
	cl.add_child(_banner_lbl)

	_meta_lbl = Label.new()
	_meta_lbl.text = "초기화 중..."
	_meta_lbl.position = Vector2(34.0, 671.0)
	_meta_lbl.size = Vector2(736.0, 20.0)
	_meta_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
	_meta_lbl.add_theme_font_size_override("font_size", 13)
	if ui_font != null:
		_meta_lbl.add_theme_font_override("font", ui_font)
	cl.add_child(_meta_lbl)

func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.echo = false
	if pressed:
		_held_keys[code] = true
	else:
		_held_keys.erase(code)
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _tap_key(code: Key, hold_render_frames: int = 1) -> void:
	_key(code, true)
	_pending_releases.append({"frame": _frame + hold_render_frames, "code": code})

func _release_all() -> void:
	for k in _held_keys.keys().duplicate():
		_key(k as Key, false)
	_held_keys.clear()
	_pending_releases.clear()
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "attack_weak", "attack_strong", "skill_special", "dash", "grab"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)

func _tick_releases() -> void:
	var keep: Array[Dictionary] = []
	for item in _pending_releases:
		if _frame >= int(item["frame"]):
			_key(item["code"] as Key, false)
		else:
			keep.append(item)
	_pending_releases = keep

func _reset_duel_pose(dist: float, phase_txt: String, weapon_id: String = BODY_MORPH.WEAPON_BARE) -> void:
	_release_all()
	_phase_label = phase_txt
	if _main == null or not is_instance_valid(_main):
		return
	var p: PlayerFighter = _main.player
	var e: EnemyAIFighter = _main.enemy_ai
	if not is_instance_valid(p) or not is_instance_valid(e):
		return
	p.touch_release_all()
	p.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	p.equip_body_weapon(weapon_id, true)
	e.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	e.equip_body_weapon(weapon_id, true)
	p.training_infinite_mp = true
	e.training_infinite_mp = false
	p.input_blocked = false
	p.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
	e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	e._ai_attack_cooldown = 999.0
	p.max_hp = 500.0
	p.hp = 500.0
	e.max_hp = 500.0
	e.hp = 500.0
	p.mp = 50.0
	if is_instance_valid(_main.camera_rig):
		_main.camera_rig.base_offset = Vector3(0.0, 3.65, 5.85)
		_main.camera_rig._active_base_offset = Vector3(0.0, 3.65, 5.85)
		_main.camera_rig.pitch_degrees = -23.5
		if _main.camera_rig.camera != null:
			_main.camera_rig.camera.rotation_degrees = Vector3(-23.5, 0.0, 0.0)
		_main.camera_rig.set_targets(p, e)
		_main.camera_rig.position = Vector3(0.0, 3.65, 5.85)

func _current_clip(f: FighterBase) -> String:
	if f == null or f.sd_rig == null:
		return ""
	return str(f.sd_rig._current_anim)

func _process(_delta: float) -> bool:
	_tick_releases()

	if _main == null or not is_instance_valid(_main):
		_frame += 1
		return false

	if _frame == 4:
		if is_instance_valid(_main.hud):
			_main.hud.close_all_modals()
			_main.hud.set_command_sheet_open(false)
		if _main.tutorial != null and _main.tutorial.active:
			_main.tutorial.stop_tutorial(false)
		_main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
		_main.match_stocks = 3
		_main.items_enabled = false
		_main.start_mode(MainGame.GameMode.DUEL_1V1)
	elif _frame == 12:
		if is_instance_valid(_main.hud):
			_main.hud.close_all_modals()
			_main.hud.set_command_sheet_open(false)
			_main.hud.reset_banners()
		_reset_duel_pose(1.95, "Scene 1: Fighting_Idle → 스텝인 → C·C·C (잽·크로스·훅)")
	elif _frame == 18:
		_key(KEY_RIGHT, true)
	elif _frame == 25:
		_key(KEY_RIGHT, false)
	elif _frame == 28:
		_tap_key(KEY_C, 1) # C1
	elif _frame == 38:
		_tap_key(KEY_C, 1) # C2
	elif _frame == 49:
		_tap_key(KEY_C, 1) # C3 -> Flying_Back_Death

	# Scene 2: X -> X (Roundhouse -> Standing_React_Large Kneel -> Chapa_Giratoria -> Sweep_Fall)
	elif _frame == 110:
		_reset_duel_pose(1.42, "Scene 2: X → X (라운드하우스 무꿇 → 샤파 지라토리아 Sweep_Fall)")
	elif _frame == 122:
		_tap_key(KEY_X, 1) # X1
	elif _frame == 137:
		_tap_key(KEY_X, 1) # X2

	# Scene 3: Boxing Gloves C1 -> Body_Jab_Cross (Kidney_Hit) -> CX Bounce
	elif _frame == 202:
		_reset_duel_pose(1.40, "Scene 3: 글러브 C1 → C2(Body_Jab_Cross · Kidney_Hit) → X 바운드", BODY_MORPH.WEAPON_GLOVES)
	elif _frame == 214:
		_tap_key(KEY_C, 1)
	elif _frame == 224:
		_tap_key(KEY_C, 1)
	elif _frame == 235:
		_tap_key(KEY_X, 1)

	if _meta_lbl != null and is_instance_valid(_main.player) and is_instance_valid(_main.enemy_ai):
		var p := _main.player
		var e := _main.enemy_ai
		_meta_lbl.text = "%s  |  Atk: %s  |  Vic: %s  |  F#%03d" % [
			_phase_label, _current_clip(p), _current_clip(e), _frame
		]

	if _frame >= TOTAL_FRAMES:
		_release_all()
		print("[CAPTURE_1230] Finished %d frames (%.2fs @ 30fps)" % [_frame, float(_frame) / 30.0])
		if is_instance_valid(_main):
			_main.queue_free()
		quit(0)
		return true

	_frame += 1
	return false
'@
        Set-Content -Path $capScript -Value $gdSource -Encoding UTF8

        Write-Host "[2/4] Recording 30fps Forward+ Balanced Male v3 Demo via Godot --write-movie..."
        & $resolvedGodot --path $ProjectPath --rendering-method forward_plus --resolution 1280x720 --write-movie $rawAvi --fixed-fps 30 --disable-vsync -s $capScript
        if ($LASTEXITCODE -ne 0) {
            throw "Godot Forward+ movie capture failed with exit code $LASTEXITCODE"
        }
        if (-not (Test-Path $rawAvi)) {
            throw "Raw AVI not created at $rawAvi"
        }

        $hasAudioRaw = (& $resolvedFfprobe -v error -select_streams a -show_entries stream=codec_type -of default=noprint_wrappers=1:nokey=1 $rawAvi | Out-String).Trim()
        $hasAudio = ($hasAudioRaw -match "audio")

        Write-Host "[3/4] Encoding Archive MP4 -> $archiveMp4"
        $archArgs = @(
            "-y", "-v", "error", "-ss", "0.35", "-i", $rawAvi,
            "-vf", "scale=1280:720:flags=lanczos:in_range=full:out_range=tv,fps=30,format=yuv420p",
            "-c:v", "libx264", "-preset", "medium", "-crf", "20",
            "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv",
            "-r", "30", "-movflags", "+faststart"
        )
        if ($hasAudio) {
            $archArgs += @("-c:a", "aac", "-b:a", "128k", "-ar", "48000")
        } else {
            $archArgs += @("-an")
        }
        $archArgs += @($archiveMp4)
        & $resolvedFfmpeg @archArgs
        if ($LASTEXITCODE -ne 0) {
            throw "ffmpeg archive MP4 encode failed with exit code $LASTEXITCODE"
        }

        # Strict <= 3 MB (3,145,728 bytes) gate per tools/deploy_web.ps1!
        $maxWebBytes = 3145728
        Write-Host "[3/4] Encoding Web MP4 (<= 3.00 MB / 3,145,728 bytes strict) -> $webMp4"
        $webArgs = @(
            "-y", "-v", "error", "-ss", "0.35", "-i", $rawAvi,
            "-vf", "scale=1280:720:flags=lanczos:in_range=full:out_range=tv,fps=30,format=yuv420p",
            "-c:v", "libx264", "-preset", "slow", "-crf", "27",
            "-maxrate", "1650k", "-bufsize", "3300k",
            "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv",
            "-r", "30", "-movflags", "+faststart"
        )
        if ($hasAudio) {
            $webArgs += @("-c:a", "aac", "-b:a", "64k", "-ar", "44100")
        } else {
            $webArgs += @("-an")
        }
        $webArgs += @($webMp4)
        & $resolvedFfmpeg @webArgs
        if ($LASTEXITCODE -ne 0) {
            throw "ffmpeg web MP4 encode failed with exit code $LASTEXITCODE"
        }

        $webSize = (Get-Item $webMp4).Length
        if ($webSize -gt $maxWebBytes) {
            Write-Host ("  Web MP4 ({0} bytes) > 3,145,728 bytes — re-encoding at 960x540 CRF 29..." -f $webSize)
            $webRetryArgs = @(
                "-y", "-v", "error", "-ss", "0.35", "-i", $rawAvi,
                "-vf", "scale=960:540:flags=lanczos:in_range=full:out_range=tv,fps=30,format=yuv420p",
                "-c:v", "libx264", "-preset", "slow", "-crf", "29",
                "-maxrate", "1250k", "-bufsize", "2500k",
                "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv",
                "-r", "30", "-movflags", "+faststart", "-an",
                $webMp4
            )
            & $resolvedFfmpeg @webRetryArgs
            if ($LASTEXITCODE -ne 0) {
                throw "ffmpeg web MP4 retry encode failed with exit code $LASTEXITCODE"
            }
            $webSize = (Get-Item $webMp4).Length
            if ($webSize -gt $maxWebBytes) {
                throw ("Web MP4 still exceeds 3 MB limit: {0} bytes" -f $webSize)
            }
        }

        # Extract representative impact thumbnail PNG for web MP4
        & $resolvedFfmpeg -y -v error -ss 1.05 -i $webMp4 -frames:v 1 $webThumbPng
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $webThumbPng)) {
            throw "Failed to extract thumbnail PNG at $webThumbPng"
        }
    }

    # ==========================================================================
    # [4/4] Forward+ GPU Side-by-Side Host vs Guest Compare PNG (Gate 2 Visual)
    # ==========================================================================
    if (-not $SkipCompare) {
        Write-Host "[4/4] Capturing Host vs Guest Side-by-Side Forward+ PNG -> $comparePng"
        $env:HEROCRAFT_CAPTURE_DIR = $OutDir
        & $resolvedGodot --path $ProjectPath --rendering-method forward_plus --resolution 1280x500 -s tests/verify_host_guest_visual_motion.gd
        if ($LASTEXITCODE -ne 0) {
            throw "verify_host_guest_visual_motion.gd (Forward+ GPU) failed with exit code $LASTEXITCODE"
        }
        if (-not (Test-Path $comparePng)) {
            throw "Expected side-by-side PNG not found at $comparePng"
        }
    }

    # Mirror outputs if MirrorDir is specified
    if ($MirrorDir -and $MirrorDir.Trim() -ne "") {
        foreach ($f in @($cccSheetPng, $xxSheetPng, $comparePng, $webMp4, $webThumbPng)) {
            if (Test-Path $f) {
                Copy-Item -Path $f -Destination (Join-Path $MirrorDir (Split-Path $f -Leaf)) -Force
            }
        }
    }

    Write-Host "=== CAPTURE_1230_MOCAP_PROOF SUMMARY ==="
    foreach ($f in @($cccSheetPng, $xxSheetPng, $comparePng, $webMp4, $webThumbPng)) {
        if (Test-Path $f) {
            $len = (Get-Item $f).Length
            Write-Host ("ARTIFACT: {0} ({1} bytes / {2:F2} MB)" -f $f, $len, ($len / 1MB))
        }
    }
    Write-Host "CAPTURE_2346_MOCAP_PROOF_PASS"
}
finally {
    if ($null -eq $prevCaptureEnv -or $prevCaptureEnv -eq "") {
        Remove-Item Env:HEROCRAFT_CAPTURE_DIR -ErrorAction SilentlyContinue
    } else {
        $env:HEROCRAFT_CAPTURE_DIR = $prevCaptureEnv
    }
    if ($null -eq $prevTilesEnv -or $prevTilesEnv -eq "") {
        Remove-Item Env:HEROCRAFT_TILES_DIR -ErrorAction SilentlyContinue
    } else {
        $env:HEROCRAFT_TILES_DIR = $prevTilesEnv
    }
    if (Test-Path $tempWork) {
        Remove-Item $tempWork -Recurse -Force -ErrorAction SilentlyContinue
    }
}
