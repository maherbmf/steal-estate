# Guns, health, death, respawn and the four weapons.
extends SimCase

const WHO: Array = ["ching", "oinkers", "vaultie", "sackett"]
## Open ground, well clear of vaults.
const HERE: Vector3 = Vector3(0, 0, 40)


func _duel(shooter: String, gap: float = 6.0) -> void:
	begin(2, [shooter, "oinkers"])
	place(1, HERE)
	place(2, HERE + Vector3(gap, 0, 0))


## One well aimed shot at the target's middle.
func _fire(peer: int = 1, at_peer: int = 2) -> String:
	var origin: Vector3 = p(peer).pos + Vector3.UP * Combat.MUZZLE_UP
	var to: Vector3 = p(at_peer).pos + Vector3.UP * 0.9
	return sim.request(peer, "fire", {"origin": origin, "dir": (to - origin).normalized(), "aim": true,
			"view_age": 0.0})


## Seconds of steady fire until the rival is dead.
func _time_to_kill() -> float:
	var started: float = sim.now
	for tick: int in 1200:
		if Combat.is_dead(p(2)):
			break
		_fire()
		sim.step(DT)
	return sim.now - started


func test_each_character_has_its_own_weapon() -> void:
	var seen: Array = []
	for character: String in WHO:
		var gun: Dictionary = Combat.weapon(character)
		var feel: String = "%s %s %s" % [gun["kind"], gun["interval_s"], gun.get("pellets", 0)]
		check(not seen.has(feel), character + " differs from the others")
		seen.append(feel)


func test_every_weapon_kills_in_a_fair_time() -> void:
	for character: String in WHO:
		_duel(character)
		var seconds: float = _time_to_kill()
		check(Combat.is_dead(p(2)), character + " can kill")
		check(seconds >= 1.5 and seconds <= 4.5, "%s takes %.2f s" % [character, seconds])


func test_rate_ammo_and_reload_are_the_hosts() -> void:
	_duel("ching")
	equal(_fire(), "", "first shot")
	equal(p(1).ammo, 5, "one round gone")
	equal(_fire(), "ignored", "too soon")
	equal(p(1).ammo, 5, "no round spent")
	p(1).ammo = 0
	run(1.0)
	_fire()
	check(p(1).reload_until > sim.now, "an empty gun reloads")
	run(float(Combat.weapon("ching")["reload_s"]) + 0.1)
	equal(p(1).ammo, 6, "full again")


func test_a_forged_origin_and_a_wall_stop_the_shot() -> void:
	_duel("ching")
	var reason: String = sim.request(1, "fire", {"origin": p(2).pos + Vector3.UP, "dir": Vector3.RIGHT})
	equal(reason, "ignored", "origin far from the shooter")
	equal(p(2).health, 100.0, "no harm")
	var box: AABB = sim.layout.solids()[0]
	var middle: Vector3 = box.get_center()
	check(Combat.wall_at(sim, middle - Vector3(box.size.x + 1.0, 0, 0),
			middle + Vector3(box.size.x + 1.0, 0, 0)) < 1.0, "walls block")


func test_lag_compensation_hits_where_the_shooter_saw_them() -> void:
	_duel("ching")
	run(0.25)
	var seen: Vector3 = p(2).pos
	p(2).pos = seen + Vector3(0, 0, 3)
	var origin: Vector3 = p(1).pos + Vector3.UP * Combat.MUZZLE_UP
	sim.request(1, "fire", {"origin": origin, "dir": (seen + Vector3.UP * 0.9 - origin).normalized(),
			"aim": true, "view_age": 0.15})
	check(p(2).health < 100.0, "hit at the old position")


func test_no_damage_inside_or_out_of_ones_own_vault() -> void:
	_duel("ching")
	place(2, sim.vault_of(p(2)))
	place(1, sim.vault_of(p(2)) + Vector3(8, 0, 0))
	_fire()
	equal(p(2).health, 100.0, "safe at home")
	run(1.0)
	place(1, sim.vault_of(p(1)))
	place(2, sim.vault_of(p(1)) + Vector3(5, 0, 0))
	equal(_fire(), "ignored", "no shooting out of the vault")


func test_death_drops_everything_and_respawns_at_the_vault() -> void:
	_duel("ching")
	p(2).carried = 8.0
	sim.deeds["x"] = {}
	sim.deeds.clear()
	var building: String = sim.layout.buildings.keys()[0]
	sim.deeds[building] = {"carrier": 2, "pos": p(2).pos, "return_at": 0.0, "floating": false}
	p(2).action = {"kind": "claim", "end": sim.now + 9.0}
	Combat.damage(sim, p(2), 500.0, 1, "ching")
	check(Combat.is_dead(p(2)), "dead")
	equal(p(2).carried, 0.0, "cash dropped")
	check(not sim.cash.is_empty(), "it lies on the ground")
	equal(Heists.carried_by(sim, 2), "", "deed dropped")
	check(p(2).action.is_empty(), "action cancelled")
	equal(p(1).stats["kills"], 1, "kill counted")
	equal(p(2).stats["deaths"], 1, "death counted")
	equal(_fire(2, 1), "ignored", "the dead do not shoot")
	run(Rules.f(&"combat.respawn_s") + 0.1)
	check(not Combat.is_dead(p(2)), "back")
	equal(p(2).health, 100.0, "full health")
	near(CityLayout.flat_distance(p(2).pos, sim.vault_of(p(2))), 0.0, 0.01, "at the vault")
	place(2, HERE)
	Combat.damage(sim, p(2), 10.0, 1, "ching")
	check(Combat.can_hurt(sim, 1, p(2)) == false, "protected for a moment")


func test_vaultie_shoves_and_sackett_splashes() -> void:
	_duel("vaultie", 3.0)
	sim.events.clear()
	_fire()
	equal(count_events("shoved"), 1, "one shove for one blast")
	_duel("sackett", 8.0)
	var beside: Vector3 = p(2).pos + Vector3(0, 0, 1.6)
	var burst_at: Dictionary = {"owner": 1, "character": "sackett", "pos": beside + Vector3.UP * 0.3,
			"vel": Vector3.DOWN * 30.0, "until": sim.now + 1.0}
	sim.shots[99] = burst_at
	run(0.1)
	check(p(2).health < 100.0 and p(2).health > 55.0, "splash without a direct hit")
	check(sim.shots.is_empty(), "the pouch is gone")


func test_health_comes_back_out_of_the_fight() -> void:
	_duel("ching")
	_fire()
	var hurt: float = p(2).health
	run(Rules.f(&"combat.regen_delay_s") + 1.0)
	check(p(2).health > hurt, "regenerating")


func test_a_trial_dummy_can_be_shot_down() -> void:
	_duel("ching")
	sim.dummy = {"pos": HERE + Vector3(0, 0, 6), "health": 100.0}
	var origin: Vector3 = p(1).pos + Vector3.UP * Combat.MUZZLE_UP
	for shot: int in 4:
		sim.request(1, "fire", {"origin": origin, "aim": true,
				"dir": ((sim.dummy["pos"] as Vector3) + Vector3.UP * 0.9 - origin).normalized()})
		run(0.7)
	equal(sim.dummy["health"], 0.0, "down")
