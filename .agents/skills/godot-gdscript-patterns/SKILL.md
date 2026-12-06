---
name: godot-gdscript-patterns
description: Master Godot 4 GDScript patterns including signals, scenes, state machines, and optimization. Use when building Godot games, implementing game systems, or learning GDScript best practices.
---

# Godot GDScript Patterns

> [!IMPORTANT]
> **HeroCraft Constitutional Guard (`Godot 4.7.2-stable Forward+`):**
> 1. **단일 파이터 순수 액션 헌법:** 상태머신·컴포넌트 설계 시 단일 파이터(`CharacterBody3D`) 기준으로 적용하며, `F1~F4` 용병 교체 / 4인 스쿼드 태그매치 패턴은 영구 금지합니다.
> 2. **Godot `4.7.2-stable` 3D 정렬:** 아래 기본 예시는 `CharacterBody2D`이나 HeroCraft는 `Godot 4.7.2-stable` 3D(`CharacterBody3D` · `Area3D` · Jolt) 및 정적 타입을 사용하며, 구형 4.2/4.3 비권장 API를 쓰지 않습니다.
> 3. **`0토큰` Godot ACI:** 대형 `.gd` 파일은 `py tools/gd_aci_inspector.py outline|view|check`로 조회·검증합니다.

Production patterns for Godot 4.7.2 game development with GDScript, covering architecture, signals, scenes, and optimization.

## When to Use This Skill

- Building games with Godot 4
- Implementing game systems in GDScript
- Designing scene architecture
- Managing game state
- Optimizing GDScript performance
- Learning Godot best practices

## Core Concepts

### 1. Godot Architecture

```
Node: Base building block
├── Scene: Reusable node tree (saved as .tscn)
├── Resource: Data container (saved as .tres)
├── Signal: Event communication
└── Group: Node categorization
```

### 2. GDScript Basics

```gdscript
class_name Player
extends CharacterBody2D

# Signals
signal health_changed(new_health: int)
signal died

# Exports (Inspector-editable)
@export var speed: float = 200.0
@export var max_health: int = 100
@export_range(0, 1) var damage_reduction: float = 0.0
@export_group("Combat")
@export var attack_damage: int = 10
@export var attack_cooldown: float = 0.5

# Onready (initialized when ready)
@onready var sprite: Sprite2D = $Sprite2D
@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var hitbox: Area2D = $Hitbox

# Private variables (convention: underscore prefix)
var _health: int
var _can_attack: bool = true

func _ready() -> void:
    _health = max_health

func _physics_process(delta: float) -> void:
    var direction := Input.get_vector("left", "right", "up", "down")
    velocity = direction * speed
    move_and_slide()

func take_damage(amount: int) -> void:
    var actual_damage := int(amount * (1.0 - damage_reduction))
    _health = max(_health - actual_damage, 0)
    health_changed.emit(_health)

    if _health <= 0:
        died.emit()
```

## Detailed patterns and worked examples

Detailed pattern documentation lives in `references/details.md`. Read that file when the navigation tier above is insufficient.

