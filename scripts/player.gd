extends CharacterBody3D
## HERÓI JOGÁVEL (Zeus, Xangô ou Ogum): movimento estilo roguelite de ação (coyote time, buffer de pulo,
## pulo variável, dash com invencibilidade, combo de 3 golpes, Raio de Xangô) e o ESPECIAL de cada herói,
## que carrega acertando e derrotando vilões.
## O jogo é 3D, mas o herói só anda no plano z = 0 (o eixo z fica travado).

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")

const GROUND_ACCEL := 70.0
const AIR_ACCEL := 45.0
const GRAVITY := 44.0
const JUMP_VELOCITY := 17.6
const MAX_FALL := 24.0
const COYOTE := 0.1
const JUMP_BUFFER := 0.13
const DASH_SPEED := 20.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.5
const BOLT_COOLDOWN := 1.1
const COMBO_DAMAGE := [12, 15, 26]
const ATTACK_TIME := [0.26, 0.26, 0.4]
const ATTACK_HIT_AT := [0.06, 0.06, 0.12]
const SPECIAL_MAX := 100.0
const SWING_HAND := 34.0 / 18.0   # altura das mãos no quadro zeus_pf_swing
const PARRY_WINDOW := 0.22      # janela para aparar (s)
const PARRY_COOLDOWN := 0.5
const HALF_STAND := 0.68
const HALF_CROUCH := 0.36       # abaixado: tiros e golpes altos passam por cima

var game
var max_hp := 100
var hp := 100
var dead := false
var facing := 1
var half := Vector2(0.3, 0.68)

var coyote_t := 0.0
var jump_buf := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var air_dash_used := false
var air_dashes := 0            # Iansã (Ventania): dois dashes no ar
var double_used := false       # Xangô (Salto do Trovão): pulo duplo
var gliding := false           # Zeus (Planar)
var glide_fx_t := 0.0
var since_hurt := 9.0          # Oxalá (Paz Interior)
var regen_t := 0.0
var attack_step := -1
var last_step := -1
var attack_t := 0.0
var attack_hit_done := false
var attack_queued := false
var combo_reset_t := 0.0
var bolt_cd := 0.0
var iframes := 0.0
var hurt_t := 0.0
var stagger_t := 0.0
var grabbed_by = null               # tentáculo que está apertando o herói
var throw_a := Vector3.ZERO         # arremesso de volta à beirada: de, para, tempo
var throw_b := Vector3.ZERO
var tossed_t := 0.0
const TOSS_TIME := 0.5
# Gancho: o herói se prende com um laço de luz e balança como pêndulo
const HOOK_G := 28.0
const HOOK_LEN := 3.35              # do gancho até os pés
const HOOK_MAX := 1.15              # ângulo máximo (rad)
var hook: Node3D = null
var last_hook: Node3D = null
var hook_lock := 0.0                # não gruda de novo no gancho que acabou de soltar
var hook_a := 0.0
var hook_w := 0.0
var hook_len := HOOK_LEN
var hook_rope = null            # raio de Zeus (sprite) ou faixa de luz (outros heróis)
var aegis := 0                     # Bênção de Atena (loja): golpes anulados restantes nesta tentativa
var dizzy_t := 0.0                 # atordoado por golpe do Guardião: estrelas girando sobre a cabeça
var dizzy_fx_t := 0.0
var anim_t := 0.0
var afterimage_t := 0.0
var squash := Vector2.ZERO
var safe_pos := Vector3.ZERO
var safe_t := 0.0

var pivot: Node3D
var sprite: Sprite3D
var anim_idle: Array
var anim_run: Array
var anim_jump: Array
var anim_attack: Array
var anim_hits: Array = []      # combo próprio do herói: [golpe 1, golpe 2, golpe 3], 4 quadros cada (art_src/sprites/*_attack_sheet)
var anim_walk: Array        # novas folhas do ChatGPT (art_src/sprites); vazias se o herói não tiver
var anim_dash: Array
var anim_swing: Array          # pendurado no gancho (01 pernas para trás .. 07 pernas para a frente)
var anim_hookbolt: Array       # o raio que serve de corda
var anim_hurt: Array
var anim_finisher: Array
var anim_special: Array
var special_anim_t := 0.0
const SPECIAL_ANIM := 0.6
var throw_t := 0.0

var hero_id := "zeus"
var passive_kit := "zeus"         # mecânica do passivo (herói de origem): glide, pulo duplo, armadura, 2 dashes no ar, cura
var special_kit := "zeus"         # mecânica do especial: tempestade, terremoto, vento, luz, investida
var fx_color := Color("#7ff8f0")  # cor dos efeitos do especial
var hero: Dictionary
var run_speed := 7.5
var dmg_mult := 1.0
var hero_color := Color("#7ff8f0")
var special := 0.0
var special_ready_shown := false
var charge_t := 0.0          # Ogum: avanço do Abre-Caminhos
var charge_hit: Array = []
var parry_t := 0.0             # >0: aparando
var parry_cd := 0.0
var parry_pose_t := 0.0        # pose de "aparou!" depois do sucesso
var crouching := false
var low_attack := false        # o golpe atual é a rasteira (abaixado)
var slam := false              # Queda do Martelo: mergulhando
var slam_pose_t := 0.0
var lunge_t := 0.0             # Lança de Ogum: estocada
var lunge_hit: Array = []
var dash_hit: Array = []       # Leque de Iansã: quem já levou o corte de vento neste dash
var since_dash := 9.0
var anim_crouch: Array
var anim_low: Array
var anim_parry: Array
var anim_slam: Array
var anim_ride: Array          # dash no chão: Zeus surfando no raio (vazio para quem não tem a arte)
var anim_cloud: Array         # dash no ar: Zeus montado na nuvem
var dash_air := false


