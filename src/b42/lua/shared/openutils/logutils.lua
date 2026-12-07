--
-- Copyright (c) 2024 outdead.
-- Use of this source code is governed by the MIT license
-- that can be found in the LICENSE file.
--

-- Fallback logger initialization if ConsoleLogger is not present in the global environment.
local logger = ConsoleLogger and ConsoleLogger.new() or {
    Debug = function(msg) print("ConsoleLogger DEBUG: " .. msg) end,
    Warning = function(msg) print("ConsoleLogger WARNING: " .. msg) end
}

local _logutils = {
    version = "0.16.0", -- in semantic versioning (http://semver.org/)
    pzversion = getCore():getVersionNumber(),

    -- Placeholders for Project Zomboid log file names.
    -- Project Zomboid generates files like this 2006-01-02_15-04_chat.txt
    -- at first action and use file until next server restart.
    filemask = {
        player = "player",
        vehicle = "vehicle",
        brushtool = "brushtool",
        safehouse = "safehouse",
        craft = "craft",
        animal = "animal",
        command = "command",

        admin = "admin",
        user = "user",
        cmd = "cmd",
        item = "item",
        map = "map",
        pvp = "pvp",
        chat = "chat",

        map_alternative = "map_alternative",
    },

    character = {}
}

-- WriteLog sends command to server for writting log line to file.
function _logutils.WriteLog(filemask, action, message)
    local character = getPlayer()
    local prefix = logutils.GetLogLinePrefix(character, action) .. " "
    local location = logutils.GetLocation(character)
    message = prefix .. message .. " at " .. location

    sendClientCommand("LogExtender", "write", { mask = filemask, message = message })
end

-- WriteLog sends command to server for writting log line to file.
function _logutils.WriteLogAdmin(action, message)
    local character = getPlayer()
    local prefix = character:getUsername() .. " " .. action .. " "
    local location = logutils.GetLocation(character)
    message = prefix .. message .. " at " .. location

    sendClientCommand("LogExtender", "write", { mask = logutils.filemask.admin, message = message })
end

-- GetLogLinePrefix generates prefix for each log lines.
-- for ease of use, we assume that the player’s existence has been verified previously.
function _logutils.GetLogLinePrefix(character, action)
    return getCurrentUserSteamID() .. " \"" .. character:getUsername() .. "\" " .. action
end

-- GetLocation returns players or vehicle location in "x,x,z" format.
function _logutils.GetLocation(obj)
    return math.floor(obj:getX()) .. "," .. math.floor(obj:getY()) .. "," .. math.floor(obj:getZ())
end

-- GetPlayerSafehouses iterates in server safehouse list and returns
-- area coordinates of player's houses.
function _logutils.GetPlayerSafehouses(character)
    if character == nil then
        return nil
    end

    local safehouses = {
        Owner = {},
        Member = {}
    }

    local safehouseList = SafeHouse.getSafehouseList()
    for i = 0, safehouseList:size() - 1 do
        local safehouse = safehouseList:get(i)
        local owner = safehouse:getOwner()
        local members = safehouse:getPlayers()
        local area = {
            Top = safehouse:getX() .. "x" .. safehouse:getY(),
            Bottom = safehouse:getX2() .. "x" .. safehouse:getY2()
        }

        if character:getUsername() == owner then
            safehouses.Owner[#safehouses.Owner + 1] = area
        elseif members:size() > 0 then
            for j = 0, members:size() - 1 do
                if members:get(j) == character:getUsername() then
                    safehouses.Member[#safehouses.Member + 1] = area
                    break
                end
            end
        end
    end

    return safehouses
end

-- GetPlayerPerks returns player perks table.
function _logutils.GetPlayerPerks(character)
    if character == nil then
        return nil
    end

    local perks = {}

    for i = 0, Perks.getMaxIndex() - 1 do
        local perk = PerkFactory.getPerk(Perks.fromIndex(i))

        if perk then
            local parent = perk:getParent()
            if parent ~= Perks.None then
                local perkType = tostring(perk:getType())
                local perkLevel = character:getPerkLevel(Perks.fromIndex(i))
                local key = "\"" .. perkType .. "\""

                table.insert(perks, key .. ":" .. perkLevel)
            end
        end
    end

    table.sort(perks)

    return perks
end

-- GetPlayerTraits returns player traits table.
function _logutils.GetPlayerTraits(character)
    if character == nil then return nil end

    local traits = {}

    for i=0, character:getCharacterTraits():getKnownTraits():size() - 1 do
        local trait = CharacterTraitDefinition.getCharacterTraitDefinition(character:getCharacterTraits():getKnownTraits():get(i))
        if trait and trait:getTexture() then
            table.insert(traits, '"' .. trait:getType():getName() .. '"')
        end
    end

    table.sort(traits)

    return traits
end

-- GetPlayerStats returns some player additional info.
function _logutils.GetPlayerStats(character)
    if character == nil then
        return nil
    end

    local stats = {}

    stats.Kills = character:getZombieKills()
    stats.Survived = math.floor(character:getHoursSurvived() * 100) / 100
    stats.Profession = ""

    if character:getDescriptor() and character:getDescriptor():getCharacterProfession() then
        local prof = CharacterProfessionDefinition.getCharacterProfessionDefinition(character:getDescriptor():getCharacterProfession())
        if prof then
            stats.Profession = prof:getType():getName()
        end
    end

    return stats
end

-- GetPlayerHealth returns some player health information.
function _logutils.GetPlayerHealth(character)
    if character == nil then
        return nil
    end

    local bd = character:getBodyDamage()

    local health = {}

    health.Health = math.floor(bd:getOverallBodyHealth())
    health.Infected = bd:IsInfected() and "true" or "false"

    return health
end

-- GetVehicleInfo returns some vehicles information such as id, keyID, sqlID,
-- uid, type and center coordinate.
function _logutils.GetVehicleInfo(vehicle)
    local info = {
        ID = "0",
        KeyID = "-1",
        SqlID = "-1",
        UID = "",
        Type = "unknown",
        Center = "10,10,0", -- Unexisting coordinate.
    }

    if vehicle == nil then
        return info
    end

    local id = vehicle:getID() or "0"
    local type = "unknown"

    local script = vehicle:getScript()
    if script then
        type = script:getName() or "unknown"
    end

    local keyID = (vehicle.getKeyId and vehicle:getKeyId()) or vehicle.keyId or -1
    local sqlID = (vehicle.getSqlId and vehicle:getSqlId()) or vehicle.sqlId or -1

    info.ID = tostring(id)
    info.KeyID = tostring(keyID)
    info.SqlID = tostring(sqlID)
    info.Type = type
    info.Center = logutils.GetLocation(vehicle:getCurrentSquare())

    return info
end

-- FormatVehicleJSON formats vehicle information into standard JSON string.
function _logutils.FormatVehicleJSON(vehicle)
    if not vehicle then
        return "{}"
    end

    local info = logutils.GetVehicleInfo(vehicle)
    local s = '{"id":' .. info.ID

    if info.KeyID and info.KeyID ~= "-1" and info.KeyID ~= "0" then
        s = s .. ',"key_id":' .. info.KeyID
    end

    if info.SqlID and info.SqlID ~= "-1" and info.SqlID ~= "0" then
        s = s .. ',"sql_id":' .. info.SqlID
    end

    s = s .. ',"type":"' .. info.Type .. '"'

    if info.Center then
        s = s .. ',"center":"' .. info.Center .. '"'
    end

    s = s .. '}'

    return s
end

-- GetSafehouseShortNotation returns Safehouse area in "x,y,w,h" format.
function _logutils.GetSafehouseShortNotation(safehouse)
    if not safehouse then
        return "0,0,0,0"
    end

    local x = math.floor(math.min(safehouse:getX(), safehouse:getX2()))
    local y = math.floor(math.min(safehouse:getY(), safehouse:getY2()))
    local w = math.floor(math.abs(safehouse:getX() - safehouse:getX2()))
    local h = math.floor(math.abs(safehouse:getY() - safehouse:getY2()))

    return tostring(x) .. "," .. tostring(y) .. "," .. tostring(w) .. "," .. tostring(h)
end

function _logutils.GetOptionFromName(currentContext, name)
    if not currentContext or not currentContext.options then return end

    for _, option in ipairs(currentContext.options) do
        if option.name == name then
            return option
        end

        if option.subOption then
            local subMenu = currentContext:getSubMenu(option.subOption)
            local target = logutils.GetOptionFromName(subMenu, name)

            if target then
                return target
            end
        end
    end

    return nil
end

-- ExecAfterTicks executes function fn after n ticks.
-- If n == 0 immediately executes fn.
-- If n < 0 does nothing.
-- Not supported args to callback function.
function _logutils.ExecAfterTicks(fn, n)
    if n == 0 then
        fn()
        return
    elseif n < 0 then
        return
    end

    local c = 0
    local ticker = {}

    ticker.OnTick = function()
        c = c + 1

        if c == n then
            Events.OnTick.Remove(ticker.OnTick)

            fn()
        end
    end

    Events.OnTick.Add(ticker.OnTick)
end

function _logutils.GetThumpableName(obj)
    if not obj then return "object" end

    if obj.getName then
        local name = obj:getName()
        if name and name ~= "" and name ~= "None" then
            return name
        end
    end

    if obj.getSprite and obj:getSprite() then
        local sName = obj:getSprite():getName()
        if sName and sName ~= "" then
            return sName
        end
    end

    if obj.getObjectName then
        local oName = obj:getObjectName()
        if oName and oName ~= "" then
            return oName
        end
    end

    return "object"
end

function _logutils.GetThumpableHealth(obj)
    if not obj then return nil end
    
    if obj.getHealth then
        local ok, val = pcall(function() return obj:getHealth() end)
        if ok and type(val) == "number" then return val end
    end

    return nil
end

function _logutils.GetThumpableMaxHealth(obj)
    if not obj then return 0 end
    
    if obj.getMaxHealth then
        local ok, val = pcall(function() return obj:getMaxHealth() end)
        if ok and type(val) == "number" then return val end
    end

    return 0
end

function _logutils.ScanBreakablesAround(centerSq)
    local list = {}
    local cell = getCell()
    if not centerSq or not cell then return list end

    local cx, cy, cz = centerSq:getX(), centerSq:getY(), centerSq:getZ()
    
    for dx = -1, 1 do
        for dy = -1, 1 do
            local sq = cell:getGridSquare(cx + dx, cy + dy, cz)
            
            if sq then
                local objects = sq:getObjects()
                
                if objects then
                    for i = 0, objects:size() - 1 do
                        local obj = objects:get(i)
                        if obj then
                            local hp = _logutils.GetThumpableHealth(obj)
                            if hp and hp > 0 then
                                table.insert(list, {
                                    obj = obj,
                                    name = _logutils.GetThumpableName(obj),
                                    hp = hp,
                                    maxHp = _logutils.GetThumpableMaxHealth(obj)
                                })
                            end

                            -- Barricades
                            if obj.getBarricadeOnSameSquare then
                                local ok1, b1 = pcall(function() return obj:getBarricadeOnSameSquare() end)
                                local ok2, b2 = pcall(function() return obj:getBarricadeOnOppositeSquare() end)
                                
                                for _, bar in ipairs({ ok1 and b1 or nil, ok2 and b2 or nil }) do
                                    local bhp = _logutils.GetThumpableHealth(bar)
                                    
                                    if bhp and bhp > 0 then
                                        table.insert(list, {
                                            obj = bar,
                                            name = _logutils.GetThumpableName(bar) .. " (barricade)",
                                            hp = bhp,
                                            maxHp = _logutils.GetThumpableMaxHealth(bar)
                                        })
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return list
end

logutils = {}

setmetatable(logutils, {
    __index = _logutils,

    __newindex = function(t, key, value)
        logger.Warning("Attempt to modify the protected library 'logutils'!")
    end,

    -- Restrict to call getmetatable() and setmetatable()
    __metatable = "Access Denied"
})
