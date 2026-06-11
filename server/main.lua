lib.callback.register('weedworkers:hireWorker', function(source)

    local Player = exports.qbx_core:GetPlayer(source)

    if not Player then
        return false
    end

    local citizenid = Player.PlayerData.citizenid

    local count = MySQL.scalar.await(
        'SELECT COUNT(*) FROM weed_workers WHERE citizenid = ?',
        { citizenid }
    )

    if count >= Config.MaxWorkersPerPlayer then
        return false, 'Worker limit reached'
    end

    local cash = exports.ox_inventory:GetItemCount(
        source,
        'money'
    )

    local actualPrice = math.floor(Config.HirePrice * (Config.Admin.HirePriceMultiplier or 1.0))

    if cash < actualPrice then
        return false, 'Not enough money'
    end

    exports.ox_inventory:RemoveItem(
        source,
        'money',
        actualPrice
    )

    local workerId = MySQL.insert.await([[
        INSERT INTO weed_workers
        (
            citizenid,
            status,
            field_id
        )
        VALUES
        (
            ?,
            'idle',
            1
        )
    ]],
    {
        citizenid
    })

    exports['qb-weedworker']:RegisterWorkerStashes(workerId)

    exports['qb-weedworker']:CreateWorker(workerId, citizenid, 1)

    TriggerClientEvent('weedworkers:client:createWorker', source, workerId, 1)

    return true, workerId

end)

lib.callback.register('weedworkers:getWorkers', function(source)
    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then
        return {}
    end

    local citizenid = Player.PlayerData.citizenid

    local workers = MySQL.query.await(
        'SELECT * FROM weed_workers WHERE citizenid = ?',
        { citizenid }
    )

    return workers or {}
end)

lib.callback.register('weedworkers:sackWorker', function(source, workerId)
    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then
        return false, 'Player not found'
    end

    local citizenid = Player.PlayerData.citizenid

    local worker = MySQL.scalar.await(
        'SELECT citizenid FROM weed_workers WHERE id = ?',
        { workerId }
    )

    if not worker then
        return false, 'Worker not found'
    end

    if worker ~= citizenid then
        return false, 'Not your worker'
    end

    MySQL.query.await(
        'DELETE FROM weed_workers WHERE id = ?',
        { workerId }
    )

    TriggerClientEvent('weedworkers:client:deleteWorker', source, workerId)

    return true, 'Worker sacked'
end)

print('[WeedWorkers] SERVER: Registering giveSupplies callback')

lib.callback.register('weedworkers:giveSupplies', function(source, workerId, quantity)
    quantity = quantity or 1
    print('[WeedWorkers] SERVER: giveSupplies called for worker ' .. workerId .. ' with quantity ' .. quantity)
    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then
        print('[WeedWorkers] SERVER: Player not found')
        return false, 'Player not found'
    end

    local citizenid = Player.PlayerData.citizenid
    print('[WeedWorkers] SERVER: Player citizenid: ' .. citizenid)

    local worker = MySQL.scalar.await(
        'SELECT citizenid FROM weed_workers WHERE id = ?',
        { workerId }
    )

    if not worker then
        print('[WeedWorkers] SERVER: Worker not found in DB')
        return false, 'Worker not found'
    end

    if worker ~= citizenid then
        print('[WeedWorkers] SERVER: Not your worker')
        return false, 'Not your worker'
    end

    local requiredSeed = Config.RequiredItems.weed_skunk_seed * quantity
    local requiredWater = Config.RequiredItems.water * quantity
    local requiredNutrition = Config.RequiredItems.weed_nutrition * quantity

    local hasSeed = exports.ox_inventory:GetItemCount(source, 'weed_skunk_seed') >= requiredSeed
    local hasWater = exports.ox_inventory:GetItemCount(source, 'water') >= requiredWater
    local hasNutrition = exports.ox_inventory:GetItemCount(source, 'weed_nutrition') >= requiredNutrition

    print('[WeedWorkers] SERVER: Has seed: ' .. tostring(hasSeed) .. ', Has water: ' .. tostring(hasWater) .. ', Has nutrition: ' .. tostring(hasNutrition))

    if not hasSeed or not hasWater or not hasNutrition then
        return false, 'Missing required supplies (weed_skunk_seed, water, weed_nutrition)'
    end

    exports.ox_inventory:RemoveItem(source, 'weed_skunk_seed', requiredSeed)
    exports.ox_inventory:RemoveItem(source, 'water', requiredWater)
    exports.ox_inventory:RemoveItem(source, 'weed_nutrition', requiredNutrition)

    local stashName = ('weedworker_supply_%s'):format(workerId)
    print('[WeedWorkers] SERVER: Adding items to stash ' .. stashName)
    exports.ox_inventory:AddItem(stashName, 'weed_skunk_seed', requiredSeed)
    exports.ox_inventory:AddItem(stashName, 'water', requiredWater)
    exports.ox_inventory:AddItem(stashName, 'weed_nutrition', requiredNutrition)

    exports['qb-weedworker']:AddWorkerSeeds(workerId, requiredSeed)
    exports['qb-weedworker']:SetWorkerStatus(workerId, 'planting')
    print('[WeedWorkers] SERVER: Worker updated via setter exports')

    return true, 'Supplies added to worker'
end)