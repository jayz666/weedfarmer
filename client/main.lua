Workers = {}
PlantProps = {}

local function DebugPrint(message)
    if Config.Debug then
        print('[WeedWorkers] ' .. message)
    end
end

local function CreatePlantProp(plant)
    if PlantProps[plant.id] then
        print(('[WeedWorkers] Plant #%s already exists, skipping creation'):format(plant.id))
        return
    end

    local propModel = Config.PlantProps[plant.stage] or `prop_weed_02`

    print(('[WeedWorkers] Requesting model %s for plant #%s'):format(propModel, plant.id))
    DebugPrint(('Requesting model %s for plant #%s'):format(propModel, plant.id))

    RequestModel(propModel)
    local timeout = 0
    while not HasModelLoaded(propModel) and timeout < 50 do
        Wait(100)
        timeout = timeout + 1
    end

    if not HasModelLoaded(propModel) then
        print(('[WeedWorkers] Failed to load model %s for plant #%s'):format(propModel, plant.id))
        DebugPrint(('Failed to load model %s for plant #%s'):format(propModel, plant.id))
        return
    end

    -- Get ground Z coordinate
    local groundZ = plant.z
    local found, z = GetGroundZFor_3dCoord(plant.x, plant.y, plant.z + 10.0, false)
    if found then
        groundZ = z
        print(('[WeedWorkers] Found ground Z at %s for plant #%s'):format(groundZ, plant.id))
    else
        print(('[WeedWorkers] Could not find ground Z, using original Z %s for plant #%s'):format(plant.z, plant.id))
    end

    print(('[WeedWorkers] Model loaded, creating prop at coords %s, %s, %s (ground: %s)'):format(plant.x, plant.y, plant.z, groundZ))

    local prop = CreateObject(
        propModel,
        plant.x,
        plant.y,
        groundZ,
        false,
        false,
        false
    )

    if not prop or prop == 0 then
        print(('[WeedWorkers] Failed to create prop for plant #%s'):format(plant.id))
        DebugPrint(('Failed to create prop for plant #%s'):format(plant.id))
        return
    end

    SetEntityCollision(prop, false, false)
    FreezeEntityPosition(prop, true)
    SetEntityVisible(prop, true, 0)

    PlantProps[plant.id] = {
        prop = prop,
        stage = plant.stage,
        x = plant.x,
        y = plant.y,
        z = groundZ
    }

    print(('[WeedWorkers] Created plant prop #%s at stage %s at coords %s, %s, %s, entity: %s'):format(plant.id, plant.stage, plant.x, plant.y, groundZ, prop))
end

local function LoadPlants()
    lib.callback('weedworkers:getPlants', false, function(plants)
        if not plants then return end

        for _, plant in ipairs(plants) do
            CreatePlantProp(plant)
        end
    end)
end

local function UpdatePlantProp(plantId, newStage)
    local plantProp = PlantProps[plantId]
    if not plantProp then return end

    DeleteObject(plantProp.prop)

    local propModel = Config.PlantProps[newStage] or `prop_weed_02`

    RequestModel(propModel)
    while not HasModelLoaded(propModel) do
        Wait(0)
    end

    local prop = CreateObject(
        propModel,
        plantProp.x,
        plantProp.y,
        plantProp.z,
        false,
        false,
        false
    )

    SetEntityCollision(prop, false, false)
    FreezeEntityPosition(prop, true)

    PlantProps[plantId] = {
        prop = prop,
        stage = newStage,
        x = plantProp.x,
        y = plantProp.y,
        z = plantProp.z
    }

    DebugPrint(('Updated plant prop #%s to stage %s'):format(plantId, newStage))
end

RegisterNetEvent('weedworkers:client:plantCreated', function(plant)
    print(('[WeedWorkers] CLIENT: Received plantCreated event for plant #%s at coords %s, %s, %s'):format(plant.id, plant.x, plant.y, plant.z))
    DebugPrint(('Received plantCreated event for plant #%s at coords %s, %s, %s'):format(plant.id, plant.x, plant.y, plant.z))
    CreatePlantProp(plant)
end)

