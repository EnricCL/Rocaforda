extends CharacterBody2D


const SPEED = 200.0
const JUMP_VELOCITY = -400.0
var direccio_mirada = 1 # 1 per la dreta, -1 per a l'esquerra
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var pot_teletransportar = true
var esta_atacant = false
var esta_teletransportant = false
var esta_danyat = false

signal salut_canviada(salut_actual: int, salut_maxima: int) # Avisa el HUD quan canvia la salut
@export var salut_maxima: int = 3 # Vida màxima inicial del jugador
@export var temps_invulnerable: float = 0.8 # Segons de marge després d'un cop
@export var game_over_scene_path: String = "res://escenes/game_over_screen.tscn"
var _mort_activada: bool = false

var salut_actual: int # Punts de vida actuals del jugador
var invulnerable: bool = false # Evita treure tota la vida en un sol contacte

@onready var attack_area = $AttackArea
@onready var attack_shape = $"AttackArea/CollisionShape2D"
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var _ultim_so_espasa_ms: int = 0
const COOLDOWN_SO_ESPASA_MS: int = 500 # 500 ms = 1/2 segon

func _ready():
	#La hitbox de l'espasa comença desactivada
	if attack_shape:
		attack_shape.disabled = true
	#Amagar sprite antic
	if has_node("Sprite2D"):
		$Sprite2D.visible = false
	# Iniciar salut a 3/3 i notificar el HUD
	salut_actual = salut_maxima
	salut_canviada.emit(salut_actual, salut_maxima)

func _physics_process(delta):
	# 1. Aplicar la gravetat si no estàs al terra
	if not is_on_floor():
		velocity.y += gravity * delta

	# 2. Control de salt
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		
		# So del salt
		if has_node("SoSalt"):
			$SoSalt.play()

	# 3. Moviment horitzontal esquerra/dreta
	var direction = Input.get_axis("ui_left", "ui_right")
	if direction:
		velocity.x = direction * SPEED
		# Actualitzar cap a on mira el personatge
		direccio_mirada = direction
		# Gira el sprite automàticament (true a l'esquerra, false a la dreta)
		#$Sprite2D.flip_h = (direction < 0)
		# Orienta l'àrea d'atac a l'esquerra o dreta segons on mira el jugador
		if direction < 0:
			attack_area.scale.x = -1
		else:
			attack_area.scale.x = 1
		
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()

	# 4. Atac amb l'espasa (Tecla J)
	if Input.is_key_pressed(KEY_J) and not esta_atacant:
		atacar()

	# 5. Mecànica Teletransport (a la torxa en prémer la tecla 'E')
	if Input.is_key_pressed(KEY_E):
		if pot_teletransportar:
			pot_teletransportar = false #Bloquegem fins que deixi anar la tecla
			
			#var torxes = get_tree().get_nodes_in_group("punts_llum")
			var torxes = get_tree().get_nodes_in_group("torxes")
			var millor_torxa = null
			var menor_distancia = 99999.0
		
			for torxa in torxes:
				
				if torxa.get("en_pantalla") != true:
					continue
				
				# Calculem la direcció relativa respecte al jugador
				var desplaçament_x = torxa.global_position.x - global_position.x
			
				# Comprovem si la torxa està a la mateixa direcció on mira el cavaller
				# (Si mira a la dreta, desplaçament_x > 0; si mira a l'esquerra, desplaçament_x < 0)
				if (direccio_mirada > 0 and desplaçament_x >0) or (direccio_mirada < 0 and desplaçament_x < 0):
					var distancia = global_position.distance_to(torxa.global_position)
					if distancia < menor_distancia:
						menor_distancia = distancia
						millor_torxa = torxa
			
			# Si trobem una torxa en la direcció de la mirada, hi saltem
			if millor_torxa != null:
				global_position = millor_torxa.global_position
				# Resetegem la velocitat de caiguda
				velocity.y = 0
				velocity.x = 0
				# So de la teleportació
				if has_node("SoTeleport"):
					$SoTeleport.play()
				_activar_animacio_tp()
	else:
		# Quan el jugador deixa anar la tecla E, tornem a permetre el teletransport
		pot_teletransportar = true
		
# 6. Actualitzar animació segons l'estat actual
	actualitzar_animacio(velocity.x, is_on_floor(), esta_atacant, esta_teletransportant, esta_danyat)

