-- Converter Client Script
-- Uses Framework bridge for universal compatibility

-- Store the last targeted vehicle data for police check (global scope)
lastVehicleData = nil

-- Track cuts and cooldowns per player (client-side)
local playerCuts = {}

-- Helper function: client-side notify
local function notify(title, msg, type)
    if GetResourceState('ox_lib') == 'started' then
        exports.ox_lib:notify({
            title = title,
            description = msg,
            type = type or 'inform',
            duration = 5000
        })
    else
        -- Fallback to framework-specific notifications
        if Framework.GetType() == "qbcore" then
            Framework.GetCore().Functions.Notify(msg, type or 'primary')
        elseif Framework.GetType() == "qbox" then
            Framework.GetCore().Functions.Notify(msg, type or 'primary')
        elseif Framework.GetType() == "esx" then
            Framework.GetCore().ShowNotification(msg)
        end
    end
end

-- Helper function: framework-agnostic progress bar
local function doProgress(label, duration)
    return Framework.Progress(GetPlayerServerId(PlayerId()), {
        duration = duration,
        label = label,
        useWhileDead = false,
        canCancel = true,
        anim = {
            dict = Config.Anim.dict,
            anim = Config.Anim.anim
        },
        disable = { move = true, car = true, combat = true }
    })
end

-- Helper: load animation dictionary
local function loadAnimDict(dict)
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do
        Wait(0)
    end
end

local function doAnimAndProgress(label, duration)
    local ped = PlayerPedId()

    -- make sure the anim dict is ready
    loadAnimDict(Config.Anim.dict)

    -- play animation
    TaskPlayAnim(ped, Config.Anim.dict, Config.Anim.anim, 3.0, -1, -1, 49, 0, false, false, false)
    
    print("Playing animation: " .. Config.Anim.dict .. " / " .. Config.Anim.anim)
    -- run progress bar using framework
    local success = doProgress(label, duration)

    print("Value of success: " .. tostring(success))
    -- stop animation once done
    ClearPedTasks(ped)

    return success
end

-- Client-side item count check
local function getItemCount(item)
    if Framework.GetType() == "qbox" then
        -- QBox uses ox_inventory
        return exports.ox_inventory:Search('count', item)
    elseif Framework.GetType() == "qbcore" then
        -- QBCore uses qb-inventory
        local playerData = Framework.GetCore().Functions.GetPlayerData()
        if not playerData or not playerData.items then
            return 0
        end
        
        for _, v in pairs(playerData.items) do
            if v.name == item then
                return v.amount or 0
            end
        end
        return 0
    elseif Framework.GetType() == "esx" then
        -- ESX uses ps-inventory
        return exports['ps-inventory']:GetItemCount(item)
    end
    return 0
end

-- Target wrapper: works with framework bridge
local function addVehicleTarget(options)
    local frameworkType = Framework.GetType()

    -- Convert ox_target-style options to qb-target compatible options
    local function toQbOptions(opts)
        local converted = {}
        for i = 1, #opts do
            local opt = opts[i]
            converted[i] = {
                icon = opt.icon,
                label = opt.label,
                -- qb-target supports inline action functions
                action = function(entity)
                    if opt.onSelect then
                        opt.onSelect({ entity = entity })
                    end
                end
            }
        end
        return converted
    end

    -- Prefer native global vehicle APIs when available
    if GetResourceState('ox_target') == 'started' and (frameworkType == 'qbox' or frameworkType == 'esx') then
        exports.ox_target:addGlobalVehicle(options)
        return
    end

    if frameworkType == 'qbcore' and GetResourceState('qb-target') == 'started' then
        exports['qb-target']:AddGlobalVehicle({
            options = toQbOptions(options),
            distance = 2.5
        })
        return
    end

    -- Fallback: model-based targeting (may not cover all vehicles on qb-target)
    Framework.AddTargetModel({0}, options)
end

