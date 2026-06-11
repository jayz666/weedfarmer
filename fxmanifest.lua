fx_version 'cerulean'
game 'gta5'

lua54 'yes'

author 'moorgaming'
description 'NPC Weed Workers for Qbox'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client/main.lua',
    'client/peds.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',

    'server/main.lua',
    'server/workers.lua',
    'server/plants.lua',
    'server/stashes.lua',
    'server/admin.lua'
}

dependencies {
    'qbx_core',
    'ox_lib',
    'ox_target',
    'ox_inventory',
    'oxmysql'
}