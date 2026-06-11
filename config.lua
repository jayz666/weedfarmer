Config = {}

Config.Debug = true

Config.Admin = {
    AllowedGroups = {
        'admin',
        'superadmin',
        'god'
    },
    GrowthMultiplier = 1.0,
    HirePriceMultiplier = 1.0
}

Config.HirePrice = 500

Config.MaxWorkersPerPlayer = 1

Config.MaxPlantsPerWorker = 50

Config.PlantTime = 5000

Config.GrowthStageTime = 600000

Config.WorkerPed = `a_m_m_farmer_01`

Config.ForemanPed = `s_m_m_dockwork_01`

Config.SupplyStash = {
    slots = 100,
    weight = 100000
}

Config.HarvestStash = {
    slots = 100,
    weight = 100000
}

Config.RequiredItems = {
    weed_skunk_seed = 1,
    water = 1,
    weed_nutrition = 1
}

Config.HarvestRewards = {
    weed_bud = {
        min = 5,
        max = 12
    }
}

Config.Foreman = {
    coords = vec4(628.48, 6502.71, 28.71, 235.07)
}

Config.WorkerSpawnCoords = vec3(622.37, 6499.55, 28.5)

Config.PlantProps = {
    [1] = `shoe_shuffler_prop_weed_01_small_yellow_01a`,      -- Small
    [2] = `shoe_shuffler_prop_weed_med_yellow_01a`,      -- Medium
    [3] = `shoe_shuffler_prop_weed_lrg_yellow_01a`       -- Large (Ready)
}

Config.Fields = {
    {
        name = "Sandy Farm",

        center = vec3(674.48, 6469.45, 29.23),

        spots = {

           vec3(633.13, 6493.47, 28.86),
           vec3(626.97, 6489.16, 29.52),
           vec3(631.45, 6490.78, 29.23),
           vec3(629.82, 6492.34, 29.01),
           vec3(635.67, 6491.23, 28.95),
           vec3(630.23, 6488.45, 29.34),
           vec3(634.89, 6492.67, 28.89),
           vec3(628.56, 6491.02, 29.12),
           vec3(632.34, 6489.87, 29.05),
           vec3(627.89, 6490.45, 29.28),
           vec3(633.67, 6491.98, 28.92),
           vec3(636.23, 6490.12, 28.85),
           vec3(637.89, 6492.34, 28.91),
           vec3(639.45, 6490.78, 28.88),
           vec3(641.12, 6492.56, 28.95),
           vec3(642.78, 6490.99, 28.92)
           


        }
    }
}