func setup(g, pos: Vector3) -> void:
	game = g
	hero_id = game.state.hero
	hero = game.state.hero_data()
	run_speed = float(hero["speed"])
	dmg_mult = float(hero["damage"])
	hero_color = Color(hero["color"])
	passive_kit = String(hero.get("passive_kit", hero_id))
	special_kit = String(hero.get("special_kit", hero_id))
	fx_color = Color(hero.get("fx", hero["color"]))
	# itens da loja do Oráculo
	run_speed *= 1.0 + 0.08 * game.state.shop_level("sandalias")
	dmg_mult *= 1.0 + 0.10 * game.state.shop_level("forja")
	aegis = game.state.shop_level("atena")
	if game.state.shop_level("centelha") > 0:
		special = SPECIAL_MAX * 0.5
	max_hp = game.state.max_hp()
	hp = max_hp
	position = pos
	safe_pos = pos
	collision_layer = 2
	collision_mask = 9          # 1 = pedra, 8 = lajes de mármore
	axis_lock_linear_z = true
	floor_snap_length = 0.25
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.35, 0.5)
	shape.shape = box
	shape.position.y = 0.675
	add_child(shape)

	pivot = Node3D.new()
	add_child(pivot)
	var prefix: String = hero["frames"]
	anim_idle = Art.frames(prefix + "_idle")
	anim_run = Art.frames(prefix + "_run")
	anim_jump = Art.frames(prefix + "_jump")
	anim_attack = Art.frames(prefix + "_attack")
	anim_hits = [Art.frames_opt(prefix + "_hit1"), Art.frames_opt(prefix + "_hit2"), Art.frames_opt(prefix + "_hit3")]
	anim_walk = Art.frames_opt(prefix + "_walk")
	var dh := Art.frames_opt(prefix + "_dashhurt")
	anim_dash = dh.slice(0, 2)
	anim_hurt = dh.slice(2, 4)
	anim_finisher = Art.frames_opt(prefix + "_finisher")
	anim_special = Art.frames_opt(prefix + "_special")
	anim_crouch = Art.frames_opt(prefix + "_crouch")
	anim_low = Art.frames_opt(prefix + "_low")
	anim_parry = Art.frames_opt(prefix + "_parry")
	anim_slam = Art.frames_opt(prefix + "_slam")
	anim_ride = Art.frames_opt(prefix + "_ride")
	anim_cloud = Art.frames_opt(prefix + "_cloud")
	anim_swing = Art.frames_opt(prefix + "_swing", 7)
	anim_hookbolt = Art.frames_opt(prefix.replace("_pf", "") + "_hookbolt")
	if anim_special.is_empty():
		# Iansã e Oxalá: os quadros 3-4 do ataque são o especial; o golpe final usa os quadros 1-2.
		anim_special = [anim_attack[1], anim_attack[2], anim_attack[3], anim_attack[3]]
	sprite = Art.sprite(anim_idle[0])
	pivot.add_child(sprite)

	# Luz de preenchimento na frente de Zeus: ele lê bem mesmo com as tochas atrás.
	var fill := OmniLight3D.new()
	fill.light_color = Color("#ffe9c4")
	fill.light_energy = 0.9
	fill.omni_range = 3.4
	fill.position = Vector3(0, 1.2, 1.5)
	add_child(fill)


func center() -> Vector2:
	return Vector2(global_position.x, global_position.y + half.y)