RegisterNetEvent('weedworkers:client:plantGrown', function(plantId, newStage)
    UpdatePlantProp(plantId, newStage)
end)

RegisterNetEvent('weedworkers:client:deletePlant', function(plantId)
    local plantProp = PlantProps[plantId]
    if not plantProp then return end

    DeleteObject(plantProp.prop)
    PlantProps[plantId] = nil

    DebugPrint(('Deleted plant prop #%s'):format(plantId))
end)

CreateThread(function()
    Wait(1000)
    LoadPlants()
end)

local function PlantingThread(workerId)
    local worker = Workers[workerId]
    if not worker then return end

    DebugPrint(('Worker #%s started planting thread'):format(workerId))

    local field = Config.Fields[worker.fieldId or 1]
    if not field then
        DebugPrint(('Worker #%s has invalid field ID %s'):format(workerId, worker.fieldId))
        return
    end

    local spotIndex = 1

    while worker.status == 'planting' do
        if spotIndex > #field.spots then
            worker.status = 'idle'
            FreezeEntityPosition(worker.ped, true)
            lib.notify({
                title = 'Worker',
                description = 'Worker finished planting',
                type = 'inform'
            })
            DebugPrint(('Worker #%s finished planting'):format(workerId))
            break
        end

        local spot = field.spots[spotIndex]
        local ped = worker.ped

        DebugPrint(('Worker #%s moving to spot %s at coords %s, %s, %s'):format(workerId, spotIndex, spot.x, spot.y, spot.z))

        TaskGoToCoordAnyMeans(ped, spot.x, spot.y, spot.z, 1.0, 0, 0, 786603, 0)

        local distance = #(GetEntityCoords(ped) - spot)
        while distance > 2.0 and worker.status == 'planting' do
            Wait(500)
            distance = #(GetEntityCoords(ped) - spot)
        end

        if worker.status ~= 'planting' then break end

        DebugPrint(('Worker #%s arrived at spot %s, starting planting animation'):format(workerId, spotIndex))

        TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_GARDENER_PLANT', 0, true)
        Wait(Config.PlantTime)
        ClearPedTasks(ped)

        DebugPrint(('Worker #%s finished planting at spot %s, triggering server callback'):format(workerId, spotIndex))

        print(('[WeedWorkers] CLIENT: About to call weedworkers:createPlant callback with workerId=%s'):format(workerId))
        print(('[WeedWorkers] CLIENT: Spot data: %s'):format(json.encode(spot)))
        local success, result = lib.callback.await('weedworkers:createPlant', false, workerId, spot)
        print(('[WeedWorkers] CLIENT: Callback returned - success: %s, result: %s'):format(tostring(success), tostring(result)))

        if not success then
            print(('[WeedWorkers] CLIENT: Failed to create plant: %s'):format(result))
            lib.notify({
                title = 'Error',
                description = result,
                type = 'error'
            })
            worker.status = 'idle'
            FreezeEntityPosition(worker.ped, true)
            break
        end

        print('[WeedWorkers] CLIENT: Plant created successfully, worker status is: ' .. (worker.status or 'nil'))
        print('[WeedWorkers] CLIENT: About to check if worker.status == planting')

        if worker.status ~= 'planting' then
            print('[WeedWorkers] CLIENT: Worker status is not planting, breaking')
            break
        end

        print('[WeedWorkers] CLIENT: Worker status is planting, continuing to water')

        print('[WeedWorkers] CLIENT: Worker #' .. workerId .. ' starting to water at spot ' .. spotIndex)

        -- Water the plant
        DebugPrint(('Worker #%s watering at spot %s'):format(workerId, spotIndex))
        TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_GARDENER_PLANT', 0, true)
        Wait(Config.PlantTime)
        ClearPedTasks(ped)
        Wait(500)

        print('[WeedWorkers] CLIENT: Worker #' .. workerId .. ' finished watering at spot ' .. spotIndex)

        if worker.status ~= 'planting' then break end

        print('[WeedWorkers] CLIENT: Worker #' .. workerId .. ' starting to fertilize at spot ' .. spotIndex)

        -- Fertilize the plant
        DebugPrint(('Worker #%s fertilizing at spot %s'):format(workerId, spotIndex))
        TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_GARDENER_PLANT', 0, true)
        Wait(Config.PlantTime)
        ClearPedTasks(ped)
        Wait(500)

        print('[WeedWorkers] CLIENT: Worker #' .. workerId .. ' finished fertilizing at spot ' .. spotIndex)

        spotIndex = spotIndex + 1
        Wait(1000)
    end
