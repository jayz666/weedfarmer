local function RegisterWorkerStashes(workerId)

    exports.ox_inventory:RegisterStash(
        ('weedworker_supply_%s'):format(workerId),
        ('Worker Supply %s'):format(workerId),
        Config.SupplyStash.slots,
        Config.SupplyStash.weight
    )

    exports.ox_inventory:RegisterStash(
        ('weedworker_harvest_%s'):format(workerId),
        ('Worker Harvest %s'):format(workerId),
        Config.HarvestStash.slots,
        Config.HarvestStash.weight
    )

end

exports('RegisterWorkerStashes', RegisterWorkerStashes)