func _physics_process(delta: float) -> void:
	anim_t += delta
	if dead:
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL)
		move_and_slide()
		_animate(delta)
		return

	if grabbed_by != null or tossed_t > 0.0:
		_held(delta)
		return

	if game.in_intro():
		# cena de chegada ao chefe: o herói assiste parado e nada o machuca
		attack_step = -1
		dash_t = 0.0
		charge_t = 0.0
		lunge_t = 0.0
		hurt_t = 0.0
		stagger_t = 0.0
		special_anim_t = 0.0
		slam = false
		gliding = false
		crouching = false
		iframes = maxf(iframes, 0.3)
		facing = 1
		velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
		velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL)
		move_and_slide()
		_animate(delta)
		return

	dash_cd -= delta
	bolt_cd -= delta
	throw_t -= delta
	special_anim_t -= delta
	iframes -= delta
	hurt_t -= delta
	stagger_t -= delta
	dizzy_t -= delta
	if dizzy_t > 0.0:
		dizzy_fx_t -= delta
		if dizzy_fx_t <= 0.0:
			dizzy_fx_t = 0.08
			var a := anim_t * 9.0
			Fx.burst(game.level_root, global_position + Vector3(cos(a) * 0.35, 1.75, 0.4 + sin(a) * 0.2), Color("#ffe36b"), 1, 0.3, 0.25)
	combo_reset_t -= delta
	parry_t -= delta
	parry_cd -= delta
	parry_pose_t -= delta
	slam_pose_t -= delta
	since_dash += delta
	hook_lock -= delta

	var input_x := Input.get_axis("move_left", "move_right")
	if stagger_t > 0.0:
		input_x = 0.0

	# --- Abaixar (segurar ↓ no chão): fica parado, área atingível menor.
	crouching = is_on_floor() and Input.is_action_pressed("move_down") and stagger_t <= 0.0 and charge_t <= 0.0 and lunge_t <= 0.0
	half.y = HALF_CROUCH if crouching and attack_step < 0 or (low_attack and attack_step >= 0) else HALF_STAND
	if crouching:
		if absf(input_x) > 0.1 and attack_step < 0:
			facing = 1 if input_x > 0.0 else -1
		input_x = 0.0

	# --- Aparar / parry (F): na hora certa, anula o golpe, devolve tiros e atordoa o atacante.
	if Input.is_action_just_pressed("parry") and parry_cd <= 0.0 and stagger_t <= 0.0 and charge_t <= 0.0:
		parry_t = PARRY_WINDOW
		parry_cd = PARRY_COOLDOWN
		attack_step = -1
		game.spawn_slash(global_position + Vector3(facing * 0.35, 0.85, 0.35), facing, 1, Color("#fff1c8"), 0.75)

	# --- Lança de Ogum (relíquia): estocada
	if lunge_t > 0.0:
		_update_lunge(delta)
		return
	if is_on_floor():
		coyote_t = COYOTE
		air_dash_used = false
		air_dashes = 0
		double_used = false
		safe_t -= delta
		if safe_t <= 0.0 and _ground_both_sides():
			safe_pos = global_position
			safe_t = 0.25
	else:
		coyote_t -= delta

	if Input.is_action_just_pressed("jump"):
		jump_buf = JUMP_BUFFER
	else:
		jump_buf -= delta

	# --- Ânfora de néctar (R): cura metade da vida
	if Input.is_action_just_pressed("potion"):
		_drink()

	# --- Gancho: Espaço (ou E) no ar, perto da argola, prende; de novo, solta
	if hook != null:
		_swing(delta, input_x)
		return
	if not is_on_floor() and coyote_t <= 0.0 and stagger_t <= 0.0 and charge_t <= 0.0 and not slam \
			and (jump_buf > 0.0 or Input.is_action_just_pressed("interact")):
		var h = game.nearest_hook(self)
		if h != null:
			_grab_hook(h["node"])
			return

	# --- Especial (carrega acertando e derrotando vilões)
	if charge_t > 0.0:
		_update_charge(delta)
		return
	if Input.is_action_just_pressed("special") and stagger_t <= 0.0:
		if special >= SPECIAL_MAX:
			_do_special()
			if charge_t > 0.0:
				return
		else:
			game.hud.toast("Especial carregando: %d%%. Acerte e derrote vilões!" % int(special))

	# --- Dash (atravessa inimigos, invencível durante o dash)
	if Input.is_action_just_pressed("dash") and dash_cd <= 0.0 and stagger_t <= 0.0 and (is_on_floor() or air_dashes < (2 if passive_kit == "iansa" else 1)):
		if absf(input_x) > 0.1:
			facing = 1 if input_x > 0.0 else -1
		dash_t = DASH_TIME
		dash_cd = DASH_COOLDOWN
		Som.play("dash")
		dash_air = not is_on_floor()
		if not is_on_floor():
			air_dash_used = true
			air_dashes += 1
		iframes = maxf(iframes, DASH_TIME + 0.06)
		attack_step = -1
		dash_hit = []
		Fx.burst(game.level_root, global_position + Vector3(0, 0.3, 0.2), Color("#e7d4ac"), 8, 2.5, 0.35)
	if dash_t > 0.0 or since_dash < 0.15:
		if Input.is_action_just_pressed("attack") and game.state.has_relic("lanca"):
			_start_lunge()
			return
	if dash_t > 0.0:
		dash_t -= delta
		since_dash = 0.0
		velocity = Vector3(facing * DASH_SPEED, 0.0, 0.0)
		if game.state.has_relic("leque"):
			_dash_cut()
		afterimage_t -= delta
		if afterimage_t <= 0.0:
			afterimage_t = 0.03
			_afterimage()
		move_and_slide()
		position.z = 0.0
		_animate(delta)
		return

	# --- Combo de 3 golpes
	if Input.is_action_just_pressed("attack") and stagger_t <= 0.0 and not slam and not is_on_floor() \
			and Input.is_action_pressed("move_down") and game.state.has_relic("martelo"):
		_start_slam()
	elif Input.is_action_just_pressed("attack") and stagger_t <= 0.0 and crouching and attack_step < 0:
		_start_attack(0, 0.0)
		low_attack = true
		velocity.x = facing * 1.5
	elif Input.is_action_just_pressed("attack") and stagger_t <= 0.0 and not slam:
		if attack_step < 0:
			var next := last_step + 1 if combo_reset_t > 0.0 and last_step < 2 else 0
			_start_attack(next, input_x)
		else:
			attack_queued = true
	if attack_step >= 0:
		attack_t += delta
		# durante todo o golpe a lâmina rebate bolinhas de poder (não só no instante do acerto)
		var rr := 1.9 if attack_step == 2 else 1.5
		game.reflect_shots(global_position.x + facing * rr * 0.5, global_position.y + (0.3 if low_attack else 0.8), rr * 0.5 + 0.2, 0.95)
		if not attack_hit_done and attack_t >= ATTACK_HIT_AT[attack_step]:
			attack_hit_done = true
			_do_hit()
		if attack_t >= ATTACK_TIME[attack_step]:
			if attack_queued and attack_step < 2:
				_start_attack(attack_step + 1, input_x)
			else:
				last_step = attack_step if not low_attack else -1
				combo_reset_t = 0.35
				attack_step = -1
				low_attack = false

	# --- Raio à distância (desde o início; dá menos dano que os golpes de perto).
	# Com o presente de Xangô, recarrega na metade do tempo e acerta mais forte.
	if Input.is_action_just_pressed("bolt") and bolt_cd <= 0.0 and stagger_t <= 0.0:
		if true:
			bolt_cd = BOLT_COOLDOWN * (0.5 if game.state.bolt_unlocked else 1.0)
			throw_t = 0.25
			game.spawn_bolt(global_position + Vector3(facing * 0.8, 0.95, 0.1), facing)
			squash = Vector2(-0.12, 0.08)

	# --- Movimento horizontal
	var target := input_x * run_speed
	if attack_step >= 0:
		target *= 0.3
	var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	if stagger_t > 0.0:
		accel = 8.0
	velocity.x = move_toward(velocity.x, target, accel * delta)
	if absf(input_x) > 0.1 and attack_step < 0:
		facing = 1 if input_x > 0.0 else -1

	# --- Pulo (buffer + coyote time + altura variável)
	if jump_buf > 0.0 and coyote_t > 0.0 and stagger_t <= 0.0:
		velocity.y = JUMP_VELOCITY
		jump_buf = 0.0
		coyote_t = 0.0
		Som.play("jump", -4.0)
		squash = Vector2(-0.2, 0.25)
		# poeira ao sair do chão + faíscas da cor do herói
		Fx.dust(game.level_root, global_position + Vector3(0, 0.08, 0.3), 10, 3.2, Color("#d9c7a0"), 0.25)
		Fx.burst(game.level_root, global_position + Vector3(0, 0.15, 0.3), hero_color, 6, 2.5, 0.3)
	elif jump_buf > 0.0 and passive_kit == "xango" and not double_used and not is_on_floor() and stagger_t <= 0.0 and not slam:
		# Salto do Trovão: pulo duplo com estrondo
		double_used = true
		jump_buf = 0.0
		velocity.y = JUMP_VELOCITY * 0.9
		squash = Vector2(-0.2, 0.25)
		game.thunder_hop(self)
	if Input.is_action_just_released("jump") and velocity.y > 0.0:
		velocity.y *= 0.45
	# Planar (Zeus): segurando o pulo enquanto cai, desce devagar numa nuvem
	gliding = passive_kit == "zeus" and not is_on_floor() and velocity.y < 0.0 and Input.is_action_pressed("jump") \
		and not slam and attack_step < 0 and stagger_t <= 0.0
	if gliding:
		velocity.y = maxf(velocity.y, -2.6)
		glide_fx_t -= delta
		if glide_fx_t <= 0.0:
			glide_fx_t = 0.07
			Fx.dust(game.level_root, global_position + Vector3(-facing * 0.2, -0.05, 0.2), 4, 1.4, Color("#c9d4ff"), -0.6)
	# Paz Interior (Oxalá): regenera fora de perigo
	since_hurt += delta
	if passive_kit == "oxala" and since_hurt > 4.0 and hp < max_hp:
		regen_t += delta
		if regen_t >= 1.5:
			regen_t = 0.0
			hp = mini(max_hp, hp + 2)
			Fx.burst(game.level_root, global_position + Vector3(0, 1.0, 0.3), hero_color.lightened(0.5), 6, 1.5, 0.5)

	var g := GRAVITY
	if attack_step >= 0 and not is_on_floor() and velocity.y < 0.0:
		g *= 0.45
	velocity.y = maxf(velocity.y - g * delta, -MAX_FALL)

	if slam:
		velocity = Vector3(0.0, -30.0, 0.0)
	var was_in_air := not is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	position.z = 0.0
	if slam and is_on_floor():
		_slam_land()
	if was_in_air and is_on_floor() and fall_speed < -3.0:
		# poeira ao cair: mais forte quanto maior a queda
		var k := clampf((-fall_speed - 3.0) / 18.0, 0.0, 1.0)
		squash = Vector2(0.12 + 0.15 * k, -0.1 - 0.14 * k)
		Som.play("land", -10.0 + 8.0 * k)
		Fx.dust(game.level_root, global_position + Vector3(0, 0.06, 0.3), int(8 + 18 * k), 2.5 + 4.0 * k, Color("#d9c7a0"), 0.2)
		if k > 0.55:
			Fx.burst(game.level_root, global_position + Vector3(0, 0.1, 0.3), Color("#fff1c8"), 10, 3.0, 0.3)
			game.shake = maxf(game.shake, 0.25 * k)

	if global_position.y < -3.0:
		_pit_fall()
	_animate(delta)


