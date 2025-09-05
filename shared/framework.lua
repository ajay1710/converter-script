Framework = {}
Framework.type = nil
Framework.core = nil

-- Framework detection and initialization
CreateThread(function()
    if GetResourceState('qbx_core') == 'started' then
        Framework.type = "qbox"
        -- QBox doesn't use a core object like QBCore, it uses direct exports
        Framework.core = exports.qbx_core
        print("^2[Converter]^7 Framework detected: Qbox (ox_target + ox_inventory)")
    elseif GetResourceState('qb-core') == 'started' then
        Framework.type = "qbcore"
        Framework.core = exports['qb-core']:GetCoreObject()
        print("^2[Converter]^7 Framework detected: QBCore (qb-target + qb-inventory)")
    elseif GetResourceState('es_extended') == 'started' then
        Framework.type = "esx"
        Framework.core = exports['es_extended']:getSharedObject()
        print("^2[Converter]^7 Framework detected: ESX (ox_target + ps-inventory)")
    else
        print("^1[Converter]^7 No supported framework found!")
    end
end)

-- ===== PLAYER FUNCTIONS =====

-- Get Player
function Framework.GetPlayer(src)
    if Framework.type == "qbox" then
        return exports.qbx_core:GetPlayer(src)
    elseif Framework.type == "qbcore" then
        return Framework.core.Functions.GetPlayer(src)
    elseif Framework.type == "esx" then
        return Framework.core.GetPlayerFromId(src)
    end
end

-- Get Player Data
function Framework.GetPlayerData(src)
    if Framework.type == "qbox" then
        local player = Framework.GetPlayer(src)
        return player and player.PlayerData
    elseif Framework.type == "qbcore" then
        local player = Framework.GetPlayer(src)
        return player and player.PlayerData
    elseif Framework.type == "esx" then
        local player = Framework.GetPlayer(src)
        return player and player.get()
    end
end

-- Get Player Identifier
function Framework.GetPlayerIdentifier(src)
    if Framework.type == "qbox" then
        local player = Framework.GetPlayer(src)
        return player and player.PlayerData.citizenid
    elseif Framework.type == "qbcore" then
        local player = Framework.GetPlayer(src)
        return player and player.PlayerData.citizenid
    elseif Framework.type == "esx" then
        local player = Framework.GetPlayer(src)
        return player and player.identifier
    end
end

-- ===== INVENTORY FUNCTIONS =====

-- Add Item
function Framework.AddItem(src, item, amount, metadata)
    if Framework.type == "qbox" then
        -- QBox uses ox_inventory
        return exports.ox_inventory:AddItem(src, item, amount, metadata)
    elseif Framework.type == "qbcore" then
        -- QBCore uses qb-inventory
        local player = Framework.GetPlayer(src)
        if player then
            return player.Functions.AddItem(item, amount, metadata)
        end
        return false
    elseif Framework.type == "esx" then
        -- ESX uses ps-inventory
        return exports['ps-inventory']:AddItem(src, item, amount, metadata)
    end
end

-- Remove Item
function Framework.RemoveItem(src, item, amount, metadata)
    if Framework.type == "qbox" then
        -- QBox uses ox_inventory
        return exports.ox_inventory:RemoveItem(src, item, amount, metadata)
    elseif Framework.type == "qbcore" then
        -- QBCore uses qb-inventory
        local player = Framework.GetPlayer(src)
        if player then
            return player.Functions.RemoveItem(item, amount, metadata)
        end
        return false
    elseif Framework.type == "esx" then
        -- ESX uses ps-inventory
        return exports['ps-inventory']:RemoveItem(src, item, amount, metadata)
    end
end

-- Has Item
function Framework.HasItem(src, item, count, metadata)
    count = count or 1
    if Framework.type == "qbox" then
        -- QBox uses ox_inventory
        return exports.ox_inventory:Search(src, 'count', item) >= count
    elseif Framework.type == "qbcore" then
        -- QBCore uses qb-inventory
        local player = Framework.GetPlayer(src)
        if player then
            local invItem = player.Functions.GetItemByName(item)
            return invItem and invItem.amount >= count
        end
        return false
    elseif Framework.type == "esx" then
        -- ESX uses ps-inventory
        return exports['ps-inventory']:HasItem(src, item, count, metadata)
    end
