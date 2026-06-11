local foreman

CreateThread(function()

    RequestModel(Config.ForemanPed)

    while not HasModelLoaded(Config.ForemanPed) do
        Wait(100)
    end

    foreman = CreatePed(
        0,
        Config.ForemanPed,
        Config.Foreman.coords.x,
        Config.Foreman.coords.y,
        Config.Foreman.coords.z - 1.0,
        Config.Foreman.coords.w,
        false,
        false
    )

    FreezeEntityPosition(foreman, true)
    SetEntityInvincible(foreman, true)
    SetBlockingOfNonTemporaryEvents(foreman, true)

    exports.ox_target:addLocalEntity(foreman, {
        {
            name = 'hire_worker',
            icon = 'fa-solid fa-user',
            label = 'Hire Worker',
            onSelect = function()
                local success, result = lib.callback.await('weedworkers:hireWorker', false)
                if success then
                    lib.notify({
                        title = 'Worker Hired',
                        description = ('Worker #%s hired'):format(result),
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
            name = 'view_workers',
            icon = 'fa-solid fa-list',
            label = 'View Workers',
            onSelect = function()
                local workers = lib.callback.await('weedworkers:getWorkers', false)
                if #workers == 0 then
                    lib.notify({
                        title = 'No Workers',
                        description = 'You have no hired workers',
                        type = 'inform'
                    })
                    return
                end

                local workerList = ''
                for _, worker in ipairs(workers) do
                    workerList = workerList .. ('Worker #%s - %s\n'):format(worker.id, worker.status)
                end

                lib.notify({
                    title = 'Your Workers',
                    description = workerList,
                    type = 'inform'
                })
            end
        },
        {
            name = 'sack_worker',
            icon = 'fa-solid fa-user-minus',
            label = 'Sack Worker',
            onSelect = function()
                local input = lib.inputDialog('Sack Worker', {
                    { type = 'number', label = 'Worker ID', required = true }
                })

                if not input then
                    return
                end

                local workerId = input[1]
                local success, result = lib.callback.await('weedworkers:sackWorker', false, workerId)

                if success then
                    lib.notify({
                        title = 'Worker Sacked',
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
        }
    })

end)