func _start_attack(step: int, input_x: float) -> void:
	low_attack = false
	attack_step = step
	attack_t = 0.0
	attack_hit_done = false
	attack_queued = false
	if absf(input_x) > 0.1:
		facing = 1 if input_x > 0.0 else -1
	velocity.x = facing * (3.5 if step < 2 else 7.0)
	squash = Vector2(0.12, -0.06)
	Som.play("swing%d" % (step + 1), -2.0, 0.08, 0.85 if hero_id in ["ogum", "xango", "tupa"] else (1.15 if hero_id == "curupira" else 1.0))


func _do_hit() -> void:
	var dmg := int((10 if low_attack else COMBO_DAMAGE[attack_step]) * dmg_mult)
	var heavy := attack_step == 2
	var reach := 1.9 if heavy else (1.7 if low_attack else 1.5)
	var cx := global_position.x + facing * reach * 0.5
	var cy := global_position.y + (0.3 if low_attack else 0.7)
	var hit_any := false
	for e in game.enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		var c: Vector2 = e.center()
		if absf(c.x - cx) < reach * 0.5 + 0.1 + e.half.x and absf(c.y - cy) < 0.85 + e.half.y:
			var crit := randf() < 0.15
			var amount := int(dmg * (1.6 if crit else 1.0) * randf_range(0.9, 1.1))
			e.take_hit(amount, float(facing), heavy, crit)
			if game.state.has_relic("brasa") and is_instance_valid(e) and not e.dead:
				e.ignite(3.0)
			add_special(4.0 if heavy else 2.5)
			hit_any = true
	if game.hit_breakables(cx, cy, reach * 0.5 + 0.1, 0.85):
		hit_any = true
	if low_attack:
		game.spawn_hero_slash(hero_id, global_position + Vector3(facing * 0.3, 0.3, 0.35), facing, 0, 0.8)
	else:
		game.spawn_hero_slash(hero_id, global_position + Vector3(facing * 0.2, 0.8, 0.35), facing, attack_step)
	if heavy and game.state.has_relic("oxe"):
		game.spawn_wave(global_position + Vector3(facing * 0.8, 0.0, 0.0), facing, int(18 * dmg_mult))
	if hit_any:
		game.hitstop(0.09 if heavy else 0.05)
		game.shake = maxf(game.shake, 0.45 if heavy else 0.25)


# ---------------------------------------------------------------- Especial

func add_special(amount: float) -> void:
	if dead:
		return
	special = minf(SPECIAL_MAX, special + amount * float(game.state.special_rate))
	if special >= SPECIAL_MAX and not special_ready_shown:
		special_ready_shown = true
		Som.play("special_ready")
		game.hud.toast("ESPECIAL PRONTO! Aperte Q: %s" % hero["special"])
		Fx.burst(game.level_root, global_position + Vector3(0, 1.0, 0.3), hero_color, 30, 4.0, 0.6)


