fx_version 'cerulean'
game 'gta5'

author 'YourName'
description 'Universal Catalytic Converter Theft Script with Framework Bridge - Now with Player-Owned Vehicle Protection'
version '2.1.0'

-- =====================
-- Shared scripts
-- =====================
shared_scripts {
    'shared/config.lua',
    'shared/framework.lua'
}

-- =====================
-- Client scripts
-- =====================
client_scripts {
    'client/client.lua'
}

-- =====================
-- Server scripts
-- =====================
server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/server.lua'
}

dependencies {
    'oxmysql'
}


