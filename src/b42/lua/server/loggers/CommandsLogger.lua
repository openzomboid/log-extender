--
-- Copyright (c) 2026 outdead.
-- Use of this source code is governed by the MIT license
-- that can be found in the LICENSE file.
--

-- Fallback logger initialization if ConsoleLogger is not present in the global environment.
local logger = ConsoleLogger and ConsoleLogger.new() or {
    Debug = function(msg) print("ConsoleLogger DEBUG: " .. msg) end
}

local CommandsLogger = {}

function CommandsLogger.IsEnabledOnServer()
    return SandboxVars.LogExtender.CommandsLogger
end

function CommandsLogger.OnClientCommand(module, command, character, args)
    if not CommandsLogger.IsEnabledOnServer() then
        return
    end

    if not character then return end

    local username = character:getUsername()
    local steamID = OnlinePlayersCache and OnlinePlayersCache.GetSteamID(username) or "00000000000000000"

    logger.Debug("CommandsLogger: onClientCommand", { module = module, command = command, username = username })

    local action = "send command"

    local prefix = steamID .. ' "' .. username .. '" ' .. action .. ' '

    local location = logutils.GetLocation(character)

    local message = prefix .. '"' .. command .. '"' ..  " from module " .. '"' .. module .. '"' ..  ' at ' .. location

    writeLog(logutils.filemask.command, message)
end

Events.OnClientCommand.Add(CommandsLogger.OnClientCommand)
