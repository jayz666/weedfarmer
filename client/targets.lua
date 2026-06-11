CreateThread(function()

    while not foreman do
        Wait(500)
    end

    exports.ox_target:addLocalEntity(foreman, {
        {
            name = 'hire_worker',

            icon = 'fa-solid fa-user',

            label = 'Hire Worker',

            onSelect = function()

                local success, result =
                    lib.callback.await(
                        'weedworkers:hireWorker',
                        false
                    )

                if success then

                    lib.notify({
                        title = 'Worker Hired',
                        description =
                            ('Worker #%s hired')
                            :format(result),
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