end

-- Get Item Count
function Framework.GetItemCount(src, item)
    if Framework.type == "qbox" then
        -- QBox uses ox_inventory
        return exports.ox_inventory:Search(src, 'count', item)
    elseif Framework.type == "qbcore" then
        -- QBCore uses qb-inventory
        local player = Framework.GetPlayer(src)
        if player then
            local invItem = player.Functions.GetItemByName(item)
            return invItem and invItem.amount or 0
        end
        return 0
    elseif Framework.type == "esx" then
        -- ESX uses ps-inventory
        return exports['ps-inventory']:GetItemCount(src, item)
    end
end

-- Get Item Metadata
function Framework.GetItemMetadata(src, item)
    if Framework.type == "qbox" then
        -- QBox uses ox_inventory
        return exports.ox_inventory:GetItemMetadata(src, item)
    elseif Framework.type == "qbcore" then
        -- QBCore uses qb-inventory
        local player = Framework.GetPlayer(src)
        if player then
            local invItem = player.Functions.GetItemByName(item)
            return invItem and invItem.info or {}
        end
        return {}
    elseif Framework.type == "esx" then
        -- ESX uses ps-inventory
        return exports['ps-inventory']:GetItemMetadata(src, item)
    end
end

-- ===== TARGET FUNCTIONS =====

-- Add Target Entity
function Framework.AddTargetEntity(entity, options)
    if Framework.type == "qbox" then
        -- QBox uses ox_target
        return exports.ox_target:addEntity(entity, options)
    elseif Framework.type == "qbcore" then
        -- QBCore uses qb-target
        return exports['qb-target']:AddTargetEntity(entity, {
            options = options,
            distance = 2.5
        })
    elseif Framework.type == "esx" then
        -- ESX uses ox_target
        return exports.ox_target:addEntity(entity, options)
    end
end

-- Add Target Model
function Framework.AddTargetModel(models, options)
    if Framework.type == "qbox" then
        -- QBox uses ox_target
        return exports.ox_target:addModel(models, options)
    elseif Framework.type == "qbcore" then
        -- QBCore uses qb-target
        return exports['qb-target']:AddTargetModel(models, {
            options = options,
            distance = 2.5
        })
    elseif Framework.type == "esx" then
        -- ESX uses ox_target
        return exports.ox_target:addModel(models, options)
    end
end

-- Add Target Zone
function Framework.AddTargetZone(name, coords, size, options, targetOptions)
    if Framework.type == "qbox" then
        -- QBox uses ox_target
        return exports.ox_target:addZone(name, coords, size, options, targetOptions)
    elseif Framework.type == "qbcore" then
        -- QBCore uses qb-target
        return exports['qb-target']:AddBoxZone(name, coords, size.x, size.y, targetOptions)
    elseif Framework.type == "esx" then
        -- ESX uses ox_target
        return exports.ox_target:addZone(name, coords, size, options, targetOptions)
    end
end

-- Remove Target Entity
function Framework.RemoveTargetEntity(entity)
    if Framework.type == "qbox" then
        -- QBox uses ox_target
        return exports.ox_target:removeEntity(entity)
    elseif Framework.type == "qbcore" then
        -- QBCore uses qb-target
        return exports['qb-target']:RemoveTargetEntity(entity)
    elseif Framework.type == "esx" then
        -- ESX uses ox_target
        return exports.ox_target:removeEntity(entity)
    end
end

-- Remove Target Zone
function Framework.RemoveTargetZone(name)
    if Framework.type == "qbox" then
        -- QBox uses ox_target
        return exports.ox_target:removeZone(name)
    elseif Framework.type == "qbcore" then
        -- QBCore uses qb-target
        return exports['qb-target']:RemoveZone(name)
    elseif Framework.type == "esx" then
        -- ESX uses ox_target
        return exports.ox_target:removeZone(name)
    end
end

-- ===== NOTIFICATION FUNCTIONS =====

