--
-- Copyright (c) 2026 outdead.
-- Use of this source code is governed by the MIT license
-- that can be found in the LICENSE file.
--

-- Fallback logger initialization if ConsoleLogger is not present in the global environment.
local logger = ConsoleLogger and ConsoleLogger.new() or {
    Debug = function(msg) print("ConsoleLogger DEBUG: " .. msg) end
}

local CommandLogger = {}

function CommandLogger.IsEnabledOnServer()
    return SandboxVars.LogExtender.CommandLogger
end

function CommandLogger.OnClientCommand(module, command, character, args)
    if not CommandLogger.IsEnabledOnServer() then
        return
    end

    local steamID = character and character.getSteamID and tostring(character:getSteamID() or "") or ""
    local username = character and character.getUsername and tostring(character:getUsername() or "") or ""

    logger.Debug("CommandLogger: onClientCommand", {module = module, command = command, username = username})

    -- TODO: Add own _command.txt file
    local prefix = logutils.GetLogLinePrefix(character, "send command") .. " "
    local location = logutils.GetLocation(character)

    local message = prefix .. command .. " from module " .. module .. " at " .. location

    writeLog(logutils.filemask.command, message)
end

Events.OnClientCommand.Add(CommandLogger.OnClientCommand)
