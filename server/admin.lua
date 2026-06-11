local function IsAdmin(source)
    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then return false end

    local group = Player.PlayerData.group
    return Config.Admin.AllowedGroups[group] or table.contains(Config.Admin.AllowedGroups, group)
end

local function GetPlayerFromId(targetId)
    local Player = exports.qbx_core:GetPlayer(targetId)
    if not Player then return nil end
    return Player
end

-- WORKER MANAGEMENT COMMANDS

lib.callback.register('weedworkers:admin:getAllWorkers', function(source)
    if not IsAdmin(source) then return nil, 'No permission' end

    local workers = MySQL.query.await('SELECT * FROM weed_workers')
    return workers
end)

lib.callback.register('weedworkers:admin:getPlayerWorkers', function(source, targetId)
    if not IsAdmin(source) then return nil, 'No permission' end

    local Player = GetPlayerFromId(targetId)
    if not Player then return nil, 'Player not found' end

    local citizenid = Player.PlayerData.citizenid
    local workers = MySQL.query.await('SELECT * FROM weed_workers WHERE citizenid = ?', { citizenid })
    return workers
end)

lib.callback.register('weedworkers:admin:deleteWorker', function(source, workerId)
    if not IsAdmin(source) then return false, 'No permission' end

    MySQL.query.await('DELETE FROM weed_workers WHERE id = ?', { workerId })
    exports['qb-weedworker']:RemoveWorker(workerId)

    return true, 'Worker deleted'
end)

lib.callback.register('weedworkers:admin:resetWorker', function(source, workerId)
    if not IsAdmin(source) then return false, 'No permission' end

    MySQL.update.await('UPDATE weed_workers SET status = ? WHERE id = ?', { 'idle', workerId })

    exports['qb-weedworker']:SetWorkerStatus(workerId, 'idle')

    return true, 'Worker reset'
end)

lib.callback.register('weedworkers:admin:giveWorker', function(source, targetId)
    if not IsAdmin(source) then return false, 'No permission' end

    local Player = GetPlayerFromId(targetId)
    if not Player then return false, 'Player not found' end

    local citizenid = Player.PlayerData.citizenid

    local workerId = MySQL.insert.await('INSERT INTO weed_workers (citizenid, status) VALUES (?, ?)', { citizenid, 'idle' })
    exports['qb-weedworker']:CreateWorker(workerId, citizenid)
    exports['qb-weedworker']:RegisterWorkerStashes(workerId)

    return true, workerId
end)

-- PLANT MANAGEMENT COMMANDS

lib.callback.register('weedworkers:admin:getAllPlants', function(source)
    if not IsAdmin(source) then return nil, 'No permission' end

    local plants = MySQL.query.await('SELECT * FROM weed_plants')
    return plants
end)

lib.callback.register('weedworkers:admin:getPlayerPlants', function(source, targetId)
    if not IsAdmin(source) then return nil, 'No permission' end

    local Player = GetPlayerFromId(targetId)
    if not Player then return nil, 'Player not found' end

    local citizenid = Player.PlayerData.citizenid
    local plants = MySQL.query.await('SELECT * FROM weed_plants WHERE citizenid = ?', { citizenid })
    return plants
end)

lib.callback.register('weedworkers:admin:deletePlant', function(source, plantId)
    if not IsAdmin(source) then return false, 'No permission' end

    MySQL.query.await('DELETE FROM weed_plants WHERE id = ?', { plantId })

    local Plants = exports['qb-weedworker']:GetPlants()
    if Plants and Plants[plantId] then
        Plants[plantId] = nil
    end

    TriggerClientEvent('weedworkers:client:deletePlant', -1, plantId)

    return true, 'Plant deleted'
end)

lib.callback.register('weedworkers:admin:advancePlant', function(source, plantId)
    if not IsAdmin(source) then return false, 'No permission' end

    local plant = MySQL.scalar.await('SELECT stage FROM weed_plants WHERE id = ?', { plantId })
    if not plant then return false, 'Plant not found' end

    if plant >= 3 then return false, 'Plant already at max stage' end

    local newStage = plant + 1
    MySQL.update.await('UPDATE weed_plants SET stage = ? WHERE id = ?', { newStage, plantId })

    local Plants = exports['qb-weedworker']:GetPlants()
    if Plants and Plants[plantId] then
        Plants[plantId].stage = newStage
    end

    TriggerClientEvent('weedworkers:client:plantGrown', -1, plantId, newStage)

    return true, 'Plant advanced to stage ' .. newStage
end)

