--
-- Copyright (c) 2026 outdead.
-- Use of this source code is governed by the MIT license
-- that can be found in the LICENSE file.
--

-- Fallback logger initialization if ConsoleLogger is not present in the global environment.
local logger = ConsoleLogger and ConsoleLogger.new() or {
    Debug = function(msg) print("ConsoleLogger DEBUG: " .. msg) end
}

local function onClientCommand(module, command, character, args)
    local steamID = character and character.getSteamID and tostring(character:getSteamID() or "") or ""
    local username = character and character.getUsername and tostring(character:getUsername() or "") or ""

    logger.Debug("CommandLogger: onClientCommand", {module = module, command = command, username = username})

    -- TODO: Add own _command.txt file
end

-- Events.OnClientCommand.Add(onClientCommand)