-- Target wrapper: works with framework bridge
local function addPedTarget(ped, options)
    if Framework.GetType() == "qbox" then
        -- QBox uses ox_target - add local entity target
        exports.ox_target:addLocalEntity(ped, options)
    else
        -- Other frameworks use the framework bridge; ensure qb-target gets proper actions
        if Framework.GetType() == 'qbcore' and GetResourceState('qb-target') == 'started' then
            local converted = {}
            for i = 1, #options do
                local opt = options[i]
                converted[i] = {
                    icon = opt.icon,
                    label = opt.label,
                    action = function(entity)
                        if opt.onSelect then
                            opt.onSelect({ entity = entity })
                        end
                    end
                }
            end
            exports['qb-target']:AddTargetEntity(ped, { options = converted, distance = 2.5 })
        else
            Framework.AddTargetEntity(ped, options)
        end
    end
end

-- Vehicle targets
CreateThread(function()
    -- Wait for framework to be ready
    while not Framework.IsReady() do
        Wait(100)
    end
    
    print("^2[Converter]^7 Setting up vehicle targets for framework: " .. Framework.GetType())
    
    addVehicleTarget({
        {
            name = 'check_converter',
            icon = 'fa-solid fa-wrench',
            label = 'Check Converter',
            onSelect = function(data)
                local vehicle = data.entity
                print("Selected vehicle: " .. tostring(vehicle))
                if not vehicle then return end

                local plate = GetVehicleNumberPlateText(vehicle)
                if plate then plate = plate:gsub("%s+", "") end
                
                -- Check if vehicle is owned by a player (if protection is enabled)
                if Config.VehicleProtection.protectPlayerOwned then
                    TriggerServerEvent('converter:checkVehicleOwnership', plate, 'check')
                    return
                end
                
                local success = doAnimAndProgress('Checking Converter...', Config.Anim.checkTime)
                print("Vehicle plate: " .. tostring(plate))
                if success then
                    print("value of success: " .. tostring(success))
                    TriggerServerEvent('converter:checkConverter', plate)
                else
                    notify('Check Canceled', 'Check canceled.', 'error')
                    print("^1[DEBUG] Converter check canceled by player^7")
                end
            end
        },
        {
            name = 'cut_converter',
            icon = 'fa-solid fa-box-open',
            label = 'Cut Converter',
            onSelect = function(data)
                local sawCount = getItemCount(Config.Inventory.sawItem)

                if sawCount < 1 then
                    notify('Missing Tool', 'You need a saw to cut the converter.', 'error')
                    return
                end

                local vehicle = data.entity
                if not vehicle then return end

                local plate = GetVehicleNumberPlateText(vehicle)
                if plate then plate = plate:gsub("%s+", "") end
                
                -- Check if vehicle is owned by a player (if protection is enabled)
                if Config.VehicleProtection.protectPlayerOwned then
                    TriggerServerEvent('converter:checkVehicleOwnership', plate, 'cut')
                    return
                end

                -- Check cooldown first (immediate check)
                local src = GetPlayerServerId(PlayerId())
                playerCuts[src] = playerCuts[src] or { cuts = 0, lastCut = 0 }
                local pdata = playerCuts[src]
                local now = GetGameTimer() -- Use GetGameTimer() instead of os.time()
                
                -- Cooldown check (convert seconds to milliseconds)
                if pdata.cuts >= Config.PlayerCuts.maxCuts then
                    local elapsed = (now - pdata.lastCut) / 1000 -- Convert ms to seconds
                    if elapsed < Config.PlayerCuts.cooldown then
                        local remaining = Config.PlayerCuts.cooldown - elapsed
                        local minutes = math.floor(remaining / 60)
                        local seconds = math.floor(remaining % 60)
                        notify('Cooldown', 
                            ("You reached max cuts. Wait %d min %d sec before cutting again."):format(minutes, seconds), "error")
                        return
                    else
                        pdata.cuts = 0 -- reset after cooldown
                    end
                end

                -- Store the vehicle data for later use
                local netId = NetworkGetNetworkIdFromEntity(vehicle)
                
                print("^2[DEBUG] Storing vehicle data - Plate: " .. tostring(plate) .. ", NetId: " .. tostring(netId) .. "^7")
                
                lastVehicleData = {
                    plate = plate,
                    netId = netId
                }
                
                print("^2[DEBUG] Vehicle data stored successfully: " .. tostring(lastVehicleData.plate) .. "^7")

                -- Check police status first
                TriggerServerEvent('converter:checkPolice')
            end
        }
    })
    
    print("^2[Converter]^7 Vehicle targets setup complete")
end)