-- Notify (Universal ox_lib)
function Framework.Notify(src, title, msg, msgType, duration)
    if not IsDuplicityVersion() then return end -- Only run on server

    if GetResourceState('ox_lib') == 'started' then
        TriggerClientEvent('ox_lib:notify', src, {
            title = title,
            description = msg,
            type = msgType or 'inform',
            duration = duration or 5000
        })
    else
        -- Fallback to framework-specific notifications
        if Framework.type == "qbcore" then
            TriggerClientEvent('QBCore:Notify', src, msg, msgType or 'primary')
        elseif Framework.type == "qbox" then
            TriggerClientEvent('qbx_core:notify', src, msg, msgType or 'primary')
        elseif Framework.type == "esx" then
            TriggerClientEvent('esx:showNotification', src, msg)
        end
    end
end

-- ===== PROGRESS FUNCTIONS =====

-- Progress Bar (Universal ox_lib)
function Framework.Progress(src, options, cb)
    if GetResourceState('ox_lib') == 'started' then
        if IsDuplicityVersion() then -- Server side
            return exports.ox_lib:progressBar({
                source = src,
                duration = options.duration,
                label = options.label,
                useWhileDead = options.useWhileDead or false,
                canCancel = options.canCancel or true,
                anim = options.anim,
                prop = options.prop,
                disable = options.disable
            }, cb)
        else -- Client side
            return exports.ox_lib:progressBar({
                duration = options.duration,
                label = options.label,
                useWhileDead = options.useWhileDead or false,
                canCancel = options.canCancel or true,
                anim = options.anim,
                prop = options.prop,
                disable = options.disable
            }, cb)
        end
    else
        -- Fallback to framework-specific progress
        if IsDuplicityVersion() then -- Only run on server
            if Framework.type == "qbcore" then
                TriggerClientEvent('QBCore:Progress', src, options.duration, options.label, cb)
            elseif Framework.type == "qbox" then
                TriggerClientEvent('qbx_core:progress', src, options.duration, options.label, cb)
            elseif Framework.type == "esx" then
                TriggerClientEvent('esx:showProgressBar', src, options.duration, options.label, cb)
            end
        end
    end
end

-- ===== MONEY FUNCTIONS =====

-- Add Money
function Framework.AddMoney(src, account, amount, reason)
    if Framework.type == "qbox" then
        local player = Framework.GetPlayer(src)
        if player then
            player.Functions.AddMoney(account, amount, reason)
            return true
        end
    elseif Framework.type == "qbcore" then
        local player = Framework.GetPlayer(src)
        if player then
            player.Functions.AddMoney(account, amount, reason)
            return true
        end
    elseif Framework.type == "esx" then
        local player = Framework.GetPlayer(src)
        if player then
            player.addAccountMoney(account, amount)
            return true
        end
    end
    return false
end

-- Remove Money
function Framework.RemoveMoney(src, account, amount, reason)
    if Framework.type == "qbox" then
        local player = Framework.GetPlayer(src)
        if player then
            return player.Functions.RemoveMoney(account, amount, reason)
        end
    elseif Framework.type == "qbcore" then
        local player = Framework.GetPlayer(src)
        if player then
            return player.Functions.RemoveMoney(account, amount, reason)
        end
    elseif Framework.type == "esx" then
        local player = Framework.GetPlayer(src)
        if player then
            return player.removeAccountMoney(account, amount)
        end
    end
    return false
end

-- Get Money
function Framework.GetMoney(src, account)
    if Framework.type == "qbox" then
        local player = Framework.GetPlayer(src)
        if player then
            return player.Functions.GetMoney(account)
        end
    elseif Framework.type == "qbcore" then
        local player = Framework.GetPlayer(src)
        if player then
            return player.Functions.GetMoney(account)
        end
    elseif Framework.type == "esx" then
        local player = Framework.GetPlayer(src)
        if player then
            return player.getAccount(account).money
        end
    end
    return 0
end

-- ===== UTILITY FUNCTIONS =====

-- Get Framework Type
function Framework.GetType()
    return Framework.type
end

-- Is Framework Ready
function Framework.IsReady()
    return Framework.type ~= nil and Framework.core ~= nil
end

-- Get Core Object
function Framework.GetCore()
    return Framework.core
end

-- Count Online Police Officers
function Framework.GetPoliceCount()
    local count = 0
    local players = GetPlayers()

    for _, playerId in pairs(players) do
        local src = tonumber(playerId)
        local player = Framework.GetPlayer(src)
        if player then
            local job = nil
            if Framework.type == "esx" then
                job = player.job.name
            else
                -- QB and QBox
                job = player.PlayerData.job.name
            end

            if job == "police" then
                count = count + 1
            end
        end
    end

    return count
