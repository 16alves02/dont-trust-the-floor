--!strict
-- Pure gameplay logic. No Roblox APIs and no requires: every function takes
-- its data explicitly so it can be unit tested outside Roblox Studio.

local Logic = {}

export type Inventory = { [string]: number }
export type Placement = { id: string, structureId: string, x: number, z: number, rotation: number }

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end
Logic.isFiniteNumber = isFiniteNumber

function Logic.canAfford(inventory: Inventory, cost: { [string]: number }): boolean
	for itemId, amount in cost do
		if not isFiniteNumber(amount) or amount < 0 then
			return false
		end
		if (inventory[itemId] or 0) < amount then
			return false
		end
	end
	return true
end

-- Deducts cost only if fully affordable. Returns false without mutating otherwise.
function Logic.spend(inventory: Inventory, cost: { [string]: number }): boolean
	if not Logic.canAfford(inventory, cost) then
		return false
	end
	for itemId, amount in cost do
		inventory[itemId] = (inventory[itemId] or 0) - amount
	end
	return true
end

-- Adds amount, clamped to maxStack. Returns how much was actually added.
function Logic.add(inventory: Inventory, itemId: string, amount: number, maxStack: number): number
	if type(itemId) ~= "string" or not isFiniteNumber(amount) or amount <= 0 then
		return 0
	end
	local current = inventory[itemId] or 0
	local room = math.max(0, maxStack - current)
	local added = math.min(room, math.floor(amount))
	inventory[itemId] = current + added
	return added
end

function Logic.refundFor(cost: { [string]: number }): { [string]: number }
	local refund = {}
	for itemId, amount in cost do
		refund[itemId] = math.floor(amount / 2)
	end
	return refund
end

function Logic.snap(value: number, grid: number): number
	return math.floor(value / grid + 0.5) * grid
end

export type PlacementCheck = { ok: boolean, code: string }

-- Validates a placement in island-local coordinates.
-- structures: Config.Structures, placements: existing placements on that island.
function Logic.checkPlacement(
	structures: { [string]: any },
	placements: { Placement },
	structureId: any,
	x: any,
	z: any,
	rotation: any,
	buildBounds: number,
	gridSize: number,
	maxPlacements: number
): PlacementCheck
	if type(structureId) ~= "string" or structures[structureId] == nil then
		return { ok = false, code = "unknown_structure" }
	end
	if not isFiniteNumber(x) or not isFiniteNumber(z) or not isFiniteNumber(rotation) then
		return { ok = false, code = "invalid_position" }
	end
	if rotation ~= 0 and rotation ~= 90 and rotation ~= 180 and rotation ~= 270 then
		return { ok = false, code = "invalid_rotation" }
	end
	if #placements >= maxPlacements then
		return { ok = false, code = "placement_limit" }
	end
	local snappedX = Logic.snap(x, gridSize)
	local snappedZ = Logic.snap(z, gridSize)
	if math.abs(snappedX) > buildBounds or math.abs(snappedZ) > buildBounds then
		return { ok = false, code = "out_of_bounds" }
	end
	-- Keep the lighthouse, dock and spawn clear (local coordinates, see WorldService).
	local reserved = {
		{ x = 0, z = -48, radius = 14 }, -- lighthouse hill
		{ x = 0, z = 58, radius = 12 }, -- dock
		{ x = 0, z = 34, radius = 8 }, -- spawn clearing
	}
	for _, zone in reserved do
		local dx, dz = snappedX - zone.x, snappedZ - zone.z
		if dx * dx + dz * dz < zone.radius * zone.radius then
			return { ok = false, code = "reserved_area" }
		end
	end
	local footprint = structures[structureId].footprint
	for _, existing in placements do
		local other = structures[existing.structureId]
		local otherFootprint = if other then other.footprint else 2
		local minDistance = footprint + otherFootprint
		local dx, dz = snappedX - existing.x, snappedZ - existing.z
		if dx * dx + dz * dz < minDistance * minDistance then
			return { ok = false, code = "overlap" }
		end
	end
	return { ok = true, code = "ok" }
end

function Logic.nextObjective(stage: number, stageCount: number): number
	if stage < 0 then
		return 0
	end
	if stage > stageCount then
		return stageCount
	end
	return stage
end

-- True only if the whole reward fits; one-time rewards must check this
-- before being marked claimed so nothing is silently clamped away.
function Logic.canAddAll(inventory, reward, maxStacks)
	for itemId, amount in reward do
		if (inventory[itemId] or 0) + amount > (maxStacks[itemId] or 0) then
			return false
		end
	end
	return true
end

return Logic
