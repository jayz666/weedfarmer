Workers = {}

local function DebugPrint(message)
    if Config.Debug then
        print('[WeedWorkers] ' .. message)
    end
end

local function GetWorker(workerId)
    return Workers[workerId]
end

local function CreateWorker(workerId, citizenid, fieldId)
    if Workers[workerId] then
        return Workers[workerId]
    end

    Workers[workerId] = {
        id = workerId,
        citizenid = citizenid,
        status = 'idle',
        currentPlant = nil,
        ped = nil,
        seeds = 0,
        fieldId = fieldId or 1
    }

    return Workers[workerId]
end

local function RemoveWorker(workerId)
    Workers[workerId] = nil
end

exports('GetWorker', GetWorker)
exports('CreateWorker', CreateWorker)
exports('RemoveWorker', RemoveWorker)

local function AddWorkerSeeds(workerId, amount)
    if Workers[workerId] then
        Workers[workerId].seeds = (Workers[workerId].seeds or 0) + amount
    end
end

local function SetWorkerStatus(workerId, status)
    if Workers[workerId] then
        Workers[workerId].status = status
    end
end

exports('AddWorkerSeeds', AddWorkerSeeds)
exports('SetWorkerStatus', SetWorkerStatus)

CreateThread(function()

    local result = MySQL.query.await(
        'SELECT * FROM weed_workers'
    )

    if not result then
        return
    end

    for _, worker in pairs(result) do

        if Workers[worker.id] then
            print('[WORKER LOAD] Worker #' .. worker.id .. ' already exists in memory, skipping database load')
        else
            Workers[worker.id] = {
                id = worker.id,
                citizenid = worker.citizenid,
                status = 'idle',
                currentPlant = nil,
                ped = nil,
                seeds = 0,
                fieldId = worker.field_id or 1
            }

            DebugPrint(
                ('Loaded worker #%s from database')
                :format(worker.id)
            )
        end
    end

end)

RegisterNetEvent('weedworkers:startJob', function(workerId)

    local src = source

    local worker = Workers[workerId]

    if not worker then
        TriggerClientEvent(
            'ox_lib:notify',
            src,
            {
                title = 'Worker',
                description = 'Worker not found',
                type = 'error'
            }
        )
        return
    end

    worker.status = 'planting'

    TriggerClientEvent(
        'ox_lib:notify',
        src,
        {
            title = 'Worker',
            description = 'Worker started planting.',
            type = 'success'
        }
    )

end)

-- Worker AI thread to walk around and tend to plants when seeds are exhausted
CreateThread(function()
    while true do
        Wait(3000) -- Check every 3 seconds

        for workerId, worker in pairs(Workers) do
            local seedCount = worker.seeds or 0
            local status = worker.status

            DebugPrint(('[WeedWorkers] AI Check: Worker #%s - Status: %s, Seeds: %s'):format(workerId, status, seedCount))

            -- Check if worker is idle but has seeds - set to planting
            if status == 'idle' and seedCount > 0 then
                worker.status = 'planting'
                DebugPrint('[WeedWorkers] Worker #' .. workerId .. ' has seeds, setting status to planting')
            end
        end
    end
end)