func _do_special() -> void:
	special = 0.0
	special_ready_shown = false
	special_anim_t = SPECIAL_ANIM
	Som.play("special")
	iframes = maxf(iframes, 0.6)
	attack_step = -1
	game.hud.banner(String(hero["special"]).to_upper(), "")
	match special_kit:
		"xango":
			game.special_quake(self)
		"iansa":
			game.special_wind(self)
		"oxala":
			game.special_light(self)
		"ogum":
			charge_t = 0.42
			charge_hit = []
			iframes = 0.6
			game.shake = maxf(game.shake, 0.5)
			Fx.flash_light(game.level_root, global_position + Vector3(0, 1, 1), hero_color, 6.0, 6.0, 0.4)
		_:
			game.special_storm(self)


## Ogum avança como uma lança: atravessa e acerta cada vilão uma vez.
func _update_charge(delta: float) -> void:
	charge_t -= delta
	velocity = Vector3(facing * 26.0, 0.0, 0.0)
	afterimage_t -= delta
	if afterimage_t <= 0.0:
		afterimage_t = 0.02
		_afterimage()
	move_and_slide()
	position.z = 0.0
	var c := center()
	for e in game.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e in charge_hit:
			continue
		var ec: Vector2 = e.center()
		if absf(ec.x - c.x) < e.half.x + 0.8 and absf(ec.y - c.y) < e.half.y + 1.0:
			charge_hit.append(e)
			e.take_hit(int(55 * dmg_mult), float(facing), true, randf() < 0.3)
			game.hitstop(0.05)
			game.shake = maxf(game.shake, 0.5)
	_animate(delta)


## stun_time: quanto tempo o herói fica atordoado sem agir (o Guardião atordoa por ~1 s).
func take_damage(amount: int, from_x: float, source = null, parryable := true, stun_time := 0.25) -> void:
	if dead or game.game_over:
		return
	if parryable and parry_t > 0.0:
		parry_success(source, from_x)
		return
	if iframes > 0.0:
		return
	if aegis > 0:
		# Bênção de Atena: o escudo estoura e anula o golpe
		aegis -= 1
		iframes = 0.8
		Som.play("parry", -2.0, 0.0, 0.8)
		Fx.burst(game.level_root, global_position + Vector3(0, 1.0, 0.4), Color("#9fc4ff"), 40, 5.0, 0.5)
		Fx.flash_light(game.level_root, global_position + Vector3(0, 1.0, 1.0), Color("#9fc4ff"), 6.0, 5.0, 0.3)
		Fx.damage_number(game.level_root, global_position + Vector3(0, 2.3, 0.6), "BÊNÇÃO DE ATENA!", Color("#cfe0ff"), true)
		return
	_drop_hook()
	game.on_player_hurt()
	since_hurt = 0.0
	Som.play("hurt")
	if passive_kit == "ogum":
		amount = maxi(1, int(round(amount * 0.75)))     # Pele de Ferro
	hp = maxi(0, hp - amount)
	iframes = 0.9
	hurt_t = 0.9
	stagger_t = stun_time
	if stun_time > 0.5:
		dizzy_t = stun_time
		Fx.damage_number(game.level_root, global_position + Vector3(0, 2.3, 0.6), "ATORDOADO", Color("#ffe36b"), false)
	attack_step = -1
	dash_t = 0.0
	var dir := signf(global_position.x - from_x)
	if dir == 0.0:
		dir = -facing
	velocity = Vector3(dir * 8.0, 6.5, 0.0) if passive_kit != "ogum" else Vector3(dir * 2.5, 2.0, 0.0)
	Fx.damage_number(game.level_root, global_position + Vector3(0, 1.9, 0.6), str(amount), Color("#ff5a5a"), true)
	Fx.burst(game.level_root, global_position + Vector3(0, 0.8, 0.3), Color("#ff5a5a"), 14, 4.0, 0.4)
	game.shake = maxf(game.shake, 0.6)
	game.hitstop(0.09)
	if hp <= 0:
		dead = true
		explode()
		game.on_player_died()


## Morte: o herói explode nos pixels do próprio sprite.
func explode() -> void:
	Som.play("player_die")
	Fx.pixel_explode(game.level_root, sprite, facing < 0)
	Fx.flash_light(game.level_root, global_position + Vector3(0, 1.0, 1.0), hero_color, 6.0, 6.0, 0.4)
	pivot.visible = false
	velocity = Vector3.ZERO


## Caiu no abismo: perde uma VIDA (no treino, não) e volta para a última borda segura,
## sem perder o progresso da fase. Sem vidas: fim de jogo.
func _pit_fall() -> void:
	if dead or game.game_over:
		return
	velocity = Vector3.ZERO
	_drop_hook()
	if "--hooklog" in OS.get_cmdline_user_args():
		print("CAIU x=%.1f zona=%s volta=%.1f" % [global_position.x, game.in_hook_zone(global_position.x), safe_pos.x])
	Som.play("fall_pit")
	if not game.on_pit_fall():
		dead = true
		visible = false
		return
	global_position = safe_pos + Vector3(0, 0.3, 0)
	iframes = 1.5
	hurt_t = 1.5
	game.shake = 0.6
	Fx.burst(game.level_root, global_position + Vector3(0, 0.8, 0.3), hero_color, 30, 4.0, 0.5)


func _ground_both_sides() -> bool:
	var space := get_world_3d().direct_space_state
	for dx in [-0.6, 0.6]:
		var from := global_position + Vector3(dx, 0.2, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -0.6, 0), 1)
		if space.intersect_ray(q).is_empty():
			return false
	return true


