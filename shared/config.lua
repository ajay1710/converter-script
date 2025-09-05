Config = {}

-- ===== Inventory Settings =====
Config.Inventory = {
    converterItem = 'phone', -- item received after cutting
    sawItem = 'consaw_tool',       -- tool used for cutting
    sawLoss = 50,            -- durability lost per use
    sellPrice = 500          -- price per converter
}

-- ===== Progress / Animation Settings =====
Config.Anim = {
    dict = "amb@world_human_vehicle_mechanic@male@base",
    anim = "base",
    checkTime = 5000, -- ms
    cutTime = 5000    -- ms
}

-- ===== Vehicle Effects =====
Config.VehicleEffects = {
    engineDamage = 100.0,
    smokeDuration = 15000 -- ms
}

-- ===== Police Alert Settings =====
Config.PoliceAlert = {
    onlyPolice = true,
    blipSprite = 161,
    blipColor = 1,
    blipScale = 1.2,
    blipDuration = 30000, -- ms
    minPolice = 0 -- minimum police officers required online to cut converters
}

-- ===== Secret Ped / Seller Settings =====
Config.SecretPed = {
    model = `g_m_m_chicold_01`,
    coords = vector4(707.32, -966.89, 30.41, 180.0),
    scenario = "WORLD_HUMAN_DRUG_DEALER_HARD",
    targetName = 'SellConverter',
    targetIcon = 'fa-solid fa-sack-dollar',
    targetLabel = 'Sell Converter'
}

-- ===== Player Cut / Cooldown Settings =====
Config.PlayerCuts = {
    maxCuts = 6,       -- max cuts per player before cooldown
    cooldown = 30 * 60 -- 30 minutes in seconds
}


-- Set protectPlayerOwned to false to disable this feature
Config.VehicleProtection = {
    protectPlayerOwned = true,  -- Prevent cutting converters on player-owned vehicles
    protectMessage = "You cannot cut converter for this vehicle."
}

-- ===== Sell / Reward Settings =====

-- Multiple reward types supported: 'money', 'item', 'both'
-- 'both' gives both money and items
Config.Sell = {
    rewardType = 'item', -- 'money', 'item', or 'both'
    
    -- Money reward settings
    money = {
        enabled = false,
        min = 400,
        max = 700,
        account = nil -- nil = auto ('cash' on QB/QBox, 'money' on ESX)
    },
    
    
    -- Multiple items reward system
    items = {
        enabled = true,
        -- Each item has a chance to be given (0.0 to 1.0)
        -- If chance is not specified, item is always given
        list = {
            -- {
            --     name = 'impact_driver',
            --     min = 1,
            --     max = 3,
            --     chance = 0.8 -- 80% chance to get this item
            -- },
            -- {
            --     name = 'rubber',
            --     min = 1,
            --     max = 2,
            --     chance = 0.6 -- 60% chance to get this item
            -- },
            {
                name = 'lockpick',
                min = 1,
                max = 5,
                chance = 1 -- 30% chance to get this item
            }
        }
    }
}

return Config