end

-- ===== VEHICLE FUNCTIONS =====

-- Check if vehicle is owned by a player
function Framework.IsVehicleOwned(plate)
    if not plate then return false end

    if Framework.type == "qbox" then
        -- QBox uses qbx_vehicles
        if GetResourceState('qbx_vehicles') == 'started' then
            local vehicleId = exports.qbx_vehicles:GetVehicleIdByPlate(plate)
            return vehicleId ~= nil
        end
    elseif Framework.type == "qbcore" then
        -- QBCore: try known resources safely, some versions don't export IsVehicleOwned
        local owned = nil

        -- check qb-vehicleshop
        if GetResourceState('qb-vehicleshop') == 'started' then
            print('[DEBUG] qb-vehicleshop is started, trying IsVehicleOwned for plate: ' .. plate)
            local ok, result = pcall(function()
                return exports['qb-vehicleshop']:IsVehicleOwned(plate)
            end)
            if ok then
                print('[DEBUG] qb-vehicleshop returned:', result)
                owned = result
            else
                print('[DEBUG] qb-vehicleshop call failed')
            end
        else
            print('[DEBUG] qb-vehicleshop not running')
        end

        -- check qb-garage if still unknown
        if owned == nil and GetResourceState('qb-garage') == 'started' then
            print('[DEBUG] qb-garage is started, trying IsVehicleOwned for plate: ' .. plate)
            local ok, result = pcall(function()
                return exports['qb-garage']:IsVehicleOwned(plate)
            end)
            if ok then
                print('[DEBUG] qb-garage returned:', result)
                owned = result
            else
                print('[DEBUG] qb-garage call failed')
            end
        else
            if owned == nil then
                print('[DEBUG] qb-garage not running or skipped')
            end
        end

        if owned ~= nil then
            print('[DEBUG] Vehicle ownership result:', owned)
            return owned
        else
            print('[DEBUG] Vehicle ownership could not be determined')
        end
    elseif Framework.type == "esx" then
        -- ESX uses esx_vehicleshop or esx_garage
        if GetResourceState('esx_vehicleshop') == 'started' then
            return exports['esx_vehicleshop']:IsVehicleOwned(plate)
        elseif GetResourceState('esx_garage') == 'started' then
            return exports['esx_garage']:IsVehicleOwned(plate)
        end
    end

    -- Fallback: Check database directly (this is a generic approach)
    -- You may need to adjust this based on your specific vehicle system
    if GetResourceState('oxmysql') == 'started' then
        -- Prefer synchronous await API when available
        local sql = 'SELECT 1 FROM player_vehicles WHERE REPLACE(plate, " ", "") = ? LIMIT 1'
        if MySQL and MySQL.scalar and MySQL.scalar.await then
            local result = MySQL.scalar.await(sql, { plate })
            print('[DEBUG] oxmysql fallback used, plate match result: ' .. tostring(result ~= nil))
            return result ~= nil
        else
            local result = exports.oxmysql:scalar(sql, { plate })
            print('[DEBUG] oxmysql export fallback used, plate match result: ' .. tostring(result ~= nil))
            return result ~= nil
        end
    elseif GetResourceState('mysql-async') == 'started' then
        local sql = 'SELECT 1 FROM player_vehicles WHERE REPLACE(plate, " ", "") = @plate LIMIT 1'
        if MySQL and MySQL.Sync and MySQL.Sync.fetchScalar then
            local result = MySQL.Sync.fetchScalar(sql, { ['@plate'] = plate })
            print('[DEBUG] mysql-async fallback used, plate match result: ' .. tostring(result ~= nil))
            return result ~= nil
        else
            local result = MySQL.scalar.await('SELECT 1 FROM player_vehicles WHERE REPLACE(plate, " ", "") = ?', { plate })
            print('[DEBUG] mysql-async alt fallback used, plate match result: ' .. tostring(result ~= nil))
            return result ~= nil
        end
    end

    -- If no database system is available, assume vehicle is not owned
    return false
end

-- ===== EXPORT FUNCTIONS =====

-- Export the framework for use in other resources
exports('GetFramework', function()
    return Framework
end)

exports('IsVehicleOwned', Framework.IsVehicleOwned)