func _afterimage() -> void:
	var s := Sprite3D.new()
	s.texture = sprite.texture
	s.pixel_size = sprite.pixel_size
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.flip_h = sprite.flip_h
	s.shaded = false
	s.transparent = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.modulate = Color(0.35, 1.0, 1.0, 0.55)
	game.level_root.add_child(s)
	s.global_position = sprite.global_position + Vector3(0, 0, -0.05)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, 0.22)
	tw.tween_callback(s.queue_free)


## Animação: quadros das artes do jogo + balanço, estica-e-achata e inclinação.
func _animate(delta: float) -> void:
	sprite.flip_h = facing < 0
	squash = squash.lerp(Vector2.ZERO, clampf(12.0 * delta, 0.0, 1.0))
	var sx := 1.0
	var sy := 1.0
	var lean := 0.0
	var tex: Texture2D
	var k_sp := 1.0 - special_anim_t / SPECIAL_ANIM
	if dead:
		return
	elif grabbed_by != null or tossed_t > 0.0:
		tex = anim_hurt[int(anim_t * 8.0) % 2] if not anim_hurt.is_empty() else anim_jump[2]
		lean = sin(anim_t * 16.0) * 0.2 if grabbed_by != null else -facing * 0.6
	elif hook != null:
		if anim_swing.is_empty():
			tex = anim_jump[1] if absf(hook_w) > 1.2 else anim_jump[2]
		else:
			tex = anim_swing[clampi(int(round(3.0 + 3.6 * hook_a * facing / HOOK_MAX)), 0, 6)]
		lean = hook_a
	elif lunge_t > 0.0:
		tex = anim_special[2] if anim_special.size() > 2 else anim_attack[1]
		sx = 1.15
		sy = 0.9
	elif slam:
		tex = anim_slam[1] if not anim_slam.is_empty() else anim_jump[3]
		sy = 1.12
		sx = 0.9
	elif slam_pose_t > 0.0:
		if not anim_slam.is_empty():
			tex = anim_slam[2] if slam_pose_t > 0.12 else anim_slam[3]
		else:
			tex = anim_attack[1]
			sy = 0.8
	elif parry_pose_t > 0.0 or parry_t > 0.0:
		if not anim_parry.is_empty():
			tex = anim_parry[1] if parry_pose_t > 0.15 else (anim_parry[2] if parry_pose_t > 0.0 else anim_parry[0])
		else:
			tex = anim_attack[0]
	elif attack_step >= 0 and low_attack:
		var kl: float = attack_t / float(ATTACK_TIME[0])
		if not anim_low.is_empty():
			tex = anim_low[clampi(int(kl * 4.0), 0, 3)]
		else:
			tex = anim_attack[0] if kl < 0.3 else anim_attack[1]
			sy = 0.62
			sx = 1.1
	elif crouching:
		if not anim_crouch.is_empty():
			tex = anim_crouch[1 + int(anim_t * 3.0) % 2]
		else:
			tex = anim_idle[0]
			sy = 0.6
			sx = 1.12
	elif charge_t > 0.0:
		tex = anim_special[2] if anim_special.size() > 2 else anim_attack[1]
		sx = 1.1
		sy = 0.92
	elif special_anim_t > 0.0:
		tex = anim_special[clampi(int(k_sp * anim_special.size()), 0, anim_special.size() - 1)]
	elif dash_t > 0.0:
		var ride: Array = anim_cloud if dash_air and not anim_cloud.is_empty() else anim_ride
		if not ride.is_empty():
			tex = ride[int(anim_t * 18.0) % ride.size()]
		else:
			tex = anim_dash[int(anim_t * 16.0) % 2] if not anim_dash.is_empty() else anim_run[1]
			sx = 1.12
			sy = 0.9
	elif stagger_t > 0.0 and not anim_hurt.is_empty():
		tex = anim_hurt[0] if stagger_t > 0.12 else anim_hurt[1]
	elif throw_t > 0.0:
		tex = anim_attack[2] if throw_t > 0.13 else anim_attack[3]
	elif attack_step >= 0:
		var k: float = attack_t / float(ATTACK_TIME[attack_step])
		var own: Array = anim_hits[attack_step] if not low_attack else []
		if not own.is_empty():
			# preparo → golpe (o acerto cai aqui) → continuação → volta à postura
			tex = own[0 if k < 0.18 else (1 if k < 0.5 else (2 if k < 0.75 else 3))]
		elif attack_step == 2 and not anim_finisher.is_empty():
			tex = anim_finisher[clampi(int(k * 4.0), 0, 3)]
		else:
			tex = anim_attack[0] if k < 0.3 else anim_attack[1]
		lean = -facing * 0.12 * (1.0 - k)
	elif gliding and not anim_cloud.is_empty():
		tex = anim_cloud[int(anim_t * 8.0) % anim_cloud.size()]
	elif not is_on_floor():
		if velocity.y > 5.0:
			tex = anim_jump[1]
		elif velocity.y > -4.0:
			tex = anim_jump[2]
		else:
			tex = anim_jump[3]
		sy = 1.0 + clampf(velocity.y * 0.006, -0.08, 0.08)
		sx = 2.0 - sy
	elif absf(velocity.x) > 0.6:
		# Começando a andar (ou alavanca pela metade): passo de caminhada; depois, corrida.
		if absf(velocity.x) < run_speed * 0.65 and not anim_walk.is_empty():
			tex = anim_walk[int(anim_t * 9.0) % 4]
		else:
			tex = anim_run[int(anim_t * 12.0) % 4]
			lean = -facing * 0.04
	else:
		tex = anim_idle[int(anim_t * 6.0) % 4]
	sprite.texture = tex
	sprite.position.y = tex.get_height() * 0.5 * Art.PX   # quadros grandes (golpe final, especial) mantêm os pés no chão
	pivot.scale = Vector3(sx + squash.x, sy + squash.y, 1.0)
	pivot.rotation.z = lerpf(pivot.rotation.z, lean, clampf(15.0 * delta, 0.0, 1.0))
	if hook != null:
		pivot.rotation.z = hook_a          # as mãos ficam coladas no raio
	sprite.visible = not (hurt_t > 0.0 and int(anim_t * 24.0) % 2 == 0) or dead



