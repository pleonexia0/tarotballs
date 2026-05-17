# Tarot Balls - Development Guide

## Project Overview
Earclacks-inspired physics battle game built in Godot 4. Colored balls with spinning weapons bounce around an arena, fighting to the death.

## Architecture

### Core Files
- `scenes/ball/ball.gd` — Ball entity with HP, weapon drawing, damage detection, parry system, hitstop
- `scenes/ball/ball.tscn` — Ball scene (RigidBody2D + CollisionShape2D + Labels)
- `scripts/game_manager.gd` — Match flow, fighter selection menu, arena, gravity, stats HUD
- `scenes/main.tscn` — Main scene with arena, camera, UI layer

### How Weapons Work
Weapons are **not** separate scenes. They are properties on the Ball class, drawn directly in `Ball._draw()`. Each weapon type has its own draw method (`_draw_sword()`, `_draw_spear()`, etc).

Damage detection uses **distance checks** in `_physics_process()`, not Area2D overlaps. The sword's midpoint position is compared against other balls' positions each frame.

**Do NOT use:**
- `_draw()` on Area2D children of RigidBody2D (unreliable rendering)
- `preload()` for GPU particle scenes in critical scripts (silent failures kill the whole script)
- Polygon2D/Line2D as child nodes of Area2D (also unreliable)

### Fighter Definitions
All 6 fighters are defined as dictionaries in `GameManager.FIGHTERS`. Each has:
- Visual: name, color, weapon_type, weapon_color
- Stats: damage, spin_speed, length, width, orbit, knockback, cooldown, max_hp
- Scaling: scaling_mode (damage/speed/none), per-hit increases

### Weapon Types
| Type | Draw Method | Visual |
|------|-----------|--------|
| sword | `_draw_sword()` | Pointed blade + guard + handle |
| spear | `_draw_spear()` | Long shaft + triangular head |
| hammer | `_draw_hammer()` | Handle + wide rectangle head |
| dagger | `_draw_dagger()` | Short tapered blade + small guard |
| greatsword | `_draw_greatsword()` | Wide tapering blade + big guard |
| flail | `_draw_flail()` | Handle + dashed chain + spiked ball |

### Physics
- Balls are RigidBody2D with `gravity_scale = 0` — gravity is applied manually by GameManager and ramps over time
- PhysicsMaterial: bounce = 1.3, friction = 0, no damping — balls gain energy each bounce
- Walls: StaticBody2D on collision layer 4, bounce = 1.0
- Balls: collision layer 1, mask 5 (balls + walls)

### Parry System
- Each frame, before checking sword-vs-ball, checks if two sword blades overlap (3 sample points along each blade)
- On parry: both spin directions reverse, both knocked apart, yellow spark flash, screen shake, 0.3s cooldown

### Hitstop
- On sword-vs-ball hit: `get_tree().paused = true` for 60ms
- Timer uses `create_timer(0.06, true, false, true)` — last param makes it tick while paused

### Game Flow
1. Menu state: player picks LEFT fighter, then RIGHT fighter, or FREE FOR ALL
2. Fighting state: balls bounce with ramping gravity, weapons spin and deal damage
3. Last ball standing wins, SPACE returns to menu

## Code Conventions
- GDScript, Godot 4.6
- No external dependencies or plugins
- Visuals drawn with `_draw()` primitives (draw_polygon, draw_line, draw_circle, draw_arc)
- All scenes are minimal .tscn with logic in .gd scripts
