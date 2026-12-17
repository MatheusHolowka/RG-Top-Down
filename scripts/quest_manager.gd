class_name QuestManager
extends Node

signal quests_changed
signal stats_changed(level: int, xp: int, xp_next: int)
signal banner_message(text: String)
signal boss_requested

var level: int = 1
var xp: int = 0
var xp_to_next: int = 100

# Main Story Quest stages:
# 0: Talk to Monge Kenji
# 1: Defeat 5 Ashigaru Zombies beyond the Torii Gate
# 2: Defeat Corrupted Samurai General (Boss)
# 3: Return to Monge Kenji
# 4: Endless Guardian (defense)
var story_stage: int = 0
var ashigaru_kills: int = 0
const ASHIGARU_GOAL := 5
var boss_defeated: bool = false
var total_kills: int = 0

# Side Quest: Relíquias Perdidas
var relics_collected: int = 0
const RELIC_GOAL := 3
var side_completed: bool = false


func get_story_title() -> String:
	match story_stage:
		0: return "O Templo das Cinzas"
		1: return "Horda dos Ashigaru"
		2: return "O Samurai Corrompido"
		3: return "Selo Restaurado"
		_: return "Guardião do Vale"


func get_story_objective() -> String:
	match story_stage:
		0: return "Fale com o Monge Kenji no Santuário [F]"
		1: return "Derrote Zumbis Ashigaru além do Portão Torii (%d/%d)" % [ashigaru_kills, ASHIGARU_GOAL]
		2: return "Derrote o General Samurai Corrompido (0/1)"
		3: return "Retorne ao Monge Kenji no Santuário [F]"
		_: return "Defenda o Santuário das hordas (Abates: %d)" % total_kills


func get_side_title() -> String:
	return "Relíquias Perdidas"


func get_side_objective() -> String:
	if side_completed:
		return "Concluída! (+120 XP & Bênção do Santuário)"
	return "Colete Relíquias Ancestrais no campo (%d/%d) [F]" % [relics_collected, RELIC_GOAL]


func on_npc_interact() -> Dictionary:
	if story_stage == 0:
		story_stage = 1
		quests_changed.emit()
		banner_message.emit("Nova Quest: Horda dos Ashigaru!")
		return {
			"speaker": "Monge Kenji",
			"lines": [
				"Ronin, os mortos se ergueram dos antigos campos de batalha.",
				"Soldados Ashigaru corrompidos cercam o Portão Torii!",
				"Use [M] para invocar sua montaria Kurogane e derrote 5 deles."
			]
		}
	elif story_stage == 1:
		return {
			"speaker": "Monge Kenji",
			"lines": [
				"Restam Ashigaru além do Portão Torii (%d/%d)." % [ashigaru_kills, ASHIGARU_GOAL],
				"Que sua lâmina purifique o vale!"
			]
		}
	elif story_stage == 2:
		return {
			"speaker": "Monge Kenji",
			"lines": [
				"Sinto uma aura maligna imensa... O General Samurai Corrompido chegou!",
				"Derrote-o antes que o selo do templo se rompa!"
			]
		}
	elif story_stage == 3:
		story_stage = 4
		add_xp(150)
		quests_changed.emit()
		banner_message.emit("Quest Concluída: O Templo das Cinzas! (+150 XP)")
		return {
			"speaker": "Monge Kenji",
			"lines": [
				"Você venceu o General e restaurou o Selo Ancestral!",
				"O Santuário agora reconhece você como Guardião do Vale.",
				"Continue protegendo estas terras das hordas infinitas."
			]
		}
	else:
		return {
			"speaker": "Monge Kenji",
			"lines": [
				"A névoa ainda traz novos zumbis samurais ao vale.",
				"Você já purificou %d inimigos. Que os espíritos o guiem!" % total_kills
			]
		}


func register_zombie_kill(is_boss: bool) -> void:
	total_kills += 1
	if is_boss:
		add_xp(120)
		if story_stage == 2:
			boss_defeated = true
			story_stage = 3
			banner_message.emit("General Derrotado! Retorne ao Monge Kenji [F]")
	else:
		add_xp(30)
		if story_stage == 1:
			ashigaru_kills = mini(ashigaru_kills + 1, ASHIGARU_GOAL)
			if ashigaru_kills >= ASHIGARU_GOAL:
				story_stage = 2
				banner_message.emit("O General Samurai Corrompido surgiu no campo!")
				boss_requested.emit()
	quests_changed.emit()


func register_relic_collected() -> void:
	if side_completed:
		return
	relics_collected = mini(relics_collected + 1, RELIC_GOAL)
	add_xp(35)
	if relics_collected >= RELIC_GOAL:
		side_completed = true
		add_xp(120)
		banner_message.emit("Side Quest Concluída: Relíquias Perdidas! (+120 XP)")
	else:
		banner_message.emit("Relíquia Ancestral coletada (%d/%d)" % [relics_collected, RELIC_GOAL])
	quests_changed.emit()


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = int(xp_to_next * 1.45)
		banner_message.emit("Subiu para o Nível %d!" % level)
	stats_changed.emit(level, xp, xp_to_next)
