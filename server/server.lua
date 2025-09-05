-- Converter Server Script
-- Uses Framework bridge for universal compatibility

local vehicleConverters = {}

-- Track cuts and cooldowns per player
local playerCuts = {}

-- Police status - will be checked live when needed

-- Framework helper
local function getPlayerJob(src)
    local player = Framework.GetPlayer(src)
    if not player then return nil end
    
    if Framework.GetType() == "esx" then
        return player.job.name
    else
        -- QB and QBox
        return player.PlayerData.job.name
    end
end

-- Function to check if enough police are online (live check)
local function hasEnoughPolice()
    local policeCount = Framework.GetPoliceCount()
    local minPolice = Config.PoliceAlert.minPolice or 0
    return policeCount >= minPolice
end

-- Event: Check vehicle ownership (called from client)
RegisterNetEvent('converter:checkVehicleOwnership', function(plate, action)
    local src = source
    if not plate or not action then
        Framework.Notify(src, "Error", "Invalid plate or action.", "error")
        return
    end
    
    local isOwned = Framework.IsVehicleOwned(plate)
    if src and src > 0 then
        TriggerClientEvent('converter:vehicleOwnershipResult', src, isOwned, action, plate)
    end
end)

-- Event: Check police status (called from client)
RegisterNetEvent('converter:checkPolice', function()
    local src = source
    if not src or src == 0 then return end
    local hasPolice = hasEnoughPolice()
    TriggerClientEvent('converter:policeStatus', src, hasPolice)
end)

-- Event: Check if vehicle has converter
RegisterNetEvent('converter:checkConverter', function(plate)
    local src = source
    if not src or src == 0 or not plate then
        if src and src ~= 0 then
            Framework.Notify(src, "Error", "Invalid plate.", "error")
        end
        return
    end

    if vehicleConverters[plate] == nil then
        -- If never touched before, assume it HAS converter
        vehicleConverters[plate] = true
    end

    if vehicleConverters[plate] then
        Framework.Notify(src, "Converter Found", "This vehicle has a converter.", "success")
    else
        Framework.Notify(src, "No Converter", "No converter found.", "error")
    end
end)

-- Event: Try to cut converter
RegisterNetEvent('converter:cutConverter', function(plate, netId)
    local src = source
    local item = Config.Inventory.converterItem
    
    -- Validate source before using it
    if not src or src == 0 then return end
    
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return end
    local coords = GetEntityCoords(ped)

    -- Ensure valid plate
    if not plate or not src or src == 0 then
        if src and src > 0 then
            Framework.Notify(src, "Error", "Invalid vehicle plate.", "error")
        end
        return
    end

    

    -- Enforce player-owned vehicle protection on server as well
    if Config.VehicleProtection and Config.VehicleProtection.protectPlayerOwned then
        if Framework.IsVehicleOwned(plate) then
            Framework.Notify(src, "Protected Vehicle", Config.VehicleProtection.protectMessage or "You cannot cut this vehicle.", "error")
            return
        end
    end

    -- Police check and cooldown check are now handled on client side before progress bar

    -- If vehicle never checked before, assume it has converter
    local keyPlate = (plate and plate:gsub("%s+", "")) or plate
    if vehicleConverters[keyPlate] == nil then
        vehicleConverters[keyPlate] = true
    end

    -- If already cut
    if vehicleConverters[keyPlate] == false then
        Framework.Notify(src, "No Converter", "No converter found.", "error")
        return
    end

    -- Mark converter removed
    vehicleConverters[keyPlate] = false

    -- Give converter item
    if Framework.AddItem(src, item, 1) then
        Framework.Notify(src, "Success", "You cut the converter and got an item!", "success")

        -- Saw durability / usage
        local sawCount = Framework.GetItemCount(src, Config.Inventory.sawItem)
        if sawCount > 0 then
            if Framework.GetType() == "qbox" then
                -- QBox uses ox_inventory with durability
                local saw = exports.ox_inventory:Search(src, 'slots', Config.Inventory.sawItem)
                if saw and #saw > 0 then
                    local slot = saw[1].slot
                    local metadata = saw[1].metadata or {}
                    local durability = (metadata.durability or 100) - Config.Inventory.sawLoss

                    if durability <= 0 then
                        Framework.RemoveItem(src, Config.Inventory.sawItem, 1)
                        Framework.Notify(src, "Saw Broken", "Your saw broke!", "error")
                    else
                        metadata.durability = durability
                        exports.ox_inventory:SetMetadata(src, slot, metadata)
                        Framework.Notify(src, "Durability", "Saw durability: " .. durability .. "%", "inform")
                    end
                end
            elseif Framework.GetType() == "qbcore" then
                -- QBCore uses qb-inventory with durability
                local player = Framework.GetPlayer(src)
                if player then
                    local saw = player.Functions.GetItemByName(Config.Inventory.sawItem)
                    if saw and saw.info and saw.info.durability then
                        local durability = saw.info.durability - Config.Inventory.sawLoss
                        
                        if durability <= 0 then
                            Framework.RemoveItem(src, Config.Inventory.sawItem, 1)
                            Framework.Notify(src, "Saw Broken", "Your saw broke!", "error")
                        else
                            -- Update durability in qb-inventory
                            saw.info.durability = durability
                            player.Functions.UpdateItem(Config.Inventory.sawItem, saw.slot, saw.info)
                            Framework.Notify(src, "Durability", "Saw durability: " .. durability .. "%", "inform")
                        end
                    else
                        -- No durability system, consume saw
                        Framework.RemoveItem(src, Config.Inventory.sawItem, 1)
                        Framework.Notify(src, "Saw Used", "You used up a saw.", "inform")
                    end
                end
            elseif Framework.GetType() == "esx" then
                -- ESX uses ps-inventory with durability
                local saw = exports['ps-inventory']:GetItemMetadata(src, Config.Inventory.sawItem)
                if saw and saw.durability then
                    local durability = saw.durability - Config.Inventory.sawLoss
                    
                    if durability <= 0 then
                        Framework.RemoveItem(src, Config.Inventory.sawItem, 1)
                        Framework.Notify(src, "Saw Broken", "Your saw broke!", "error")
                    else
                        -- Update durability
                        exports['ps-inventory']:SetItemMetadata(src, Config.Inventory.sawItem, { durability = durability })
                        Framework.Notify(src, "Durability", "Saw durability: " .. durability .. "%", "inform")
                    end
                else
                    -- No durability system, consume saw
                    Framework.RemoveItem(src, Config.Inventory.sawItem, 1)
                    Framework.Notify(src, "Saw Used", "You used up a saw.", "inform")
                end
            end
        end

        -- Vehicle smoke / sparks effect
        TriggerClientEvent('converter:vehicleEffects', -1, netId)

        -- Police alert
        for _, playerId in pairs(GetPlayers()) do
            local playerSrc = tonumber(playerId)
            if playerSrc and playerSrc > 0 then
                local job = getPlayerJob(playerSrc)
                if job == "police" then
                    TriggerClientEvent('converter:policeAlert', playerSrc, coords)
                end
            end
        end
    end
end)

