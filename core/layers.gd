class_name Layers
extends RefCounted

const WORLD := 1 << 0
const HERO := 1 << 1
const MACHINE := 1 << 2
const HURT := 1 << 3
const MECHANISM := 1 << 4
const HOOK := 1 << 5
const TRIGGER := 1 << 6
const HAZARD := 1 << 7
const USE := 1 << 8
const PICKUP := 1 << 9
const HERO_MOVE := WORLD | MACHINE
const PLAYER_SHOT := WORLD | HURT | MECHANISM