-- Secret ped dealer
CreateThread(function()
    -- Wait for framework to be ready
    while not Framework.IsReady() do
        Wait(100)
    end
    
    -- Load ped model
    RequestModel(Config.SecretPed.model)
    while not HasModelLoaded(Config.SecretPed.model) do Wait(0) end

    -- Create ped
    local ped = CreatePed(
        0,
        Config.SecretPed.model,
        Config.SecretPed.coords.x,
        Config.SecretPed.coords.y,
        Config.SecretPed.coords.z - 1.0,
        Config.SecretPed.coords.w,
        false,
        true
    )
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    -- Ped idle scenario
    if Config.SecretPed.scenario and Config.SecretPed.scenario ~= "" then
        TaskStartScenarioInPlace(ped, Config.SecretPed.scenario, 0, true)
    end
    
    -- Universal ped target options
    local targetOption = {
        {
            name = Config.SecretPed.targetName,
            icon = Config.SecretPed.targetIcon,
            label = Config.SecretPed.targetLabel,
            onSelect = function()
                TriggerServerEvent('converter:sellConverter')
            end
        }
    }

    -- Add ped target
    addPedTarget(ped, targetOption)
    
    print("^2[Converter]^7 Secret ped dealer setup complete")
end)

-- Vehicle ownership check response
RegisterNetEvent('converter:vehicleOwnershipResult', function(isOwned, action, plate)
    if isOwned then
        notify('Protected Vehicle', Config.VehicleProtection.protectMessage, 'error')
        return
    end
    
    -- Vehicle is not owned, proceed with the original action
    if action == 'check' then
        local success = doAnimAndProgress('Checking Converter...', Config.Anim.checkTime)
        print("Vehicle plate: " .. tostring(plate))
        if success then
            print("value of success: " .. tostring(success))
            TriggerServerEvent('converter:checkConverter', plate)
        else
            notify('Check Canceled', 'Check canceled.', 'error')
            print("^1[DEBUG] Converter check canceled by player^7")
        end
    elseif action == 'cut' then
        -- Check cooldown first (immediate check)
        local src = GetPlayerServerId(PlayerId())
        playerCuts[src] = playerCuts[src] or { cuts = 0, lastCut = 0 }
        local pdata = playerCuts[src]
        local now = GetGameTimer() -- Use GetGameTimer() instead of os.time()
        
        -- Cooldown check (convert seconds to milliseconds)
        if pdata.cuts >= Config.PlayerCuts.maxCuts then
            local elapsed = (now - pdata.lastCut) / 1000 -- Convert ms to seconds
            if elapsed < Config.PlayerCuts.cooldown then
                local remaining = Config.PlayerCuts.cooldown - elapsed
                local minutes = math.floor(remaining / 60)
                local seconds = math.floor(remaining % 60)
                notify('Cooldown', 
                    ("You reached max cuts. Wait %d min %d sec before cutting again."):format(minutes, seconds), "error")
                return
            else
                pdata.cuts = 0 -- reset after cooldown
            end
        end

        -- Store the vehicle data for later use
        local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
        if vehicle == 0 then
            -- Try to get the closest vehicle
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            vehicle = GetClosestVehicle(coords.x, coords.y, coords.z, 5.0, 0, 70)
        end
        
        if vehicle and vehicle ~= 0 then
            local netId = NetworkGetNetworkIdFromEntity(vehicle)
            
            print("^2[DEBUG] Storing vehicle data - Plate: " .. tostring(plate) .. ", NetId: " .. tostring(netId) .. "^7")
            
            lastVehicleData = {
                plate = plate and plate:gsub("%s+", ""),
                netId = netId
            }
            
            print("^2[DEBUG] Vehicle data stored successfully: " .. tostring(lastVehicleData.plate) .. "^7")

            -- Check police status first
            TriggerServerEvent('converter:checkPolice')
        else
            notify('Error', 'Could not find vehicle.', 'error')
        end
    end
end)

