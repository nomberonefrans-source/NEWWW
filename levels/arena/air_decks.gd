class_name AirDecks
extends RefCounted
## From the oxygen register to the empty municipal pool. The high paths
## return to the original floor on both ends to support backtracking.

static func lay(d: Deck) -> void:
	match d.key:
		"L04A":
			d.markers.HOMES = Deck.p(-2, 5, 1.14)
			d.markers.AIRFLOW = Deck.p(2, 5, 1.14)
			d.markers.W3 = Deck.p(0, 9, 1.12)
			d.rings.append(Deck.p(0, 24, 8))
			d.assistance = StaticBody3D.new()
			d.assistance.name = "Extension"
			d.equipment.add_child(d.assistance)
			d._floor(4, 9, -10, 17.5, d.assistance)
			d.deploy(false)
		"L04B":
			d._block(0, 18, 10, 4, 4, &"PILLAR")
			d._target("CASING", Deck.p(0, 15.78, 1.59), d.V.casing_hp)
			for side: int in [-1, 1]:
				d._span(side * 13, 21, 4, 6, 12)
				d._ramp(side * 13, 6, 15, 4, 4)
				d._ramp(side * 13, 33.5, 27, 4, 4)
				d.rings.append(Deck.p(side * 10, 21, 9))
		"L04C":
			for vent: Vector2 in [Vector2(-8, 12), Vector2(7, 19), Vector2(-6, 27)]:
				d._block(vent.x, vent.y, 4, 3, 7, &"VENT")
				var front := vent.y - 3.5
				d._ramp(vent.x, front - 7, front, 4)
			d._span(-12.25, 25, 4, 9.5, 3)
			d._ramp(-14.5, 15.5, 23.5, 4)
			d._ramp(-14.5, 34.5, 26.5, 4)
			d.rings.append(Deck.p(0, 22, 9))
			d.markers.FLOW = Deck.p(0, 35, 1.1)
			d.markers.PHOTO = Deck.p(4, 37.65, 1.76)
			d.markers.Z04 = Deck.p(-16.67, 25, 5.25)
		"L05A":
			d._block(-9.5, 15, 0.8, 2.7, 17, &"GARDEN")
			d.markers.W4 = Deck.p(0, 6, 1.11)
			d.rings.append(Deck.p(5, 19, 7))
		"L05B":
			for side: int in [-1, 1]:
				d._block(side * 8, 17, 5, 5, 5, &"TANK")
				d._ramp(side * 8, 4.5, 14.5, 5, 4)
				d._ramp(side * 8, 29.5, 19.5, 5, 4)
				d._span(side * 12.5, 17, 5, 4, 4)
			d.rings.append(Deck.p(0, 19, 9))
		"L05C":
			d.markers.VALVE_1 = Deck.p(-13, 9, 1.1)
			d.markers.VALVE_2 = Deck.p(13, 18, 1.1)
			d.markers.VALVE_3 = Deck.p(0, 31, 1.1)
			d._block(-10, 24, 1, 4, 2, &"TABLE")
			d.markers.Z05 = Deck.p(-10, 22.87, 0.84)
			d._block(0, 18, 3, 8, 7, &"GLASS")
			d._ramp(0, 7.5, 14.5)
			d._ramp(0, 28.5, 21.5)
			d.rings.append(Deck.p(0, 18, 10))
			d.rings.append(Deck.p(12, 10, 8))
		"L06A":
			for side: int in [-1, 1]:
				d._block(side * 6, 14, 1.2, 3, 4, &"TILE")
				d._block(side * 10.7, 15, 2.4, 2.4, 21, &"LOCKERS")
				d.rings.append(Deck.p(side * 6, 18, 8))
		"L06B":
			for side: int in [-1, 1]:
				d._block(side * 7, 16, 9, 3, 3, &"PILLAR")
				d._span(side * 12, 20, 3, 4, 12)
				d._ramp(side * 12, 6, 14, 3)
				d._ramp(side * 12, 31.5, 26, 3)
			d.rings.append(Deck.p(0, 21, 8))
			d.markers.DIVERT = Deck.p(0, 29, 1.16)
		"L06C":
			pool(d)
			d.markers.R2 = Deck.p(19.65, 33, 4.22)
			d.markers.Z06 = Deck.p(-19.65, 25, 4.24)
			d._block(-17.9, 22.6, 6.5, 1.43, 1.42, &"TILE")
			d._span(-15.4, 22.6, 6.5, 5.4, 1.42)
		"R2":
			_steps(d)

static func pool(d: Deck) -> void:
	for side: int in [-1, 1]:
		d._block(side * 16.5, 21, 3, 7, 30, &"TILE")
		d._ramp(side * 16.5, 0.5, 6, 3, 7)
		d._ramp(side * 16.5, 42, 36, 3, 7)
		d.rings.append(Deck.p(side * 10, 21, 9))

static func _steps(d: Deck) -> void:
	d._block(0, 3, 2, 8, 6, &"TILE")
	d.spawn.position = Deck.p(0, 3, 2)
	d.contacts.assign([Deck.p(-6, 13, 4), Deck.p(6, 23, 5), Deck.p(0, 34, 3)])
	for i in range(2):
		var contact := d.contacts[i]
		d._block(contact.x, -contact.z, contact.y, 5, 5, &"TILE")
	d._block(0, 34, 3, 18, 5, &"TILE")
	d._ramp(0, 41.8, 36.5, 3, 16)
	d.rings.assign([Deck.p(-5, 15, 9), Deck.p(4, 31, 10)])
	d._block(-10.5, 17, 12, 1, 10, &"WALLKICK")
	d._lane(34.5, Deck.p(3, 40, 5), 3, 4.5)
	d.assistance = StaticBody3D.new()
	d.assistance.name = "Steps"
	d.equipment.add_child(d.assistance)
	for step: Vector3 in [Deck.p(-2.5, 8, 2.9), Deck.p(-5, 10.2, 3.5),
			Deck.p(-3, 16.5, 4.3), Deck.p(0, 19, 4.5), Deck.p(3.5, 20.5, 4.8),
			Deck.p(4, 27, 4.5), Deck.p(1.5, 30, 3.8)]:
		d._box(&"STEP", step - Vector3.UP * 0.15, Vector3(3.6, 0.3, 3), Vector3.ZERO, d.assistance)
	d.deploy(false)

# Two copper spillways lead from the shoulders of the tanks to the safe
# inner walkway. Only liquid touching a vessel is moved to its outlet.
static func drain(point: Vector3) -> Vector3:
	var side := signf(point.x)
	if absf(absf(point.x) - 8.0) <= 2.61 and absf(point.z + 17) <= 2.61 and point.y <= 5.2:
		return Deck.p(side * 4, 17, 0.26)
	return point