end

local function StartPlanting(workerId)
    local worker = Workers[workerId]
    if not worker then return end

    if worker.status == 'planting' then
        lib.notify({
            title = 'Worker',
            description = 'Worker is already planting',
            type = 'error'
        })
        return
    end

    worker.status = 'planting'
    FreezeEntityPosition(worker.ped, false)

    lib.notify({
        title = 'Worker',
        description = 'Worker started planting',
        type = 'success'
    })

    TriggerServerEvent('weedworkers:startJob', workerId)

    CreateThread(function()
        PlantingThread(workerId)
    end)
end

RegisterNetEvent(
    'weedworkers:client:createWorker',
    function(workerId, fieldId)

        if Workers[workerId] then
            return
        end

        RequestModel(Config.WorkerPed)

        while not HasModelLoaded(Config.WorkerPed) do
            Wait(0)
        end

        local spawnCoords = Config.WorkerSpawnCoords
        local ped = CreatePed(
            4,
            Config.WorkerPed,
            spawnCoords.x,
            spawnCoords.y,
            spawnCoords.z,
            0.0,
            false,
            false
        )

        FreezeEntityPosition(ped, true)
        SetEntityInvincible(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)

        Workers[workerId] = {
            ped = ped,
            status = 'idle',
            currentSpot = nil,
            fieldId = fieldId or 1
        }

        print(('[WeedWorkers] Created worker ped #%s'):format(workerId))

        exports.ox_target:addLocalEntity(ped, {
            {
                name = 'start_job',
                icon = 'fa-solid fa-seedling',
                label = 'Start Planting',
                onSelect = function()
                    StartPlanting(workerId)
                end
            },
            {
                name = 'give_supplies',
                icon = 'fa-solid fa-box',
                label = 'Give Supplies',
                onSelect = function()
                    print(('[WeedWorkers] CLIENT: Give Supplies selected for worker #%s'):format(workerId))

                    local input = lib.inputDialog('Give Supplies', {
                        { type = 'number', label = 'Quantity', description = 'How many sets of supplies to give', default = 1, min = 1, max = 50 }
                    })

                    if not input then
                        return
                    end

                    local quantity = input[1]
                    print(('[WeedWorkers] CLIENT: Quantity selected: %s'):format(quantity))

                    local success, result = lib.callback.await('weedworkers:giveSupplies', false, workerId, quantity)
                    print(('[WeedWorkers] CLIENT: giveSupplies callback returned - success: %s, result: %s'):format(tostring(success), tostring(result)))
                    if success then
                        lib.notify({
                            title = 'Supplies Added',
                            description = result,
                            type = 'success'
                        })
                    else
                        lib.notify({
                            title = 'Error',
                            description = result,
                            type = 'error'
                        })
                    end
                end
            },
            {
                name = 'harvest',
                icon = 'fa-solid fa-sickle',
                label = 'Harvest',
                onSelect = function()
                    lib.notify({
                        title = 'Harvest',
                        description = 'Harvest system coming soon',
                        type = 'inform'
                    })
                end
            }
        })

        print(('[WeedWorkers] Created worker ped #%s'):format(workerId))

    end
)