-- Police status check response
RegisterNetEvent('converter:policeStatus', function(hasPolice)
    print("^2[DEBUG] Police status received: " .. tostring(hasPolice) .. "^7")
    print("^2[DEBUG] Last vehicle data: " .. (lastVehicleData and "exists" or "nil") .. "^7")
    
    if not hasPolice then
        notify('Not Now', 'Not now.', 'error')
        return
    end
    
    -- Police check passed, proceed with cutting
    if not lastVehicleData then
        notify('Error', 'No vehicle data found.', 'error')
        print("^1[DEBUG] No vehicle data found when trying to cut^7")
        return
    end
    
    print("^2[DEBUG] Proceeding with cutting - Plate: " .. tostring(lastVehicleData.plate) .. ", NetId: " .. tostring(lastVehicleData.netId) .. "^7")
    
    local success = doAnimAndProgress('Cutting Converter...', Config.Anim.cutTime)
    
    if success then
        -- Update client-side cooldown tracking
        local src = GetPlayerServerId(PlayerId())
        playerCuts[src] = playerCuts[src] or { cuts = 0, lastCut = 0 }
        playerCuts[src].cuts = playerCuts[src].cuts + 1
        playerCuts[src].lastCut = GetGameTimer() -- Use GetGameTimer() instead of os.time()
        
        TriggerServerEvent('converter:cutConverter', lastVehicleData.plate, lastVehicleData.netId)
    else
        notify('Cutting Canceled', 'You stopped cutting.', 'error')
        print("^1[DEBUG] Cutting canceled by player^7")
    end
end)

-- Police alert event
RegisterNetEvent('converter:policeAlert', function(coords)
    if not coords or not coords.x then return end

    -- framework-agnostic notify
    notify('Police Alert', ('Suspicious activity at %.2f, %.2f'):format(coords.x, coords.y), 'error')

    -- add blip
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z or 0.0)
    SetBlipSprite(blip, Config.PoliceAlert.blipSprite or 161) -- default warning sprite
    SetBlipScale(blip, Config.PoliceAlert.blipScale or 1.0)
    SetBlipColour(blip, Config.PoliceAlert.blipColor or 1)   -- default red
    SetBlipAsShortRange(blip, true)

    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Converter Theft")
    EndTextCommandSetBlipName(blip)

    -- auto remove after duration
    if Config.PoliceAlert.blipDuration and Config.PoliceAlert.blipDuration > 0 then
        SetTimeout(Config.PoliceAlert.blipDuration, function()
            if DoesBlipExist(blip) then
                RemoveBlip(blip)
            end
        end)
    end
end)

-- Vehicle effects when converter is cut
RegisterNetEvent('converter:vehicleEffects', function(netId)
    local vehicle = NetToVeh(netId)
    if not DoesEntityExist(vehicle) then return end

    -- Engine damage
    local health = GetVehicleEngineHealth(vehicle)
    SetVehicleEngineHealth(vehicle, health - (Config.VehicleEffects.engineDamage or 50.0))

    -- Load particle dictionary
    local dict = "core"
    local particle = "ent_amb_exhaust_thick"

    if not HasNamedPtfxAssetLoaded(dict) then
        RequestNamedPtfxAsset(dict)
        while not HasNamedPtfxAssetLoaded(dict) do Wait(0) end
    end

    UseParticleFxAssetNextCall(dict)
    local smoke = StartParticleFxLoopedOnEntity(
        particle,
        vehicle,
        0.0, 1.0, 0.5,   -- offset (behind exhaust pipe)
        0.0, 0.0, 0.0,   -- rotation
        1.5,             -- scale
        false, false, false
    )

    -- Stop smoke after duration
    SetTimeout(Config.VehicleEffects.smokeDuration or 5000, function()
        if DoesParticleFxLoopedExist(smoke) then
            StopParticleFxLooped(smoke, false)
        end
    end)
end)

