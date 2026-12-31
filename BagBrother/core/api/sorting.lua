--[[
	Client side bag sorting algorithm.
	All Rights Reserved
--]]

local ADDON, Addon = ...
local Sort = Addon:NewModule('Sorting', 'MutexDelay-1.0')
local Search = LibStub('ItemSearch-1.3')
local C = LibStub('C_Everywhere').Item
local L = LibStub('AceLocale-3.0'):GetLocale(ADDON)

Sort.Properties = {
	'set',
	'class', 'subclass', 'equip',
	'quality',
	'iconFileID', 'level', 'itemID',
	'stackOrder',
	'family', 'inFamily'
}


--[[ Process ]]--

function Sort:Start(target)
	self.target = target
	-- OctoWoW: forget what was learned during the previous sort
	self.full, self.tries, self.started = {}, {}, GetTime()
	self:SendSignal('SORTING_STATUS', target.id)
	self:Run()
end

function Sort:Run()
	if not self:CanRun() then
		self:Stop()
	elseif GetTime() - self.started < 90 then
		ClearCursor()
		self:Iterate()
	else
		-- OctoWoW: never loop forever
		self:Stop()
		print('|cff33ff99' .. ADDON .. '|r ' .. L.SortTimeout)
	end
end

function Sort:Iterate()
	local spaces = self:GetSpaces()
	local families = self:GetFamilies(spaces)

	local stackable = function(item)
		return (item.stackCount or 1) < math.min(item.stackSize or 1, self.full[item.itemID] or math.huge)
	end

	for k, target in pairs(spaces) do
		local item = target.item
		if item.itemID and stackable(item) then
			for j = k+1, #spaces do
				local from = spaces[j]
				local other = from.item

				if item.itemID == other.itemID and stackable(item) and stackable(other) and not self:MergeRefused(from, target) and self:Move(from, target) then
					-- OctoWoW: one move at a time, the server drops fast ones
					self:Delay(0.3, 'Run')
					do return end
				end
			end
		end
	end

	for _, family in ipairs(families) do
		local order, spaces = self:GetOrder(spaces, family)
		local n = min(#order, #spaces)

		self:OptimizeOrder(order, spaces, n)

		for index = 1, n do
			local goal = spaces[index]
			local item = order[index]
			item.sorted = true

			if goal.item ~= item and not self:MoveRefused(item.space, goal) and self:Move(item.space, goal) then
				-- OctoWoW: one move at a time, the server drops fast ones
				self:Delay(0.3, 'Run')
				do return end
			end
		end
	end

	if not self:Delaying('Run') then
		self:Stop()
	end
end

-- OctoWoW: the client can believe a stack holds more than the server allows. When the same merge
-- keeps being tried without changing anything, treat that stack size as full.
function Sort:MergeRefused(from, to)
	if from.item.isLocked or to.item.isLocked then return false end
	local key = table.concat({from.bag, from.slot, from.item.stackCount or 1, to.bag, to.slot, to.item.stackCount or 1}, ':')
	if self:Refused(key) then
		local size = math.max(from.item.stackCount or 1, to.item.stackCount or 1)
		self.full[to.item.itemID] = math.min(size, self.full[to.item.itemID] or size)
		return true
	end
	return false
end

-- OctoWoW: when the server keeps refusing a plain move, leave that item in place and sort the others.
function Sort:MoveRefused(from, to)
	if from.item.isLocked or to.item.isLocked then return false end
	return self:Refused(table.concat({'move', from.bag, from.slot, from.item.itemID, from.item.stackCount or 1, to.bag, to.slot, to.item.itemID or 0, to.item.stackCount or 1}, ':'))
end

-- OctoWoW: whether the same action was already tried 4 times, over at least 1 second, without changing anything.
function Sort:Refused(key)
	local try = self.tries[key] or {count = 0, since = GetTime()}
	self.tries[key] = try
	try.count = try.count + 1
	return try.count >= 4 and GetTime() - try.since >= 1
end

function Sort:Stop()
	self.target = nil
	self:SendSignal('SORTING_STATUS')
end


--[[ Data Structures ]]--

function Sort:GetSpaces()
	local spaces = {}

	for _, bag in pairs(self.target.Bags) do
		local cache = self.target:GetBagInfo(bag)
		local family = self.target:GetBagFamily(bag)
		local locked = cache and cache.locked or Addon.None
		
		for slot = 1, self.target:NumSlots(bag) do
			if not locked[slot] then
				local item = self.target:GetItemInfo(bag, slot)
				local id = item.itemID
				if id then
					local _, _,_, level, _,_,_, stack, equip, _, _, class, subclass = C.GetItemInfo(id)
					local count = item.stackCount or 1

					item.class = Search:IsQuestItem(id) and Enum.ItemClass.Questitem or class or 14
					item.set = (item.class < Enum.ItemClass.Weapon and 0) or Search:BelongsToSet(id) and 1 or 2
					item.stackOrder = self.target.profile.partialFirst and -count or count
					item.subclass, item.equip, item.level, item.stackSize = subclass or -1, equip or '', level or 0, stack
					item.quality, item.iconFileID = item.quality or 0, item.iconFileID or 0
					item.family = C.GetItemFamily(id) or 0
				elseif item == Addon.None then
					item = {}
				end

				tinsert(spaces, {index = #spaces+1, bag = bag, slot = slot, family = family, item = item})
				item.space = spaces[#spaces]
			end
		end
	end

	if self.target.profile.reverseSort then
		local n, k = #spaces
		for i = 1, math.floor(n / 2) do
			k = n - i + 1
			spaces[i], spaces[k] = spaces[k], spaces[i]
			spaces[i].index, spaces[k].index = i, k
		end
	end

	return spaces
end

function Sort:GetFamilies(spaces)
	local set = {}
	for _, space in ipairs(spaces) do
		set[space.family] = true
	end

	local list = {}
	for family in pairs(set) do
		tinsert(list, family)
	end

	sort(list, self.FamilyRule)
	return list
end

function Sort:GetOrder(spaces, family)
	local order, slots = {}, {}
	local sign = family < 0

	for _, space in ipairs(spaces) do
		local inFamily = space.family == family or nil
		if inFamily then
			tinsert(slots, space)
		end

		local item = space.item
		if item.itemID and not item.sorted and (space.family < 0) == sign and self:FitsIn(item.itemID, family) then
			item.inFamily = inFamily
			tinsert(order, item)
		end
	end

	sort(order, self.ItemRule)
	return order, slots
end

function Sort:OptimizeOrder(order, spaces, n)
	local groups = {}
	for i = 1, n do
		local item = order[i]
		if item.itemID then
			tinsert(GetOrCreateTableEntry(GetOrCreateTableEntry(groups, item.itemID), item.stackCount or 1), i)
		end
	end

	for id, counters in pairs(groups) do
		for _, indices in pairs(counters) do
			if #indices > 1 then
				local targetSlots = {}
				for _,i in ipairs(indices) do
					targetSlots[spaces[i]] = i
				end

				local matchedItems, matchedSlots = {}, {}
				for _,i in ipairs(indices) do
					local item = order[i]
					local j = targetSlots[item.space]
					if j and not matchedSlots[j] then
						matchedItems[i] = j
						matchedSlots[j] = i
					end
				end

				local j = 0
				for _, i in ipairs(indices) do
					if not matchedItems[i] then
						while j < #indices do
							j = j + 1

							local slot = indices[j]
							if not matchedSlots[slot] then
								matchedItems[i] = slot
								matchedSlots[slot] = i
								break
							end
						end
					end
				end

				local orderedItems = {}
				for i, j in ipairs(indices) do
					orderedItems[i] = order[j]
				end

				for i, j in ipairs(indices) do
					order[matchedItems[j]] = orderedItems[i]
				end
			end
		end
	end
end


--[[ API ]]--

function Sort:CanRun()
	return not InCombatLockdown() and not UnitIsDead('player') and self.target and not self.target:IsCached()
end

function Sort:FitsIn(id, family)
	if family == 9 then
		return C.GetItemFamily(id) == 256
	elseif family == 0x80000 then
		return select(17, C.GetItemInfo(id))
	end
	
	return family <= 0 or (bit.band(C.GetItemFamily(id) or 0, family) > 0 and select(9, C.GetItemInfo(id)) ~= 'INVTYPE_BAG')
end

function Sort.FamilyRule(a, b)
	if a == 0x80000 then
		return b <= 0
	elseif b == 0x80000 then
		return a > 0
	end
	return a > b
end

function Sort.ItemRule(a, b)
	for _, prop in ipairs(Sort.Properties) do
		local va, vb = a[prop], b[prop]
		if va ~= vb then
			return vb == nil or (va ~= nil and va > vb)
		end
	end
	return a.space.index < b.space.index
end

function Sort:Move(from, to)
	local locked = from.item.isLocked or to.item.isLocked
	if locked then
		-- OctoWoW: wait for this slot, but keep sorting the others meanwhile
		self:Delay(0.3, 'Run')
		return false
	end
	if to.item.itemID and not self:FitsIn(to.item.itemID, from.family) then
		return false
	end

	ClearCursor()
	self.target.PickupItem(from.bag, from.slot)
	self.target.PickupItem(to.bag, to.slot)

	from.item.isLocked = true
	to.item.isLocked = true
	return true
end


-- OctoWoW: when a two-hander pushes the off-hand out, put it back in the gear bag.
do
	local Info = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	local Box = C_Container
	local offhand

	local function IsGear(id)
		local class = select(6, Info(id))
		return class == 2 or class == 4 -- weapon or armor
	end

	-- the bag flagged for equipment, else the one holding the most gear
	local function GearBag()
		local flag = Enum.BagSlotFlags and Enum.BagSlotFlags.ClassEquipment
		if flag and Box.GetBagSlotFlag then
			for bag = 1, 4 do
				if Box.GetBagSlotFlag(bag, flag) then return bag end
			end
		end

		local best, most = nil, 0
		for bag = 0, 4 do
			local count = 0
			for slot = 1, Box.GetContainerNumSlots(bag) do
				local id = Box.GetContainerItemID(bag, slot)
				if id and IsGear(id) then count = count + 1 end
			end
			if count > most then best, most = bag, count end
		end
		return best
	end

	local function Find(id)
		for bag = 0, 4 do
			for slot = 1, Box.GetContainerNumSlots(bag) do
				if Box.GetContainerItemID(bag, slot) == id then return bag, slot end
			end
		end
	end

	local function Store(id, tries)
		if InCombatLockdown() or CursorHasItem() then return end
		local bag, slot = Find(id)
		local item = bag and Box.GetContainerItemInfo(bag, slot)
		if not item or item.isLocked then
			if tries < 6 then C_Timer.After(0.5, function() Store(id, tries + 1) end) end
			return
		end

		local target = GearBag()
		if not target or target == bag then return end
		for free = 1, Box.GetContainerNumSlots(target) do
			if not Box.GetContainerItemID(target, free) then
				Box.PickupContainerItem(bag, slot)
				Box.PickupContainerItem(target, free)
				return
			end
		end
	end

	local frame = CreateFrame('Frame')
	frame:RegisterEvent('PLAYER_ENTERING_WORLD')
	frame:RegisterEvent('PLAYER_EQUIPMENT_CHANGED')
	frame:SetScript('OnEvent', function(_, event, changed)
		if event == 'PLAYER_EQUIPMENT_CHANGED' and changed ~= 17 then return end

		local old = offhand
		offhand = GetInventoryItemID('player', 17)
		if event == 'PLAYER_EQUIPMENT_CHANGED' and old and not offhand and Addon.sets.returnOffhand then
			C_Timer.After(0.5, function()
				local main = GetInventoryItemID('player', 16)
				if main and select(4, Info(main)) == 'INVTYPE_2HWEAPON' then Store(old, 1) end
			end)
		end
	end)
end