lib.callback.register('weedworkers:admin:clearPlayerPlants', function(source, targetId)
    if not IsAdmin(source) then return false, 'No permission' end

    local Player = GetPlayerFromId(targetId)
    if not Player then return false, 'Player not found' end

    local citizenid = Player.PlayerData.citizenid
    local plants = MySQL.query.await('SELECT id FROM weed_plants WHERE citizenid = ?', { citizenid })

    for _, plant in ipairs(plants) do
        MySQL.query.await('DELETE FROM weed_plants WHERE id = ?', { plant.id })
        TriggerClientEvent('weedworkers:client:deletePlant', -1, plant.id)
    end

    return true, 'Cleared ' .. #plants .. ' plants'
end)

-- SUPPLY MANAGEMENT COMMANDS

lib.callback.register('weedworkers:admin:viewWorkerStash', function(source, workerId)
    if not IsAdmin(source) then return nil, 'No permission' end

    local stashName = ('weedworker_supply_%s'):format(workerId)
    local inventory = exports.ox_inventory:Inventory(stashName)

    if not inventory then return {} end
    return inventory.items
end)

lib.callback.register('weedworkers:admin:addWorkerSupplies', function(source, workerId, item, amount)
    if not IsAdmin(source) then return false, 'No permission' end

    local stashName = ('weedworker_supply_%s'):format(workerId)
    exports.ox_inventory:AddItem(stashName, item, amount)

    if item == 'weed_skunk_seed' then
        exports['qb-weedworker']:AddWorkerSeeds(workerId, amount)
    end

    return true, 'Added ' .. amount .. ' ' .. item
end)

lib.callback.register('weedworkers:admin:removeWorkerSupplies', function(source, workerId, item, amount)
    if not IsAdmin(source) then return false, 'No permission' end

    local stashName = ('weedworker_supply_%s'):format(workerId)
    exports.ox_inventory:RemoveItem(stashName, item, amount)

    if item == 'weed_skunk_seed' then
        exports['qb-weedworker']:AddWorkerSeeds(workerId, -amount)
    end

    return true, 'Removed ' .. amount .. ' ' .. item
end)

-- PLAYER MANAGEMENT COMMANDS

lib.callback.register('weedworkers:admin:getPlayerData', function(source, targetId)
    if not IsAdmin(source) then return nil, 'No permission' end

    local Player = GetPlayerFromId(targetId)
    if not Player then return nil, 'Player not found' end

    local citizenid = Player.PlayerData.citizenid

    local workers = MySQL.query.await('SELECT * FROM weed_workers WHERE citizenid = ?', { citizenid })
    local plants = MySQL.query.await('SELECT * FROM weed_plants WHERE citizenid = ?', { citizenid })

    return {
        citizenid = citizenid,
        name = Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname,
        workers = workers or {},
        plants = plants or {}
    }
end)

lib.callback.register('weedworkers:admin:resetPlayerProgress', function(source, targetId)
    if not IsAdmin(source) then return false, 'No permission' end

    local Player = GetPlayerFromId(targetId)
    if not Player then return false, 'Player not found' end

    local citizenid = Player.PlayerData.citizenid

    local workers = MySQL.query.await('SELECT id FROM weed_workers WHERE citizenid = ?', { citizenid })
    for _, worker in ipairs(workers) do
        MySQL.query.await('DELETE FROM weed_workers WHERE id = ?', { worker.id })
        exports['qb-weedworker']:RemoveWorker(worker.id)
    end

    local plants = MySQL.query.await('SELECT id FROM weed_plants WHERE citizenid = ?', { citizenid })
    for _, plant in ipairs(plants) do
        MySQL.query.await('DELETE FROM weed_plants WHERE id = ?', { plant.id })
        TriggerClientEvent('weedworkers:client:deletePlant', -1, plant.id)
    end

    return true, 'Reset player progress (deleted ' .. #workers .. ' workers and ' .. #plants .. ' plants)'
end)

