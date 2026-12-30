extends RefCounted
## The caisson is still inhabited. Keep each swept cable at least a full
## path-width short of both walls. Balconies always have a walking route.

static func lay(d: Deck) -> void:
	match d.key:
		"L07A":
			d.markers.WINDOW = Deck.p(-7.49, 10, 1.41)
			d.markers.Z07 = Deck.p(7.63, 16, 1.14)
			d.markers.W5 = Deck.p(3, 19, 1.11)
			d.markers.TESTIMONY = Deck.p(0, 31, 1.39)
		"L07B":
			d.socket(Deck.p(-6, 15, 1), Deck.p(6, 15, 1))
			d._span(0, 23, 4, 20, 4)
			for s: int in [-1, 1]:
				d._ramp(s * 8, 12, 21, 4, 4)
				d._ramp(s * 8, 34, 25, 4, 4)
				d._span(s * 13, 16, 4, 3, 18)
				d._span(s * 10.76, 23, 4, 1.53, 4)
			d.rings.append(Deck.p(0, 25, 8))
		"L07C":
			d._block(0, 26, 1, 16, 6, &"STAGE")
			d._block(0, 16, 2, 3, 3, &"ROSTRUM")
			d._ramp(0, 9, 14.5, 2)
			d._ramp(0, 33, 29, 1, 9)
			d.markers.ASSEMBLY = Deck.p(0, 28, 2.15)
			for s: int in [-1, 1]:
				d._ramp(5.7 * s, 19, 23, 1, 4)
				d.rings.append(Deck.p(s * 9, 19, 8))
			d.socket(Deck.p(-9, 11, 1), Deck.p(9, 11, 1))
		"L08A":
			d.rings.append(Deck.p(0, 26, 8))
			for s: int in [-1, 1]:
				d._block(s * 7, 19, 3, 3, 4, &"PRESS")
				d._ramp(s * 7, 10, 17)
				d._ramp(s * 7, 28, 21)
		"L08B":
			for s: int in [-1, 1]:
				for depth in [12, 28]:
					d._block(10 * s, depth, 5, 5.74, 5.74, &"BUOY")
					d._span(s * 13.696, depth, 4, 1.683, 4.07)
				d._span(s * 17, 20, 4, 5, 24)
				d._ramp(s * 17, 0.65, 8, 4, 5)
				d._ramp(s * 17, 39.35, 32, 4, 5)
				d.rings.append(Deck.p(s * 13, 20, 10))
				d.markers["RELAY_L" if s < 0 else "RELAY_R"] = Deck.p(s * 17, 20, 5.11)
			d.socket(Deck.p(-6.51, 20, 1), Deck.p(6.51, 20, 1))
			d.markers.Z08 = Deck.p(10, 28, 6.09)
		"L08C":
			d._block(0, 19, 4, 8, 8, &"IGNITION")
			d._ramp(0, 6, 15, 4, 5)
			d._ramp(0, 32, 23, 4, 5)
			d.rings.append(Deck.p(0, 19, 11))
			d.markers.CONNECT = Deck.p(0, 32.74, 1.21)
		"L09A":
			d._span(0, 22, 3, 10, 4)
			for s: int in [-1, 1]:
				d._ramp(s * 3, 13, 20, 3, 4)
				d.rings.append(Deck.p(s * 8, 17, 7))
			d.socket(Deck.p(-7, 14, 1), Deck.p(7, 14, 1))
			d.socket(Deck.p(-7, 8, 1), Deck.p(7, 8, 1))
		"L09B":
			for s: int in [-1, 1]:
				d._block(s * 9, 18, 4, 4, 5, &"CLUTCH")
				d._ramp(s * 9, 6.5, 15.5, 4, 4)
				d._ramp(s * 9, 29.5, 20.5, 4, 4)
				d.rings.append(Deck.p(s * 9, 18, 9))
			d.markers.Z09 = Deck.p(-17.61, 29, 1.084)
			d.markers.PONTOON = Deck.p(0, 34, 1.18)
		"L09C":
			for s: int in [-1, 1]:
				d.rings.append(Deck.p(15 * s, 21, 9))
				for depth in [10, 32]:
					d._block(11 * s, depth, 7, 1.56, 1.56, &"PILLAR")
			for depth in [10, 32]:
				d.socket(Deck.p(-10.151, depth, 1), Deck.p(10.151, depth, 1))
			d.markers.TOKEN = Deck.p(0, 32, 1.154)
