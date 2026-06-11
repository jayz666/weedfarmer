# QB-WeedWorker Admin Guide

## Chat Commands

All commands are restricted to admin groups defined in config.

### `/weedstats`
View global weed worker statistics (total workers, plants, active planting, ready plants)

### `/weedgiveworker [playerId]`
Give a free worker to a player
- Example: `/weedgiveworker 5`

### `/weedgrowth [multiplier]`
Set global growth speed multiplier
- 1.0 = normal speed
- 2.0 = 2x faster
- 0.5 = 2x slower
- Example: `/weedgrowth 2.0`

### `/weedprice [multiplier]`
Set global hire price multiplier
- 1.0 = normal price
- 0.5 = half price
- 2.0 = double price
- Example: `/weedprice 0.5`

### `/weedadvance [plantId]`
Advance a plant to the next growth stage
- Example: `/weedadvance 10`

### `/weeddeleteplant [plantId]`
Delete a plant by ID
- Example: `/weeddeleteplant 10`

### `/weeddeleteworker [workerId]`
Delete a worker by ID
- Example: `/weeddeleteworker 5`

### `/weedresetplayer [playerId]`
Reset all weed worker progress for a player (deletes all workers and plants)
- Example: `/weedresetplayer 5`

### `/weedclearplants [playerId]`
Clear all plants for a specific player
- Example: `/weedclearplants 5`

### `/weedaddsupply [workerId] [item] [amount]`
Add supplies to a worker's stash
- Example: `/weedaddsupply 5 weed_skunk_seed 10`

## Permission System

Admin commands are restricted to specific user groups defined in `config.lua`:

```lua
Config.Admin = {
    AllowedGroups = {
        'admin',
        'superadmin',
        'god'
    },
    GrowthMultiplier = 1.0,
    HirePriceMultiplier = 1.0
}
```

Add your admin groups to the `AllowedGroups` table.

## Admin Callbacks

All admin callbacks return:
- On success: `true, result` (or just the result)
- On failure: `false, error_message`

### Worker Management

#### Get All Workers
```lua
local workers = lib.callback.await('weedworkers:admin:getAllWorkers', false)
```
Returns all workers in the database.

#### Get Player Workers
```lua
local workers = lib.callback.await('weedworkers:admin:getPlayerWorkers', false, targetId)
```
Returns all workers for a specific player.

#### Delete Worker
```lua
local success, result = lib.callback.await('weedworkers:admin:deleteWorker', false, workerId)
```
Deletes a worker by ID.

#### Reset Worker
```lua
local success, result = lib.callback.await('weedworkers:admin:resetWorker', false, workerId)
```
Resets worker to idle status, level 1, 0 experience.

#### Give Worker
```lua
local success, workerId = lib.callback.await('weedworkers:admin:giveWorker', false, targetId)
```
Gives a free worker to a player.

### Plant Management

#### Get All Plants
```lua
local plants = lib.callback.await('weedworkers:admin:getAllPlants', false)
```
Returns all plants in the database.

#### Get Player Plants
```lua
local plants = lib.callback.await('weedworkers:admin:getPlayerPlants', false, targetId)
```
Returns all plants for a specific player.

#### Delete Plant
```lua
local success, result = lib.callback.await('weedworkers:admin:deletePlant', false, plantId)
```
Deletes a plant by ID.

#### Advance Plant
```lua
local success, result = lib.callback.await('weedworkers:admin:advancePlant', false, plantId)
```
Advances plant to next growth stage.

#### Clear Player Plants
```lua
local success, result = lib.callback.await('weedworkers:admin:clearPlayerPlants', false, targetId)
```
Deletes all plants for a specific player.

### Supply Management

#### View Worker Stash
```lua
local items = lib.callback.await('weedworkers:admin:viewWorkerStash', false, workerId)
```
Returns items in a worker's supply stash.

#### Add Worker Supplies
```lua
local success, result = lib.callback.await('weedworkers:admin:addWorkerSupplies', false, workerId, item, amount)
```
Adds items to a worker's supply stash.