lib.callback.register('weedworkers:admin:searchPlayer', function(source, searchTerm)
    if not IsAdmin(source) then return nil, 'No permission' end

    local players = MySQL.query.await('SELECT citizenid, charinfo FROM players WHERE citizenid LIKE ? OR charinfo LIKE ?', { '%' .. searchTerm .. '%', '%' .. searchTerm .. '%' })

    return players or {}
end)

-- STATISTICS COMMANDS

lib.callback.register('weedworkers:admin:getStatistics', function(source)
    if not IsAdmin(source) then return nil, 'No permission' end

    local totalWorkers = MySQL.scalar.await('SELECT COUNT(*) FROM weed_workers')
    local totalPlants = MySQL.scalar.await('SELECT COUNT(*) FROM weed_plants')
    local activePlanting = MySQL.scalar.await('SELECT COUNT(*) FROM weed_workers WHERE status = ?', { 'planting' })
    local readyPlants = MySQL.scalar.await('SELECT COUNT(*) FROM weed_plants WHERE stage = ?', { 3 })

    return {
        totalWorkers = totalWorkers or 0,
        totalPlants = totalPlants or 0,
        activePlanting = activePlanting or 0,
        readyPlants = readyPlants or 0
    }
end)

-- GLOBAL SETTINGS COMMANDS

lib.callback.register('weedworkers:admin:setGrowthMultiplier', function(source, multiplier)
    if not IsAdmin(source) then return false, 'No permission' end

    Config.Admin.GrowthMultiplier = multiplier
    return true, 'Growth multiplier set to ' .. multiplier
end)

lib.callback.register('weedworkers:admin:setHirePriceMultiplier', function(source, multiplier)
    if not IsAdmin(source) then return false, 'No permission' end

    Config.Admin.HirePriceMultiplier = multiplier
    return true, 'Hire price multiplier set to ' .. multiplier
end)

lib.callback.register('weedworkers:admin:getSettings', function(source)
    if not IsAdmin(source) then return nil, 'No permission' end

    return Config.Admin
end)

-- TELEPORT COMMANDS (Client-side triggers)

RegisterNetEvent('weedworkers:admin:teleportToWorker', function(workerId)
    local src = source
    if not IsAdmin(src) then return end

    local worker = MySQL.query.await('SELECT x, y, z FROM weed_workers WHERE id = ?', { workerId })
    if not worker or #worker == 0 then return end

    local coords = worker[1]
    SetEntityCoords(GetPlayerPed(src), coords.x, coords.y, coords.z, false, false, false, false)
end)

RegisterNetEvent('weedworkers:admin:teleportToPlant', function(plantId)
    local src = source
    if not IsAdmin(src) then return end

    local plant = MySQL.query.await('SELECT x, y, z FROM weed_plants WHERE id = ?', { plantId })
    if not plant or #plant == 0 then return end

    local coords = plant[1]
    SetEntityCoords(GetPlayerPed(src), coords.x, coords.y, coords.z, false, false, false, false)
end)

-- CHAT COMMANDS

lib.addCommand('weedstats', {
    help = 'View weed worker statistics',
    restricted = 'group.admin',
}, function(source)
    local stats = lib.callback.await('weedworkers:admin:getStatistics', source)
    if not stats then return end

    TriggerClientEvent('ox_lib:notify', source, {
        title = 'Weed Workers Stats',
        description = ('Total Workers: %s\nTotal Plants: %s\nActive Planting: %s\nReady Plants: %s'):format(
            stats.totalWorkers,
            stats.totalPlants,
            stats.activePlanting,
            stats.readyPlants
        ),
        type = 'inform',
        duration = 10000
    })
end)

lib.addCommand('weedgiveworker', {
    help = 'Give a free worker to a player',
    params = {
        { name = 'target', type = 'playerId', help = 'Player ID' }
    },
    restricted = 'group.admin',
}, function(source, args)
    local success, result = lib.callback.await('weedworkers:admin:giveWorker', source, args.target)
    if success then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Success',
            description = 'Gave worker to player ' .. args.target,
            type = 'success'
        })
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Error',
            description = result or 'Failed to give worker',
            type = 'error'
        })
    end
end)

