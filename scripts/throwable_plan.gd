class_name ThrowablePlan
extends RefCounted
## Where the throwables (the Heels of Achilles and the coins) lie in a run. Pure functions, like LootPlan
## and RoomOrder, so the same seed always lays them out the same way, and the room seed in the menu replays
## it. Only the host calls it; clients get the result inside each room's spawn data, so they never roll.
##
## The rule:
##   1. Every run has HEELS heels and COINS coins (fewer only if there aren't enough spots).
##   2. Indoor spots are each room's ThrowableSpots, plus the LootSpots LootPlan left empty this run.
##      Outdoor spots are the plaza's CoinSpots, by the fountains and the ambrosia cart.
##   3. Heels only go indoors: they're drawn first, from the indoor spots, skipping the rooms that don't take
##      heels (the vault gallery: in P4 and P5's Round 1 sessions a heel beside its two plinths read as part of
##      the plinth puzzle). Coins are drawn from what's left indoors together with the outdoor spots, so a coin
##      may turn up on the plaza.
##   Both draws are our Fisher–Yates on the run's seed (offset, so they don't follow the loot or room draws).
## The gadgets aren't part of this: they always wait in the getaway van (TrojanVan).

const KINDS: Array[String] = [
	"res://scenes/throwable.tscn",  # 0: the Heel of Achilles
	"res://scenes/coin.tscn",       # 1: a coin
]
const HEEL := 0
const COIN := 1
const HEELS := 2
const COINS := 6
const SEED_OFFSET := 7919

## Which marker group an indoor spot belongs to.
const THROWABLE_SPOT := 0
const LOOT_SPOT := 1

## Items appear this far above their marker and settle onto it (the host runs their physics).
const DROP := Vector3(0.0, 0.12, 0.0)


## `rooms` holds, for each room in run order, [ThrowableSpots count, PackedInt32Array of the LootSpots
## left empty, and optionally whether heels may go there (true if left out)]. `plaza_spots` is how many CoinSpots the plaza has.
## Returns {"rooms": for each room a list of [marker group, spot index, kind] (plain Arrays, so they travel
## in spawn data), "plaza": PackedInt32Array of the plaza spots that get a coin}.
static func pick(rooms: Array, plaza_spots: int, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + SEED_OFFSET

	# Every indoor spot as [room, marker group, spot index]
	var indoor: Array = []
	for room_index in rooms.size():
		var throwable_count: int = rooms[room_index][0]
		for i in throwable_count:
			indoor.append([room_index, THROWABLE_SPOT, i])
		for i: int in rooms[room_index][1]:
			indoor.append([room_index, LOOT_SPOT, i])

	var plan_rooms: Array = []
	for _room in rooms:
		plan_rooms.append([])
	var plaza := PackedInt32Array()

	# 1. Heels, indoors only, in the shuffled order, passing over the spots in rooms that don't take heels
	var order := RoomOrder.shuffled(_indices(indoor.size()), rng)
	var left := PackedInt32Array()
	var heels := 0
	for index in order:
		var spot: Array = indoor[index]
		if heels < HEELS and _takes_heels(rooms[spot[0]]):
			plan_rooms[spot[0]].append([spot[1], spot[2], HEEL])
			heels += 1
		else:
			left.append(index)

	# 2. Coins, from the indoor spots left and the plaza (plaza spots are numbered after the indoor ones)
	var pool := PackedInt32Array(left)
	for i in plaza_spots:
		pool.append(indoor.size() + i)
	var coin_order := RoomOrder.shuffled(pool, rng)
	for n in mini(COINS, coin_order.size()):
		var index := coin_order[n]
		if index >= indoor.size():
			plaza.append(index - indoor.size())
		else:
			var spot: Array = indoor[index]
			plan_rooms[spot[0]].append([spot[1], spot[2], COIN])

	return {"rooms": plan_rooms, "plaza": plaza}


static func _takes_heels(room: Array) -> bool:
	return room.size() < 3 or bool(room[2])


static func _indices(count: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in count:
		out.append(i)
	return out
