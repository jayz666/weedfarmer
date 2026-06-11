# QB-WeedWorker

NPC Weed Workers for Qbox - A FiveM resource that allows players to hire NPC workers to automate weed farming.

## Features

- **Hire Workers** - Hire NPC workers through the foreman to plant and manage weed crops
- **Worker Management** - View your hired workers and sack them when needed
- **Supply System** - Give workers supplies (seeds, water, nutrition) to enable planting
- **Automated Planting** - Workers automatically move to planting spots and plant crops
- **Plant Growth** - Plants grow over time through a staged system
- **Inventory Integration** - Uses ox_inventory for item management
- **Target System** - Uses ox_target for all NPC interactions

## Requirements

- Qbox/QBCore
- ox_lib
- ox_target
- ox_inventory
- oxmysql

## Installation

1. Place `qb-weedworker` in your server's `resources` directory
2. Run the SQL file `installme.sql` in your database
3. Add `ensure qb-weedworker` to your server.cfg
4. Restart your server

## Configuration

Edit `config.lua` to customize:

```lua
Config.HirePrice = 500              -- Cost to hire a worker
Config.MaxWorkersPerPlayer = 3      -- Maximum workers per player
Config.MaxPlantsPerWorker = 50       -- Maximum plants per worker
Config.PlantTime = 10000            -- Time to plant at each spot (ms)
Config.HarvestTime = 10000          -- Time to harvest (ms)
Config.WorkerPed = `a_m_m_farmer_01` -- Worker ped model
Config.ForemanPed = `s_m_m_dockwork_01` -- Foreman ped model

Config.RequiredItems = {
    weed_skunk_seed = 1,             -- Seeds required
    water = 1,                       -- Water required
    weed_nutrition = 1               -- Nutrition required
}

Config.HarvestRewards = {
    weed_bud = {
        min = 5,                     -- Minimum buds per harvest
        max = 12                     -- Maximum buds per harvest
    }
}
```

## Usage

### Hiring a Worker

1. Go to the foreman NPC location (configured in Config.Foreman)
2. Target the foreman and select "Hire Worker"
3. Pay the hire price (default $500)
4. The worker will spawn at the field location

### Managing Workers

- **View Workers** - Target the foreman and select "View Workers" to see your hired workers
- **Sack Worker** - Target the foreman, select "Sack Worker", and enter the Worker ID to fire them

### Giving Supplies

1. Ensure you have the required items in your inventory (weed_skunk_seed, water, weed_nutrition)
2. Target your worker and select "Give Supplies"
3. Items will be transferred to the worker's supply stash

### Starting Planting

1. Give supplies to your worker
2. Target the worker and select "Start Planting"
3. The worker will automatically:
   - Unfreeze and move to planting spots
   - Play planting animation at each spot
   - Create plant records in the database
   - Continue through all spots then return to idle

### Planting Spots

Planting spots are configured in `Config.Fields`. Each field has a center coordinate and multiple planting spots where workers will plant crops.

## Recent Updates

### Fixed Issues
- **Target System** - Fixed ox_target integration by moving target logic into peds.lua where the foreman variable is defined
- **Resource Name** - Fixed export calls to use correct resource name (`qb-weedworker` instead of `weed_workers`)
- **Worker Spawning** - Added worker ped spawning after hiring with proper entity settings
- **Worker Table** - Added worker to server-side Workers table after hiring to prevent "worker not found" errors
- **Ground Position** - Fixed worker ped being half in ground by removing Z offset
- **Item Names** - Updated required items to use `weed_skunk_seed` and `weed_nutrition`

### New Features
- **View Workers** - Added ability to view hired workers through foreman menu
- **Sack Worker** - Added ability to fire workers with Worker ID input
- **Give Supplies** - Implemented supply system that checks inventory and transfers items to worker stash
- **Planting Logic** - Implemented full automated planting system:
  - Worker movement to planting spots
  - Planting animations
  - Plant creation in database
  - Automatic progression through all spots

## Database Tables

### weed_workers
Stores hired workers with their status and ownership.

### weed_plants
Stores planted crops with growth stage and location data.

### weed_worker_logs
Logs worker actions for tracking purposes.

## Support

For issues or questions, contact the script author.

## Credits

Script by moorgaming
