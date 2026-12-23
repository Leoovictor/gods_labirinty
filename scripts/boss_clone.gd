extends "res://scripts/enemy.gd"
## IMAGEM FALSA da Völva renascida: paira, atira um orbe por vez e estoura com qualquer golpe (ou com o próprio orbe devolvido).
## Quem olhar bem percebe: ela treme e não ilumina o chão.

var of                          # a Völva verdadeira
var age := 0.0
var spot := Vector3.ZERO


func setup(g, k: String, pos: Vector3) -> void:
	super.setup(g, k, pos)
	spot = pos
	half = of.half
	contact_damage = 0
	hp = 9999
	max_hp = 9999
	attack_cd = randf_range(0.8, 1.8)
	sprite.texture = of.art["walk"][0]
	sprite.pixel_size = of.sprite.pixel_size
	sprite.offset = of.sprite.offset
	sprite.position = of.sprite.position


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	age += delta
	if not is_instance_valid(of) or of.dead or age > 7.0:
		pop()
		return
	attack_cd -= delta
	var pp: Vector3 = game.player.global_position
	facing = 1 if pp.x > global_position.x else -1
	global_position = spot + Vector3(sin(t * 1.1) * 0.4, sin(t * 1.8) * 0.3, 0.0)
	var casting := attack_cd < 0.5
	if attack_cd <= 0.0:
		attack_cd = 2.4
		var from := global_position + Vector3(facing * (half.x + 0.6), half.y * 1.1, 0.2)
		game.spawn_enemy_shot(from, (pp + Vector3(0, 0.9, 0.2) - from).normalized(), int(of.damage * 0.7), Color(of.info["color"]), 7.5, self)
	sprite.flip_h = facing > 0
	sprite.texture = of.art["attack"][1] if casting else of.art["walk"][int(t * 6.0) % 4]
	var a := 0.55 if int(t * 14.0) % 7 == 0 else 0.86
	sprite.modulate = Color(0.8, 0.95, 1.15, a)


func take_hit(_dmg: int, _dir: float, _heavy: bool, _crit: bool, soft := false) -> void:
	if not dead and not soft:
		game.register_hit()
		pop()


func parried(_duration: float) -> void:
	pop()


func ignite(_duration: float) -> void:
	pass


func pop() -> void:
	if dead:
		return
	dead = true
	collision_layer = 0
	game.enemies.erase(self)
	Som.play("break", -4.0, 0.1, 1.4)
	Fx.burst(game.level_root, global_position + Vector3(0, half.y, 0.3), Color("#cfefff"), 40, 6.0, 0.6)
	queue_free()