#### Remove Worker Supplies
```lua
local success, result = lib.callback.await('weedworkers:admin:removeWorkerSupplies', false, workerId, item, amount)
```
Removes items from a worker's supply stash.

### Player Management

#### Get Player Data
```lua
local data = lib.callback.await('weedworkers:admin:getPlayerData', false, targetId)
```
Returns comprehensive player data including workers and plants.

#### Reset Player Progress
```lua
local success, result = lib.callback.await('weedworkers:admin:resetPlayerProgress', false, targetId)
```
Resets all weed worker progress for a player (deletes workers and plants).

#### Search Player
```lua
local players = lib.callback.await('weedworkers:admin:searchPlayer', false, searchTerm)
```
Searches for players by citizenid or name.

### Statistics

#### Get Statistics
```lua
local stats = lib.callback.await('weedworkers:admin:getStatistics', false)
```
Returns global statistics:
- `totalWorkers` - Total workers in database
- `totalPlants` - Total plants in database
- `activePlanting` - Workers currently planting
- `readyPlants` - Plants at max growth stage

### Global Settings

#### Set Growth Multiplier
```lua
local success, result = lib.callback.await('weedworkers:admin:setGrowthMultiplier', false, multiplier)
```
Sets global growth speed multiplier (1.0 = normal, 2.0 = 2x faster, 0.5 = 2x slower).

#### Set Hire Price Multiplier
```lua
local success, result = lib.callback.await('weedworkers:admin:setHirePriceMultiplier', false, multiplier)
```
Sets global hire price multiplier (1.0 = normal, 0.5 = half price, 2.0 = double price).

#### Get Settings
```lua
local settings = lib.callback.await('weedworkers:admin:getSettings', false)
```
Returns current admin settings.

## Admin Events

### Teleport Events

#### Teleport to Worker
```lua
TriggerServerEvent('weedworkers:admin:teleportToWorker', workerId)
```
Teleports admin to worker location.

#### Teleport to Plant
```lua
TriggerServerEvent('weedworkers:admin:teleportToPlant', plantId)
```
Teleports admin to plant location.

## Example Usage

### Creating an Admin Command

```lua
-- In your admin resource or client script
RegisterCommand('weedworkers', function(source, args, rawCommand)
    if not IsAdmin(source) then return end

    local action = args[1]

    if action == 'stats' then
        local stats = lib.callback.await('weedworkers:admin:getStatistics', false)
        print('Total Workers:', stats.totalWorkers)
        print('Total Plants:', stats.totalPlants)
        print('Active Planting:', stats.activePlanting)
        print('Ready Plants:', stats.readyPlants)
    elseif action == 'give' then
        local targetId = tonumber(args[2])
        if not targetId then return end
        local success, workerId = lib.callback.await('weedworkers:admin:giveWorker', false, targetId)
        print('Gave worker #' .. workerId .. ' to player ' .. targetId)
    end
end)
```

### Creating an Admin Menu

```lua
-- Example using ox_lib context menu
local function OpenAdminMenu()
    lib.showContext('weedworkers_admin', {
        id = 'weedworkers_admin',
        title = 'Weed Workers Admin',
        options = {
            {
                title = 'View Statistics',
                event = 'weedworkers:admin:viewStats',
            },
            {
                title = 'View All Workers',
                event = 'weedworkers:admin:viewWorkers',
            },
            {
                title = 'View All Plants',
                event = 'weedworkers:admin:viewPlants',
            },
            {
                title = 'Global Settings',
                event = 'weedworkers:admin:settings',
            },
        }
    })
end
```

## Important Notes

1. **Permission Check**: All admin callbacks automatically check if the player has admin permission
2. **Database Safety**: Delete operations are permanent - use with caution
3. **Multipliers**: Growth and price multipliers affect all players globally
4. **Teleport**: Teleport events work on the client side but are server-validated
5. **Seed Tracking**: Adding/removing seeds from stashes automatically updates worker seed count

## Security Recommendations

1. Keep admin groups restricted to trusted staff
2. Log all admin actions for audit trails
3. Consider adding cooldowns to certain actions
4. Use whitelist/blacklist systems for sensitive operations
