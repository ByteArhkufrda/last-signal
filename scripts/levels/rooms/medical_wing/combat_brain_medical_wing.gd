extends RefCounted
## Last Signal — standalone medical_wing copy of shared adaptive combat brain (2026-12-13).
##
## Every enemy robot shares ONE brain: what one robot learns about the
## player's fighting style, all of them know (they are networked ship
## robots). The brain only OBSERVES shots and player movement and turns
## them into statistics; the robots turn the statistics into dodges.
##
## Learned statistics (all exponential moving averages):
## - fire cadence: mean interval between shots + its variance. A
##   rhythmic player (low variance) becomes predictable: robots start
##   dodging BEFORE the expected shot instead of reacting after it.
## - aim lead: how far ahead of a moving robot the player aims, as a
##   factor of robot velocity. Direct aimers get perpendicular
##   sidesteps; target-leaders get fake-outs (stop / reverse).
## - preferred range: the distance the player likes to fight at.
##   Robots counter it (close in on snipers, keep away from rushers).
## - strafe bias: which way the player strafes while fighting.
##   Robots cut toward that side and dodge across it.
## - accuracy: hit rate. Accurate players make robots dodge earlier
##   and more often.
##
## adaptation_level() grows 0 -> 1 with observations; early robots are
## clumsy (slow reaction, rare dodges), adapted robots are not.

var shots_observed: int = 0
var hits_observed: int = 0
var cadence_mean: float = 0.0
var cadence_var: float = 1.0
var lead_factor: float = 0.0
var preferred_range: float = 260.0
var strafe_bias: float = 0.0
var last_shot_time: float = -100.0

const EMA := 0.18


## Record one player shot. aim_point is where the player aimed,
## target_pos/target_vel describe the robot closest to the aim line
## (the intended victim), player_pos/player_vel the shooter.
func observe_shot(now: float, aim_point: Vector2, target_pos: Vector2,
		target_vel: Vector2, player_pos: Vector2, player_vel: Vector2,
		hit: bool) -> void:
	# Bolts resolve out of order; only forward time teaches cadence.
	if last_shot_time > -50.0 and now > last_shot_time:
		var interval := now - last_shot_time
		if interval > 0.05 and interval < 4.0 and not (cadence_mean > 0.0 and interval > cadence_mean * 1.8):
			if shots_observed <= 1:
				cadence_mean = interval
				cadence_var = 0.05
			else:
				var diff := interval - cadence_mean
				cadence_mean += EMA * diff
				cadence_var = lerpf(cadence_var, diff * diff, EMA)
	last_shot_time = maxf(last_shot_time, now)
	shots_observed += 1
	if hit:
		hits_observed += 1
	# Aim lead: project (aim - target) onto target velocity direction,
	# normalised by speed, so 0 = aiming at the robot, ~0.3 = leading
	# it by 0.3 s of travel.
	var speed := target_vel.length()
	if speed > 30.0:
		var lead := (aim_point - target_pos).dot(target_vel.normalized()) / speed
		lead_factor = lerpf(lead_factor, clampf(lead, -0.5, 1.0), EMA)
	preferred_range = lerpf(preferred_range,
		player_pos.distance_to(target_pos), EMA)
	# Strafe bias: sideways component of player velocity relative to
	# the line to the target, -1..1 (sign = orbit direction).
	var to_target := (target_pos - player_pos).normalized()
	var side := Vector2(-to_target.y, to_target.x)
	strafe_bias = lerpf(strafe_bias,
		clampf(player_vel.dot(side) / 200.0, -1.0, 1.0), EMA)


## 0 = knows nothing, 1 = fully adapted (~25 observed shots).
func adaptation_level() -> float:
	return clampf(float(shots_observed) / 25.0, 0.0, 1.0)


## True when the player's cadence is regular enough to predict.
func cadence_predictable() -> bool:
	return shots_observed >= 6 and cadence_mean > 0.15 \
		and sqrt(cadence_var) < cadence_mean * 0.35


## Predicted time of the next shot, or -1 when unpredictable.
func predicted_next_shot() -> float:
	if not cadence_predictable():
		return -1.0
	return last_shot_time + cadence_mean


func accuracy() -> float:
	if shots_observed == 0:
		return 0.0
	return float(hits_observed) / float(shots_observed)


## Reaction delay before a robot starts dodging a fired bolt.
## Clumsy at first, sharp once adapted (and sharper vs accurate aim).
func reaction_delay() -> float:
	var base := lerpf(0.34, 0.06, adaptation_level())
	return base * lerpf(1.15, 0.8, accuracy())


## Probability a robot bothers to dodge a given shot.
func dodge_chance() -> float:
	return lerpf(0.25, 1.0, adaptation_level())


## Seconds between dodges.
func dodge_cooldown() -> float:
	return lerpf(1.6, 0.45, adaptation_level())


## Range robots try to hold: counter the player's preferred range.
func counter_range() -> float:
	if adaptation_level() < 0.2:
		return 210.0
	# Sniper (long preferred) -> rush to 130. Rusher -> keep 250.
	return clampf(380.0 - preferred_range * 0.55, 125.0, 255.0)


## True when the player leads moving targets (aims ahead of them).
func player_leads_targets() -> bool:
	return adaptation_level() > 0.25 and lead_factor > 0.12