# Funció d'atacar amb arma d'espasa
func atacar():
	esta_atacant = true
	attack_shape.disabled = false #Activem la col·lisió de l'espasa
	
	# Efecte de so
	_reproduir_so_espasa()
	
	# Parpalleig de color ràpid per indicar visualment el cop
	#$Sprite2D.modulate = Color.CYAN
	anim.modulate = Color(1.0, 1.0, 0.7)
	await get_tree().create_timer(0.15).timeout
	#$Sprite2D.modulate = Color.WHITE
	anim.modulate = Color.WHITE
	
	attack_shape.disabled = true #Desactivem la col·lisió de l'espasa
	esta_atacant = false
	
#func actualitzar_animacio(velocitat_x: float, en_terra: bool, atacant: bool, fent_tp: bool, danyat: bool) -> void:
	#if velocitat_x < -1.0:
	#	anim.flip_h = true
	#elif velocitat_x  > 1.0:
	#	anim.flip_h = false
	
func _activar_animacio_tp():
	esta_teletransportant = true
	await get_tree().create_timer(0.18).timeout
	esta_teletransportant = false

#func rebre_mal():
	#if esta_danyat:
	#	return
	#esta_danyat = true
	#anim.modulate = Color(1.0, 0.4, 0.4)
	#await get_tree().create_timer(0.25).timeout
	#anim.modulate = Color.WHITE
	#esta_danyat = false*#

	
func actualitzar_animacio(velocitat_x: float, en_terra: bool, atacant: bool, fent_tp: bool, danyat: bool) -> void:
	if direccio_mirada < 0:
		anim.flip_h = true
	elif direccio_mirada > 0:
		anim.flip_h = false
		
	
	
	if danyat: 
		_reprodueix_si_cal("hurt")
	elif fent_tp:
		_reprodueix_si_cal("teleport")
	elif atacant:
		_reprodueix_si_cal("attack")
	elif not en_terra:
		_reprodueix_si_cal("jump")
	elif abs(velocitat_x) > 1.0:
		_reprodueix_si_cal("run")
	else:
		_reprodueix_si_cal("idle")

func _reprodueix_si_cal(nom: String) -> void:
	if anim.animation != nom or not anim.is_playing():
		anim.play(nom)

func _on_attack_area_area_entered(area: Area2D) -> void:
	
	# Comprovar que l'area tocada sigui la Hurtbox d'un enemic i que el pare tingui funció take_damage
	if area.name == "Hurtbox" and area.get_parent().has_method("take_damage"):
		area.get_parent().take_damage(1, global_position.x) # Treu 1 punt de vida i li passa posició X del jugador per al retrocés

# Cridar des de l'enemic quan la seva Hitbox detecta el jugador
func take_damage(amount: int) -> void:
	
	# Si està invulnerable, ja rep mal o no queda vida, no fa res
	if invulnerable or esta_danyat or salut_actual <= 0:
		return
	
	#So de rebre mal
	if has_node("SoRebreMal"):
		$SoRebreMal.play()
	
	# Restar dany sense baixar de 0
	salut_actual = max(salut_actual - amount, 0)
	# Actualitzar el marcador del HUD
	salut_canviada.emit(salut_actual, salut_maxima)
	
	# Si arriba a 0, mor el jugador
	if salut_actual <= 0:
		_morir()
		return
	
	# Activar invulnerabilitat temporal i disparar efecte de mal
	invulnerable = true
	rebre_mal()
	await get_tree().create_timer(temps_invulnerable).timeout
	invulnerable = false
	
func rebre_mal() -> void:
	if esta_danyat:
		return
	esta_danyat = true
	anim.modulate = Color(1.0, 0.4, 0.4)
	await get_tree().create_timer(0.25).timeout
	anim.modulate = Color.WHITE
	esta_danyat = false
	
func _morir() -> void:
	if _mort_activada:
		return
	_mort_activada = true
	print("El cavaller ha perdut tota la salut")
	get_tree().call_deferred("change_scene_to_file", game_over_scene_path)
	
	
func obtenir_torxes_visibles() -> Array:
	var visibles := []
	for t in get_tree().get_nodes_in_group("torxes"):
		if t.get("en_pantalla") == true:
			visibles.append(t)
	return visibles

func _reproduir_so_espasa() -> void:
	var ara_ms := Time.get_ticks_msec()
	if ara_ms - _ultim_so_espasa_ms >= COOLDOWN_SO_ESPASA_MS:
		_ultim_so_espasa_ms = ara_ms
		if has_node("SoEspasa") and not $SoEspasa.playing:
			$SoEspasa.play()