RegisterNetEvent('weedworkers:client:stopPlanting', function(workerId)
    local worker = Workers[workerId]
    if not worker then return end

    worker.status = 'idle'
    FreezeEntityPosition(worker.ped, true)
    ClearPedTasks(worker.ped)
end)

RegisterNetEvent('weedworkers:client:deleteWorker', function(workerId)
    local worker = Workers[workerId]
    if not worker then return end

    if worker.ped then
        DeleteEntity(worker.ped)
    end

    Workers[workerId] = nil

    DebugPrint(('Deleted worker ped #%s'):format(workerId))
end)

-- Worker AI for tending to plants
local WorkerAIThreads = {}

RegisterNetEvent('weedworkers:client:workerStartTending', function(workerId, plants)
    local worker = Workers[workerId]
    if not worker or not worker.ped then return end

    print(('[WeedWorkers] Starting worker AI for worker #%s'):format(workerId))

    -- Stop existing thread if running
    if WorkerAIThreads[workerId] then
        WorkerAIThreads[workerId] = nil
    end

    -- Start new AI thread
    WorkerAIThreads[workerId] = CreateThread(function()
        local plantList = {}
        for _, plant in pairs(plants) do
            if plant.stage < 3 then
                table.insert(plantList, plant)
            end
        end

        local currentIndex = 1

        while #plantList > 0 and Workers[workerId] and Workers[workerId].status == 'tending' do
            local plant = plantList[currentIndex]

            if not Plants[plant.id] or Plants[plant.id].stage >= 3 then
                -- Plant is gone or fully grown, remove from list
                table.remove(plantList, currentIndex)
                if currentIndex > #plantList then
                    currentIndex = 1
                end
                Wait(1000)
                goto continue
            end

            -- Walk to plant
            local plantCoords = vector3(plant.x, plant.y, plant.z)
            TaskGoToCoordAnyMeans(worker.ped, plantCoords.x, plantCoords.y, plantCoords.z, 1.0, 0, 0, 786603, 0)

            -- Wait until ped arrives
            local arrived = false
            local timeout = 0
            while not arrived and timeout < 100 do
                local pedCoords = GetEntityCoords(worker.ped)
                local distance = #(pedCoords - plantCoords)
                if distance < 1.5 then
                    arrived = true
                end
                Wait(500)
                timeout = timeout + 1
            end

            if arrived then
                -- Perform tending animation
                ClearPedTasks(worker.ped)
                TaskStartScenarioInPlace(worker.ped, 'WORLD_HUMAN_GARDENER_PLANT', 0, true)
                Wait(3000) -- Tend for 3 seconds
                ClearPedTasks(worker.ped)

                print(('[WeedWorkers] Worker #%s tended to plant #%s'):format(workerId, plant.id))
            end

            -- Move to next plant
            currentIndex = currentIndex + 1
            if currentIndex > #plantList then
                currentIndex = 1
                Wait(2000) -- Short break between cycles
            end

            ::continue::
        end

        print(('[WeedWorkers] Worker AI stopped for worker #%s'):format(workerId))
        WorkerAIThreads[workerId] = nil
    end)
end)

RegisterNetEvent('weedworkers:client:workerGoIdle', function(workerId)
    local worker = Workers[workerId]
    if not worker then return end

    print(('[WeedWorkers] Stopping worker AI for worker #%s'):format(workerId))

    worker.status = 'idle'

    -- Stop AI thread
    WorkerAIThreads[workerId] = nil

    -- Clear tasks and freeze at current position
    if worker.ped then
        ClearPedTasks(worker.ped)
        FreezeEntityPosition(worker.ped, true)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end

    DebugPrint('Resource stopping, cleaning up...')

    for workerId, worker in pairs(Workers) do
        if worker.ped then
            DeleteEntity(worker.ped)
        end
    end

    for plantId, plantProp in pairs(PlantProps) do
        if plantProp.prop then
            DeleteObject(plantProp.prop)
        end
    end

    Workers = {}
    PlantProps = {}

    DebugPrint('Cleanup complete')
end)