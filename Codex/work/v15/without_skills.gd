extends "res://tests/journey.gd"

# Preserve the steering rules and the shrine policy. Suppress only manual
# dash/volley inputs. Enemy state and healing decisions may then diverge.
func combat(a,j):
	if a.mode=="boss":
		if a.trap and a.chapter==2:
			return a.pos.direction_to(a.trap.safe) if a.pos.distance_to(a.trap.safe)>9 else Vector2.ZERO
		return a.pos.direction_to(Vector2(224+142*cos(0.049*j),145+70*sin(0.049*j)))
	var target=Vector2(224+187*cos(j*0.036),136+88*sin(j*0.036))
	if j>520 and not a.aim():target=a.atlas.waypoint(a.room,a.pos,a.mobs[0].p)
	return a.pos.direction_to(target)
