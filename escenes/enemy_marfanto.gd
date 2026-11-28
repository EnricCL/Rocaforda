extends CharacterBody2D

# 3 estats possibles: caminar, rebre o morir
enum State { WALK, HURT, DEATH }

@export var speed: float = 45.0 # Velocitat horitzontal en píxels/segon
@export var max_hp: int = 3 # Vida màxima inicial
@export var damage: int = 1 # Mal que rep quan el toca
@export var knockback_force: float = 90.0 # Força d'empenta horitzontal al rebre el cop

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity") # Obtenir gravetat 2D
var current_state: State = State.WALK # Estat començant caminant
var hp: int # Guardar vida actual
var direction: int = 1 # Direcció moviment, 1 a la dreta i 0 a l'esquerra

# Referències: node d'animació, detector vora/terra, detector paret, area fer mal, area rebre atac, forma física del cos
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var floor_ray: RayCast2D = $FloorRayCast
@onready var wall_ray: RayCast2D = $WallRayCast
@onready var hitbox: Area2D = $Hitbox
@onready var hurtbox: Area2D = $Hurtbox
@onready var body_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	
	hp = max_hp # Iniciar vida actual al màxim
	anim.play("walk") # Iniciar animació walk
	anim.animation_finished.connect(_on_animation_finished) # Connectar final d'animació per gestionar HURT i DEATH
	#hitbox.body_entered.connect(_on_hitbox_body_entered) # Connectar hitbox per detectar al jugador

func _physics_process(delta: float) -> void:
	
	# Si mor, atura lògica física i surt de la funció
	if current_state == State.DEATH:
		return	
	
	# Comprovar si no toca a terra
	if not is_on_floor():
		velocity.y += gravity * delta # Aplica acceleració per gravetat (delta, acumulada pel temps)
	
	# Executar lògica segons estat actual
	match current_state:
		State.WALK:
			_process_walk() # Gestionar moviment patrulla i girar en vores o parets
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta) # Frenar progresivament l'empenta del cop fins a 0
	
	# Mou CharacterBody2D amb velocity i resolt col·lisions amb l'entorn
	move_and_slide()
	
func _process_walk() -> void:
	
	# Si no està a terra i detecta paret o no detecta terra davant seu, gira de sentit
	#if is_on_floor() and (wall_ray.is_colliding() or not floor_ray.is_colliding()):
	#	_flip_direction() #Canvia direcció i reorienta sprite i detectors	
	
	# Comprovar si toca una paret real ignorant el jugador o si s'acaba el terra
	var toca_paret := false
	if wall_ray.is_colliding():
		var collider := wall_ray.get_collider()
		if collider and not collider.is_in_group("player"):
			toca_paret = true
	if is_on_floor() and (toca_paret or not floor_ray.is_colliding()):
		_flip_direction() #Canvia direcció i reorienta sprite i detectors
	
	velocity.x = direction * speed # Velocitat horitzontal segons sentit i velocitat base
	
	# Si no està reproduint "walk", l'activa
	if anim.animation != "walk" or not anim.is_playing():
		anim.play("walk")

func _flip_direction() -> void:
	
	direction *= -1 # Invertir signe de direcció (1 a -1 o -1 a 1)
	anim.flip_h = (direction < 0) # Girar horitzontalment sprite si mira a l'esquerra
	floor_ray.position.x = abs(floor_ray.position.x) * direction # Recol·loca detector de terra al costat correcte
	wall_ray.position.x = abs(wall_ray.position.x) * direction # Recol·loca origen detector de paret al costat correcte
	wall_ray.target_position.x = abs(wall_ray.target_position.x) * direction # Orienta abast del raig de paret cap endavant
	
func take_damage(amount: int, attacker_x: float) -> void:
	
	# Evitar rebre més cops mentres és consumit per mort
	if current_state == State.DEATH:
		return # Ignorar dany si està mort
	
	# Restar dany rebut a la vida actual
	hp -= amount  
	var knock_dir: float = sign(global_position.x - attacker_x) # Calcular si l'empenta va a la dreta o esquerra (1, -1)
	if knock_dir == 0: # Si qui ataca està a la mateixa X, evita direcció nul·la
		knock_dir = -direction # Empeny en sentit contrari a la direcció actual de l'enemic
	
	# Comprovar si s'ha acabat la vida
	if hp <= 0:
		_die() # Iniciar seqüència de mort
	else:
		current_state = State.HURT # Passa a estat d'impacte
		velocity.x = knock_dir * knockback_force # Aplicar empenta inicial del cop en eix horitzontal
		anim.play("hurt") # Reproduir animació impacte (flash vermell i retrocés)

func _die() -> void:
	
	current_state = State.DEATH # Marcar estat de mort
	velocity = Vector2.ZERO # Aturar moviments residuals
	hitbox.set_deferred("monitoring", false) # Desactivar detecció de mal al jugador
	hurtbox.set_deferred("monitoring", false) # Evitar rebre més impactes mentre mor
	body_shape.set_deferred("disabled", true) # Desactivar col·lisió mentre mor
	anim.play("death") # Reproduir animació de mort (foc verd fins desaparèixer)

func _on_animation_finished() -> void:
	
	# Si acaba l'animació d'impacte, torna a caminar i si a més mor s'elimina node de l'escena alliberant memòria
	if anim.animation == "hurt" and current_state == State.HURT:
		current_state = State.WALK
		anim.play("walk")
	elif anim.animation == "death":
		queue_free()

func _on_hitbox_body_entered(body: Node2D) -> void:
	print("Hitbox ha tocat:", body.name, " | Grups:", body.get_groups())
	# Sols fa mal mentres camina
	if current_state != State.WALK:
		return
	
	# Comprovar si el cos és el player
	if body.is_in_group("player") and body.has_method("take_damage"):
		#body.rebre_mal() # Crida la funció de rebre mal programat a player
		body.take_damage(damage)