# ---------------------------------------------------------------- Parry e relíquias

## Aparou! Sem dano; quem atacou fica atordoado (o jogo cuida dos pontos e efeitos).
func parry_success(source, from_x: float) -> void:
	parry_t = 0.0
	parry_cd = 0.0          # aparar em sequência é permitido
	parry_pose_t = 0.3
	Som.play("parry")
	iframes = maxf(iframes, 0.35)
	if absf(from_x - global_position.x) > 0.05:
		facing = 1 if from_x > global_position.x else -1
	game.on_parry(self, source)


func _start_slam() -> void:
	slam = true
	attack_step = -1
	iframes = maxf(iframes, 0.6)
	squash = Vector2(-0.15, 0.2)


func _slam_land() -> void:
	slam = false
	slam_pose_t = 0.35
	Som.play("hit_heavy")
	iframes = maxf(iframes, 0.2)
	game.slam_impact(global_position, int(24 * dmg_mult))


func _start_lunge() -> void:
	dash_t = 0.0
	since_dash = 9.0
	lunge_t = 0.24
	lunge_hit = []
	iframes = maxf(iframes, 0.3)
	attack_step = -1
	Fx.flash_light(game.level_root, global_position + Vector3(0, 1, 1), Color("#7fd6a0"), 4.0, 5.0, 0.2)


func _update_lunge(delta: float) -> void:
	lunge_t -= delta
	velocity = Vector3(facing * 17.0, 0.0, 0.0)
	move_and_slide()
	position.z = 0.0
	afterimage_t -= delta
	if afterimage_t <= 0.0:
		afterimage_t = 0.03
		_afterimage()
	var c := center()
	for e in game.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e in lunge_hit:
			continue
		var ec: Vector2 = e.center()
		if absf(ec.x - (c.x + facing * 0.7)) < 1.0 + e.half.x and absf(ec.y - c.y) < 0.8 + e.half.y:
			lunge_hit.append(e)
			e.take_hit(int(20 * dmg_mult), float(facing), true, randf() < 0.25)
			add_special(3.0)
			game.hitstop(0.04)
	if lunge_t <= 0.0:
		game.spawn_slash(global_position + Vector3(facing * 0.6, 0.8, 0.35), facing, 2, Color("#7fd6a0"), 1.1)
	_animate(delta)


func _dash_cut() -> void:
	var c := center()
	for e in game.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e in dash_hit:
			continue
		var ec: Vector2 = e.center()
		if absf(ec.x - c.x) < 0.9 + e.half.x and absf(ec.y - c.y) < 0.8 + e.half.y:
			dash_hit.append(e)
			e.take_hit(int(10 * dmg_mult), float(facing), false, false)
			game.spawn_slash(Vector3(ec.x, ec.y, 0.35), facing, 1, Color("#ffc07a"), 0.9)


## Bebe uma ânfora de néctar (loja do Oráculo): cura 50% da vida máxima.
func _drink() -> void:
	if game.state.potions <= 0:
		game.hud.toast("Sem ânforas de néctar. Compre na loja do Oráculo (L no mapa).")
		return
	if hp >= max_hp:
		game.hud.toast("Vida cheia: guarde o néctar.")
		return
	game.state.potions -= 1
	game.state.save_game()
	var amount := int(max_hp * 0.5)
	hp = mini(max_hp, hp + amount)
	Som.play("heal")
	Fx.burst(game.level_root, global_position + Vector3(0, 1.0, 0.4), Color("#f4b537"), 30, 3.5, 0.6)
	Fx.flash_light(game.level_root, global_position + Vector3(0, 1.0, 1.0), Color("#ffd36b"), 5.0, 5.0, 0.4)
	Fx.damage_number(game.level_root, global_position + Vector3(0, 2.2, 0.6), "+%d" % amount, Color("#7dffa8"), true)
	if "--autoplay" in OS.get_cmdline_user_args():
		print("NECTAR bebido, vida ", hp)


# ---------------------------------------------------------------- Ganchos

func _grab_hook(h: Node3D) -> void:
	hook = h
	safe_t = 0.0                # o primeiro chão firme depois dos ganchos já vira ponto de volta
	jump_buf = 0.0
	attack_step = -1
	low_attack = false
	dash_t = 0.0
	air_dash_used = false
	air_dashes = 0
	double_used = false
	gliding = false
	var to := global_position - h.position
	hook_len = clampf(to.length(), 2.2, 4.8)
	hook_a = clampf(atan2(to.x, -to.y), -HOOK_MAX, HOOK_MAX)
	# aproveita o embalo do pulo; no mínimo um empurrão para a frente
	hook_w = clampf((velocity.x * cos(hook_a) + velocity.y * sin(hook_a)) / hook_len, -3.2, 3.2)
	if absf(hook_w) < 1.2:
		hook_w = facing * 1.2
	Som.play("bolt", -8.0, 0.05, 1.5)
	Fx.burst(game.level_root, h.position + Vector3(0, 0, 0.2), fx_color, 16, 3.5, 0.35)
	if hook_rope == null and not anim_hookbolt.is_empty():
		hook_rope = Art.sprite(anim_hookbolt[0], 1.0, false)
		hook_rope.modulate = Color(1.6, 1.6, 1.6)
		game.level_root.add_child(hook_rope)
	elif hook_rope == null:
		hook_rope = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 1.0, 0.03)
		hook_rope.mesh = bm
		hook_rope.material_override = Fx.glow_mat(fx_color.lightened(0.3), 3.0)
		hook_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		game.level_root.add_child(hook_rope)
	hook_rope.visible = true
	if "--hooklog" in OS.get_cmdline_user_args():
		print("GANCHO prendeu x=%.1f frame=%d" % [h.position.x, Engine.get_frames_drawn()])