-- Event: Sell converter
RegisterNetEvent('converter:sellConverter', function()
    local src = source
    local item = Config.Inventory.converterItem
    local price = Config.Inventory.sellPrice

    local count = Framework.GetItemCount(src, item)
    
    if count > 0 then
        Framework.RemoveItem(src, item, count)

        local sellCfg = Config.Sell or {}
        local rewardType = (sellCfg.rewardType or 'money'):lower()
        
        local totalCash = 0
        local receivedItems = {}
        local rewardMessages = {}

        -- Calculate money reward if enabled
        if (rewardType == 'money' or rewardType == 'both') and sellCfg.money and sellCfg.money.enabled then
            local minCash = math.max(0, tonumber(sellCfg.money.min or price or 0))
            local maxCash = math.max(minCash, tonumber(sellCfg.money.max or price or 0))
            
            for i = 1, count do
                totalCash = totalCash + math.random(minCash, maxCash)
            end

            local account = sellCfg.money.account
            if not account then
                account = (Framework.GetType() == 'esx') and 'money' or 'cash'
            end

            if totalCash > 0 then
                Framework.AddMoney(src, account, totalCash, 'Converter Sale')
                table.insert(rewardMessages, ("$%d"):format(totalCash))
            end
        end

        -- Calculate item rewards
        if (rewardType == 'item' or rewardType == 'both') then
            -- Handle legacy single item system
            if sellCfg.item and sellCfg.item.name and not sellCfg.items.enabled then
                local minQty = math.max(0, tonumber(sellCfg.item.min or 1))
                local maxQty = math.max(minQty, tonumber(sellCfg.item.max or minQty))
                local totalItems = 0
                for i = 1, count do
                    totalItems = totalItems + math.random(minQty, maxQty)
                end
                if totalItems > 0 then
                    Framework.AddItem(src, sellCfg.item.name, totalItems)
                    table.insert(receivedItems, {name = sellCfg.item.name, count = totalItems})
                    table.insert(rewardMessages, ("%dx %s"):format(totalItems, sellCfg.item.name))
                end
            end
            
            -- Handle new multiple items system
            if sellCfg.items and sellCfg.items.enabled and sellCfg.items.list then
                for _, itemConfig in pairs(sellCfg.items.list) do
                    local itemName = itemConfig.name
                    local minQty = math.max(0, tonumber(itemConfig.min or 1))
                    local maxQty = math.max(minQty, tonumber(itemConfig.max or minQty))
                    local chance = tonumber(itemConfig.chance or 1.0) -- Default 100% chance if not specified
                    
                    local totalItems = 0
                    for i = 1, count do
                        if math.random() <= chance then
                            totalItems = totalItems + math.random(minQty, maxQty)
                        end
                    end
                    
                    if totalItems > 0 then
                        Framework.AddItem(src, itemName, totalItems)
                        table.insert(receivedItems, {name = itemName, count = totalItems})
                        table.insert(rewardMessages, ("%dx %s"):format(totalItems, itemName))
                    end
                end
            end
        end

        -- Send notification with all rewards
        if #rewardMessages > 0 then
            local message = ("You sold %d converters and received: %s"):format(count, table.concat(rewardMessages, ", "))
            Framework.Notify(src, "Sale Complete", message, 'success')
        else
            Framework.Notify(src, "No Reward", "Sale yielded no rewards.", 'inform')
        end
    else
        Framework.Notify(src, "No Items", "You don't have any converters to sell.", 'error')
    end
end)
