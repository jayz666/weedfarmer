Plants = {}

print('[WeedWorkers] SERVER: plants.lua loaded')

local function DebugPrint(message)
    if Config.Debug then
        print('[WeedWorkers] ' .. message)
    end
end

local GrowthStages = {
    [1] = 'Small',
    [2] = 'Medium',
    [3] = 'Large'
}

local PLANTS_FILE = GetResourcePath(GetCurrentResourceName()) .. '/data/plants.json'

local function SavePlantsToFile()
    local file = io.open(PLANTS_FILE, 'w')
    if not file then
        print('[WeedWorkers] SERVER: Failed to open plants file for writing')
        return
    end

    local plantsArray = {}
    for _, plant in pairs(Plants) do
        table.insert(plantsArray, plant)
    end

    file:write(json.encode(plantsArray, { indent = true }))
    file:close()
    print('[WeedWorkers] SERVER: Saved ' .. #plantsArray .. ' plants to file')
end

local function LoadPlantsFromFile()
    local file = io.open(PLANTS_FILE, 'r')
    if not file then
        print('[WeedWorkers] SERVER: No plants file found, starting fresh')
        return
    end

    local content = file:read('*a')
    file:close()

    local plantsArray = json.decode(content)
    if not plantsArray then
        print('[WeedWorkers] SERVER: Failed to decode plants file')
        return
    end

    for _, plant in pairs(plantsArray) do
        Plants[plant.id] = plant
        print(('[WeedWorkers] Loaded plant #%s'):format(plant.id))
    end

    print('[WeedWorkers] SERVER: Loaded ' .. #plantsArray .. ' plants from file')
end

local function DeleteAllPlants()
    Plants = {}
    local file = io.open(PLANTS_FILE, 'w')
    if file then
        file:write('[]')
        file:close()
        print('[WeedWorkers] SERVER: Deleted all plants on restart')
    end
end

local function LoadPlants()
    -- Delete all plants on restart and start fresh
    DeleteAllPlants()
    LoadPlantsFromFile()
end

local function AdvancePlantStage(plantId)

    local plant = Plants[plantId]

    if not plant then
        return
    end

    if plant.stage >= 3 then
        return
    end

    plant.stage = plant.stage + 1

    SavePlantsToFile()

    DebugPrint(
        ('Plant #%s advanced to %s')
        :format(
            plantId,
            GrowthStages[plant.stage]
        )
    )

    -- Notify all clients that the plant has grown
    TriggerClientEvent('weedworkers:client:plantGrown', -1, plantId, plant.stage)

end

CreateThread(function()

    Wait(5000)

    LoadPlants()

    while true do

        Wait(1000)

        local currentTime = os.time() * 1000
        local growthInterval = Config.GrowthStageTime / (Config.Admin.GrowthMultiplier or 1.0)

        for plantId, plant in pairs(Plants) do

            if plant.stage < 3 then
                local timeSincePlanted = currentTime - plant.planted_at
                local expectedStage = math.min(3, math.floor(timeSincePlanted / growthInterval) + 1)

                if expectedStage > plant.stage then
                    AdvancePlantStage(plantId)
                end
            end

        end

    end

end)

exports('GetPlant', function(id)
    return Plants[id]
end)

exports('GetPlants', function()
    return Plants
end)

lib.callback.register('weedworkers:getPlants', function(source)
    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then
        return {}
    end

    local citizenid = Player.PlayerData.citizenid

    local plants = {}
    for _, plant in pairs(Plants) do
        if plant.citizenid == citizenid then
            table.insert(plants, plant)
        end
    end

    return plants
end)

print('[WeedWorkers] SERVER: Registering createPlant callback')

lib.callback.register('weedworkers:createPlant', function(source, workerId, spot)
    print('[WeedWorkers] SERVER: CALLBACK CALLED')
    print('[WeedWorkers] SERVER: Received createPlant callback from player ' .. source .. ' for worker ' .. workerId)
    print('[WeedWorkers] SERVER: Spot coords: ' .. spot.x .. ', ' .. spot.y .. ', ' .. spot.z)
    DebugPrint(('Received createPlant callback from player %s for worker %s'):format(source, workerId))

    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then
        print('[WeedWorkers] SERVER: Player not found')
        return false, 'Player not found'
    end

    local citizenid = Player.PlayerData.citizenid
    print('[WeedWorkers] SERVER: Player citizenid: ' .. citizenid)

    -- Check in-memory worker seeds
    local worker = exports['qb-weedworker']:GetWorker(workerId)
    if not worker or (worker.seeds or 0) <= 0 then
        print('[WeedWorkers] SERVER: Worker has no seeds')
        return false, 'Worker has no seeds left'
    end

    local stashName = ('weedworker_supply_%s'):format(workerId)
    local hasSeed = exports.ox_inventory:GetItemCount(stashName, 'weed_skunk_seed', nil, nil) > 0

    if not hasSeed then
        print('[WeedWorkers] SERVER: Worker has no seeds in stash')
        return false, 'Worker has no seeds in stash'
    end

    exports.ox_inventory:RemoveItem(stashName, 'weed_skunk_seed', 1)
    exports['qb-weedworker']:AddWorkerSeeds(workerId, -1)

    -- Don't save seeds to database - use in-memory only

    local plantId = #Plants + 1

    Plants[plantId] = {
        id = plantId,
        citizenid = citizenid,
        worker_id = workerId,
        x = spot.x,
        y = spot.y,
        z = spot.z,
        stage = 1,
        planted_at = os.time() * 1000,
        harvested = 0
    }

    SavePlantsToFile()

    DebugPrint(('Created plant #%s at worker %s (seeds left: %s), coords: %s, %s, %s'):format(plantId, workerId, worker.seeds, spot.x, spot.y, spot.z))
    DebugPrint(('Broadcasting plantCreated event to all clients'))

    TriggerClientEvent('weedworkers:client:plantCreated', -1, Plants[plantId])

    return true, plantId
end)

lib.callback.register('weedworkers:harvestPlant', function(source, plantId)
    local Player = exports.qbx_core:GetPlayer(source)
    if not Player then
        return false, 'Player not found'
    end

    local citizenid = Player.PlayerData.citizenid

    local plant = Plants[plantId]
    if not plant then
        return false, 'Plant not found'
    end

    if plant.citizenid ~= citizenid then
        return false, 'Not your plant'
    end

    if plant.stage < 3 then
        return false, 'Plant not ready for harvest'
    end

    if plant.harvested == 1 then
        return false, 'Plant already harvested'
    end

    -- Mark plant as harvested
    plant.harvested = 1
    SavePlantsToFile()

    -- Remove from worker memory
    RemovePlantFromWorkerMemory(plantId)

    -- Give rewards
    local rewardMin = Config.HarvestRewards.weed_bud.min
    local rewardMax = Config.HarvestRewards.weed_bud.max
    local rewardAmount = math.random(rewardMin, rewardMax)

    exports.ox_inventory:AddItem(source, 'weed_bud', rewardAmount)

    TriggerClientEvent('weedworkers:client:plantHarvested', -1, plantId)

    return true, rewardAmount
end)

lib.callback.register('weedworkers:getWorkerPlants', function(source, workerId)
    -- Plant memory removed - return empty table
    return {}
end)