func _swing(delta: float, input_x: float) -> void:
	hook_len = move_toward(hook_len, HOOK_LEN, 5.0 * delta)
	hook_w += (-HOOK_G / hook_len * sin(hook_a) + input_x * 5.0) * delta
	hook_w = clampf(hook_w * (1.0 - 0.25 * delta), -3.4, 3.4)
	hook_a += hook_w * delta
	if absf(hook_a) > HOOK_MAX:
		hook_a = signf(hook_a) * HOOK_MAX
		hook_w = 0.0
	if absf(hook_w) > 0.6:
		facing = 1 if hook_w > 0.0 else -1
	var goal := hook.position + Vector3(sin(hook_a), -cos(hook_a), 0.0) * hook_len
	velocity = (goal - global_position) / delta
	velocity = velocity.limit_length(30.0)
	velocity.z = 0.0
	move_and_slide()
	position.z = 0.0
	if is_on_wall():
		var to := global_position - hook.position
		hook_a = clampf(atan2(to.x, -to.y), -HOOK_MAX, HOOK_MAX)
		hook_w *= -0.4
	var hand := global_position + Vector3(-sin(hook_a), cos(hook_a), 0.0) * (1.5 if anim_swing.is_empty() else SWING_HAND)
	var rope := hook.position - hand
	hook_rope.position = (hand + hook.position) * 0.5 + Vector3(0, 0, 0.1)
	hook_rope.rotation.z = atan2(-rope.x, rope.y)
	if anim_hookbolt.is_empty():
		hook_rope.scale.y = maxf(0.05, rope.length())
	else:
		var bolt: Texture2D = anim_hookbolt[int(anim_t * 14.0) % anim_hookbolt.size()]
		hook_rope.texture = bolt
		hook_rope.flip_h = int(anim_t * 7.0) % 2 == 0
		hook_rope.scale.y = maxf(0.05, (rope.length() + 0.25) / (bolt.get_height() * Art.PX))
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact"):
		var dir := signf(input_x) if absf(input_x) > 0.1 else signf(hook_w)
		var tang := hook_w * hook_len
		velocity = Vector3(dir * clampf(tang * cos(hook_a) * dir, run_speed * 1.1, 10.5), 14.0 + minf(2.0, maxf(0.0, tang * sin(hook_a)) * 0.35), 0.0)
		facing = 1 if dir > 0.0 else -1
		jump_buf = 0.0
		Som.play("jump", -4.0, 0.06, 1.15)
		squash = Vector2(-0.2, 0.25)
		_drop_hook()
	elif Input.is_action_just_pressed("move_down") or is_on_floor():
		velocity = Vector3.ZERO
		_drop_hook()
	_animate(delta)


func _drop_hook() -> void:
	if hook == null:
		return
	if "--hooklog" in OS.get_cmdline_user_args():
		print("GANCHO soltou a=%.2f w=%.2f v=%s pos=%s" % [hook_a, hook_w, velocity, global_position])
	last_hook = hook
	hook_lock = 0.6
	hook = null
	if hook_rope != null:
		hook_rope.visible = false


# ---------------------------------------------------------------- Agarrado pelo tentáculo

func grab(by) -> void:
	_drop_hook()
	grabbed_by = by
	velocity = Vector3.ZERO
	attack_step = -1
	dash_t = 0.0
	charge_t = 0.0
	lunge_t = 0.0
	slam = false
	gliding = false
	hurt_t = 0.0


func _held(delta: float) -> void:
	iframes = maxf(iframes, 0.2)          # enquanto preso, só o aperto machuca
	velocity = Vector3.ZERO
	if tossed_t > 0.0:
		tossed_t -= delta
		var k := clampf(1.0 - tossed_t / TOSS_TIME, 0.0, 1.0)
		global_position = throw_a.lerp(throw_b, k) + Vector3(0, sin(k * PI) * 1.6, 0)
		if tossed_t <= 0.0:
			safe_pos = throw_b
			iframes = 1.2
			hurt_t = 1.0
			stagger_t = 0.1
			Fx.dust(game.level_root, global_position + Vector3(0, 0.06, 0.3), 16, 4.0, Color("#d9c7a0"), 0.2)
			Som.play("land", -3.0)
		_animate(delta)
		return
	if not is_instance_valid(grabbed_by) or grabbed_by.dead:
		grabbed_by = null
		return
	for a in ["attack", "jump", "dash"]:
		if Input.is_action_just_pressed(a):
			grabbed_by.struggle()
			squash = Vector2(0.15, -0.12)
	if grabbed_by != null:
		global_position = global_position.lerp(grabbed_by.grip() - Vector3(0, 0.8, 0), clampf(16.0 * delta, 0.0, 1.0))
	_animate(delta)


## Aperto: tira saúde sem soltar nem empurrar.
func squeeze(amount: int) -> void:
	if dead or game.game_over:
		return
	if passive_kit == "ogum":
		amount = maxi(1, int(round(amount * 0.75)))
	hp = maxi(0, hp - amount)
	since_hurt = 0.0
	squash = Vector2(-0.2, 0.15)
	Som.play("hurt", -3.0)
	Fx.damage_number(game.level_root, global_position + Vector3(0, 1.9, 0.6), str(amount), Color("#ff5a5a"), false)
	Fx.burst(game.level_root, global_position + Vector3(0, 0.8, 0.4), Color("#9b7bff"), 12, 3.0, 0.35)
	game.shake = maxf(game.shake, 0.4)
	if hp <= 0:
		dead = true
		grabbed_by = null
		explode()
		game.on_player_died()


## Solto: voa em arco até a beirada `to`.
func throw_to(to: Vector3) -> void:
	grabbed_by = null
	throw_a = global_position
	throw_b = to + Vector3(0, 0.05, 0)
	tossed_t = TOSS_TIME
	facing = 1 if to.x > global_position.x else -1
	Som.play("jump", -4.0, 0.05, 0.8)