lib.addCommand('weedgrowth', {
    help = 'Set growth multiplier (1.0 = normal)',
    params = {
        { name = 'multiplier', type = 'number', help = 'Growth multiplier' }
    },
    restricted = 'group.admin',
}, function(source, args)
    local success, result = lib.callback.await('weedworkers:admin:setGrowthMultiplier', source, args.multiplier)
    if success then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Success',
            description = result,
            type = 'success'
        })
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Error',
            description = result or 'Failed to set multiplier',
            type = 'error'
        })
    end
end)

lib.addCommand('weedprice', {
    help = 'Set hire price multiplier (1.0 = normal)',
    params = {
        { name = 'multiplier', type = 'number', help = 'Price multiplier' }
    },
    restricted = 'group.admin',
}, function(source, args)
    local success, result = lib.callback.await('weedworkers:admin:setHirePriceMultiplier', source, args.multiplier)
    if success then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Success',
            description = result,
            type = 'success'
        })
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Error',
            description = result or 'Failed to set multiplier',
            type = 'error'
        })
    end
end)

lib.addCommand('weedadvance', {
    help = 'Advance a plant to next growth stage',
    params = {
        { name = 'plantId', type = 'number', help = 'Plant ID' }
    },
    restricted = 'group.admin',
}, function(source, args)
    local success, result = lib.callback.await('weedworkers:admin:advancePlant', source, args.plantId)
    if success then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Success',
            description = result,
            type = 'success'
        })
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Error',
            description = result or 'Failed to advance plant',
            type = 'error'
        })
    end
end)

lib.addCommand('weeddeleteplant', {
    help = 'Delete a plant',
    params = {
        { name = 'plantId', type = 'number', help = 'Plant ID' }
    },
    restricted = 'group.admin',
}, function(source, args)
    local success, result = lib.callback.await('weedworkers:admin:deletePlant', source, args.plantId)
    if success then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Success',
            description = result,
            type = 'success'
        })
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Error',
            description = result or 'Failed to delete plant',
            type = 'error'
        })
    end
end)

lib.addCommand('weeddeleteworker', {
    help = 'Delete a worker',
    params = {
        { name = 'workerId', type = 'number', help = 'Worker ID' }
    },
    restricted = 'group.admin',
}, function(source, args)
    local success, result = lib.callback.await('weedworkers:admin:deleteWorker', source, args.workerId)
    if success then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Success',
            description = result,
            type = 'success'
        })
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Error',
            description = result or 'Failed to delete worker',
            type = 'error'
        })
    end
end)

lib.addCommand('weedresetplayer', {
    help = 'Reset all weed worker progress for a player',
    params = {
        { name = 'target', type = 'playerId', help = 'Player ID' }
    },
    restricted = 'group.admin',
}, function(source, args)
    local success, result = lib.callback.await('weedworkers:admin:resetPlayerProgress', source, args.target)
    if success then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Success',
            description = result,
            type = 'success'
        })
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Error',
            description = result or 'Failed to reset player',
            type = 'error'
        })
    end
end)

lib.addCommand('weedclearplants', {
    help = 'Clear all plants for a player',
    params = {
        { name = 'target', type = 'playerId', help = 'Player ID' }
    },
    restricted = 'group.admin',
}, function(source, args)
    local success, result = lib.callback.await('weedworkers:admin:clearPlayerPlants', source, args.target)
    if success then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Success',
            description = result,
            type = 'success'
        })
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Error',
            description = result or 'Failed to clear plants',
            type = 'error'
        })
    end
end)

lib.addCommand('weedaddsupply', {
    help = 'Add supplies to worker stash',
    params = {
        { name = 'workerId', type = 'number', help = 'Worker ID' },
        { name = 'item', type = 'string', help = 'Item name (e.g., weed_skunk_seed)' },
        { name = 'amount', type = 'number', help = 'Amount' }
    },
    restricted = 'group.admin',
}, function(source, args)
    local success, result = lib.callback.await('weedworkers:admin:addWorkerSupplies', source, args.workerId, args.item, args.amount)
    if success then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Success',
            description = result,
            type = 'success'
        })
    else
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Error',
            description = result or 'Failed to add supplies',
            type = 'error'
        })
    end
end)
