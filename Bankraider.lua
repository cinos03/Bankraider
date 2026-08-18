-- Bankraider addon for TurtleWoW
-- Automated raid group management for bank alt farming

-- Global table for the addon
Bankraider = {}

-- Default configuration
Bankraider.Config = {
    mainCharacter = "",
    isActive = false,
    antiAFKEnabled = false,
    checkInterval = 2.0, -- Check every 2 seconds
    inviteDelay = 1.0, -- Wait 1 second between invite actions
    antiAFKInterval = 300, -- Jump every 5 minutes (300 seconds)
}

-- State tracking
Bankraider.State = {
    lastInviteTime = 0,
    lastConvertTime = 0,
    lastPromoteTime = 0,
    lastLootTime = 0,
    lastAntiAFKTime = 0,
    isInGroup = false,
    isRaid = false,
    hasPromoted = false,
    hasSetLoot = false,
    currentStep = "idle",
}

-- Initialize SavedVariables
function Bankraider:Initialize()
    if not BankraiderDB then
        BankraiderDB = {}
    end
    
    -- Load saved settings
    if BankraiderDB.mainCharacter then
        Bankraider.Config.mainCharacter = BankraiderDB.mainCharacter
    end
    
    if BankraiderDB.isActive then
        Bankraider.Config.isActive = BankraiderDB.isActive
    end
    
    if BankraiderDB.antiAFKEnabled ~= nil then
        Bankraider.Config.antiAFKEnabled = BankraiderDB.antiAFKEnabled
    end
    
    -- Initialize UI elements
    self:InitializeUI()
    
    -- Start the monitoring timer if active
    if Bankraider.Config.isActive then
        self:StartMonitoring()
    end
end

-- Initialize UI elements
function Bankraider:InitializeUI()
    -- Set up title text
    local titleText = getglobal("BankraiderTitleText")
    if titleText then
        titleText:SetText("Bankraider - Automated Raid Helper")
        titleText:SetTextColor(1, 0.8, 0) -- Gold color
    end
    
    -- Set up instructions
    local instructionsText = getglobal("BankraiderInstructions")
    if instructionsText then
        instructionsText:SetText("Auto-invites, converts to raid, promotes to assist, sets FFA loot")
        instructionsText:SetTextColor(0.8, 0.8, 0.8)
    end
    
    -- Set up input label
    local inputLabel = getglobal("BankraiderInputLabel")
    if inputLabel then
        inputLabel:SetText("Main Character Name:")
        inputLabel:SetTextColor(1, 1, 1)
    end
    
    -- Set up character input
    local charInput = getglobal("BankraiderCharacterInput")
    if charInput then
        charInput:SetText(Bankraider.Config.mainCharacter or "")
    end
    
    -- Set up toggle button
    local toggleButton = getglobal("BankraiderToggleButton")
    if toggleButton then
        local buttonText = Bankraider.Config.isActive and "Stop" or "Start"
        toggleButton:SetText(buttonText)
    end
    
    -- Set up close button
    local closeButton = getglobal("BankraiderCloseButton")
    if closeButton then
        closeButton:SetText("Close")
    end
    
    -- Set up anti-AFK checkbox
    local antiAFKCheck = getglobal("BankraiderAntiAFKCheck")
    if antiAFKCheck then
        antiAFKCheck:SetChecked(Bankraider.Config.antiAFKEnabled)
    end
    
    -- Set up anti-AFK label
    local antiAFKLabel = getglobal("BankraiderAntiAFKLabel")
    if antiAFKLabel then
        antiAFKLabel:SetText("Anti-AFK (Jump every 5min)")
        antiAFKLabel:SetTextColor(0.9, 0.9, 0.9)
    end
    
    -- Set up status text
    local statusText = getglobal("BankraiderStatusText")
    if statusText then
        statusText:SetTextColor(0.8, 0.8, 0.8)
        self:UpdateStatus("Ready")
    end
end

-- Update status display
function Bankraider:UpdateStatus(message)
    local statusText = getglobal("BankraiderStatusText")
    if statusText then
        statusText:SetText("Status: " .. message)
    end
    
    -- Also print to chat
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00Bankraider:|r " .. message)
end

-- Save character name from input
function Bankraider:SaveCharacterName()
    local charInput = getglobal("BankraiderCharacterInput")
    if charInput then
        local characterName = charInput:GetText()
        if characterName and characterName ~= "" then
            Bankraider.Config.mainCharacter = characterName
            BankraiderDB.mainCharacter = characterName
            self:UpdateStatus("Character set to: " .. characterName)
        else
            self:UpdateStatus("Please enter a character name")
        end
    end
end

-- Toggle active state
function Bankraider:ToggleActive()
    if not Bankraider.Config.mainCharacter or Bankraider.Config.mainCharacter == "" then
        self:UpdateStatus("Please set main character name first!")
        return
    end
    
    Bankraider.Config.isActive = not Bankraider.Config.isActive
    BankraiderDB.isActive = Bankraider.Config.isActive
    
    local toggleButton = getglobal("BankraiderToggleButton")
    if toggleButton then
        local buttonText = Bankraider.Config.isActive and "Stop" or "Start"
        toggleButton:SetText(buttonText)
    end
    
    if Bankraider.Config.isActive then
        self:StartMonitoring()
        self:UpdateStatus("Monitoring started for " .. Bankraider.Config.mainCharacter)
    else
        self:StopMonitoring()
        self:UpdateStatus("Monitoring stopped")
    end
end

-- Toggle anti-AFK state
function Bankraider:ToggleAntiAFK()
    Bankraider.Config.antiAFKEnabled = not Bankraider.Config.antiAFKEnabled
    BankraiderDB.antiAFKEnabled = Bankraider.Config.antiAFKEnabled
    
    local antiAFKCheck = getglobal("BankraiderAntiAFKCheck")
    if antiAFKCheck then
        antiAFKCheck:SetChecked(Bankraider.Config.antiAFKEnabled)
    end
    
    if Bankraider.Config.antiAFKEnabled then
        Bankraider.State.lastAntiAFKTime = GetTime()
        self:UpdateStatus("Anti-AFK enabled - will jump every 5 minutes")
    else
        self:UpdateStatus("Anti-AFK disabled")
    end
end

-- Start monitoring
function Bankraider:StartMonitoring()
    if not self.monitorTimer then
        self.monitorTimer = self:ScheduleRepeatingEvent("BankraiderMonitor", self.MonitorGroup, Bankraider.Config.checkInterval, self)
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00Bankraider:|r Started monitoring timer")
        
        -- Initialize anti-AFK timer if enabled
        if Bankraider.Config.antiAFKEnabled then
            Bankraider.State.lastAntiAFKTime = GetTime()
        end
    end
end

-- Stop monitoring
function Bankraider:StopMonitoring()
    if self.monitorTimer then
        self:CancelScheduledEvent("BankraiderMonitor")
        self.monitorTimer = nil
    end
    
    -- Reset state
    Bankraider.State.currentStep = "idle"
    Bankraider.State.isInGroup = false
    Bankraider.State.isRaid = false
    Bankraider.State.hasPromoted = false
    Bankraider.State.hasSetLoot = false
end

-- Main monitoring function
function Bankraider:MonitorGroup()
    if not Bankraider.Config.isActive then
        return
    end
    
    local currentTime = GetTime()
    local inGroup = GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0
    local isRaid = GetNumRaidMembers() > 0
    local mainCharInGroup = self:IsMainCharacterInGroup()
    
    -- Update group state
    Bankraider.State.isInGroup = inGroup
    Bankraider.State.isRaid = isRaid
    
    -- Anti-AFK check
    if Bankraider.Config.antiAFKEnabled then
        if (currentTime - Bankraider.State.lastAntiAFKTime) > Bankraider.Config.antiAFKInterval then
            self:DoAntiAFK()
            Bankraider.State.lastAntiAFKTime = currentTime
        end
    end
    
    -- Debug info
    if GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0 then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00Bankraider Debug:|r No group found, party=" .. GetNumPartyMembers() .. " raid=" .. GetNumRaidMembers())
    end
    
    -- Check if we need to invite
    if not inGroup or not mainCharInGroup then
        if Bankraider.State.currentStep ~= "inviting" and 
           (currentTime - Bankraider.State.lastInviteTime) > Bankraider.Config.inviteDelay then
            self:InviteMainCharacter()
        end
        return
    end
    
    -- If in group but not raid, convert to raid
    if inGroup and not isRaid and mainCharInGroup then
        if Bankraider.State.currentStep ~= "converting" and 
           (currentTime - Bankraider.State.lastConvertTime) > Bankraider.Config.inviteDelay then
            self:ConvertToRaid()
        end
        return
    end
    
    -- If in raid but haven't promoted, promote main character
    if isRaid and mainCharInGroup and not Bankraider.State.hasPromoted then
        if Bankraider.State.currentStep ~= "promoting" and 
           (currentTime - Bankraider.State.lastPromoteTime) > Bankraider.Config.inviteDelay then
            self:PromoteMainCharacter()
        end
        return
    end
    
    -- If promoted but haven't set loot, set loot to free for all
    if isRaid and mainCharInGroup and Bankraider.State.hasPromoted and not Bankraider.State.hasSetLoot then
        if Bankraider.State.currentStep ~= "setting_loot" and 
           (currentTime - Bankraider.State.lastLootTime) > Bankraider.Config.inviteDelay then
            self:SetLootToFreeForAll()
        end
        return
    end
    
    -- All tasks completed
    if Bankraider.State.currentStep ~= "monitoring" then
        Bankraider.State.currentStep = "monitoring"
        self:UpdateStatus("All setup complete - monitoring...")
    end
end

-- Check if main character is in group
function Bankraider:IsMainCharacterInGroup()
    local mainChar = Bankraider.Config.mainCharacter
    if not mainChar or mainChar == "" then
        return false
    end
    
    -- Check party members
    for i = 1, GetNumPartyMembers() do
        local name = UnitName("party" .. i)
        if name and name == mainChar then
            return true
        end
    end
    
    -- Check raid members
    for i = 1, GetNumRaidMembers() do
        local name = UnitName("raid" .. i)
        if name and name == mainChar then
            return true
        end
    end
    
    return false
end

-- Invite main character
function Bankraider:InviteMainCharacter()
    local mainChar = Bankraider.Config.mainCharacter
    if not mainChar or mainChar == "" then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00Bankraider:|r No main character name set!")
        return
    end
    
    Bankraider.State.currentStep = "inviting"
    Bankraider.State.lastInviteTime = GetTime()
    Bankraider.State.hasPromoted = false
    Bankraider.State.hasSetLoot = false
    
    -- Use the correct vanilla WoW function
    InviteByName(mainChar)
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00Bankraider:|r Inviting " .. mainChar .. "...")
    self:UpdateStatus("Inviting " .. mainChar .. "...")
end

-- Anti-AFK function
function Bankraider:DoAntiAFK()
    -- Use vanilla WoW compatible method - brief movement to prevent AFK
    -- This simulates a very short left turn which is less disruptive than jumping
    TurnLeftStart()
    
    -- Schedule stopping the turn after a very brief moment (50ms)
    self:ScheduleEvent("BankraiderStopTurn", function() 
        TurnLeftStop()
    end, 0.05)
    
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00Bankraider:|r Anti-AFK movement executed (brief turn)")
end

-- Convert party to raid
function Bankraider:ConvertToRaid()
    Bankraider.State.currentStep = "converting"
    Bankraider.State.lastConvertTime = GetTime()
    
    ConvertToRaid()
    self:UpdateStatus("Converting to raid...")
end

-- Promote main character to assist
function Bankraider:PromoteMainCharacter()
    local mainChar = Bankraider.Config.mainCharacter
    if not mainChar or mainChar == "" then
        return
    end
    
    Bankraider.State.currentStep = "promoting"
    Bankraider.State.lastPromoteTime = GetTime()
    
    -- Find the raid index of main character
    for i = 1, GetNumRaidMembers() do
        local name = UnitName("raid" .. i)
        if name and name == mainChar then
            PromoteToAssistant("raid" .. i)
            Bankraider.State.hasPromoted = true
            self:UpdateStatus("Promoted " .. mainChar .. " to assist")
            return
        end
    end
end

-- Set loot method to free for all
function Bankraider:SetLootToFreeForAll()
    Bankraider.State.currentStep = "setting_loot"
    Bankraider.State.lastLootTime = GetTime()
    
    SetLootMethod("freeforall")
    Bankraider.State.hasSetLoot = true
    self:UpdateStatus("Set loot to Free For All")
end

-- Event handlers
function Bankraider:OnEvent(event)
    if event == "ADDON_LOADED" and arg1 == "Bankraider" then
        self:Initialize()
        self:UpdateStatus("Loaded successfully!")
        
    elseif event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" then
        -- Reset promotion and loot flags when group changes
        if not self:IsMainCharacterInGroup() then
            Bankraider.State.hasPromoted = false
            Bankraider.State.hasSetLoot = false
            if Bankraider.Config.isActive then
                self:UpdateStatus("Group changed - will reinvite...")
            end
        end
        
    elseif event == "PARTY_LEADER_CHANGED" or event == "PARTY_LOOT_METHOD_CHANGED" then
        -- Handle leadership or loot changes
        if Bankraider.Config.isActive then
            -- Small delay to handle the change
            self:ScheduleEvent("BankraiderDelayedCheck", function() 
                Bankraider:MonitorGroup() 
            end, 1.0)
        end
    end
end

-- Slash command handler
SLASH_BANKRAIDER1 = "/bankraider"
SLASH_BANKRAIDER2 = "/br"
SlashCmdList["BANKRAIDER"] = function(msg)
    msg = string.lower(msg or "")
    
    if msg == "show" or msg == "" then
        if BankraiderFrame:IsShown() then
            BankraiderFrame:Hide()
        else
            BankraiderFrame:Show()
        end
    elseif msg == "start" then
        if not Bankraider.Config.mainCharacter or Bankraider.Config.mainCharacter == "" then
            Bankraider:UpdateStatus("Please set main character name first! Use /br to open GUI.")
        else
            Bankraider.Config.isActive = true
            BankraiderDB.isActive = true
            Bankraider:StartMonitoring()
            Bankraider:UpdateStatus("Monitoring started for " .. Bankraider.Config.mainCharacter)
        end
    elseif msg == "debug" then
        local inGroup = GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0
        local isRaid = GetNumRaidMembers() > 0
        local mainCharInGroup = Bankraider:IsMainCharacterInGroup()
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00Bankraider Debug:|r")
        DEFAULT_CHAT_FRAME:AddMessage("Main Character: " .. (Bankraider.Config.mainCharacter or "None"))
        DEFAULT_CHAT_FRAME:AddMessage("Party Members: " .. GetNumPartyMembers())
        DEFAULT_CHAT_FRAME:AddMessage("Raid Members: " .. GetNumRaidMembers())
        DEFAULT_CHAT_FRAME:AddMessage("In Group: " .. tostring(inGroup))
        DEFAULT_CHAT_FRAME:AddMessage("Is Raid: " .. tostring(isRaid))
        DEFAULT_CHAT_FRAME:AddMessage("Main in Group: " .. tostring(mainCharInGroup))
        DEFAULT_CHAT_FRAME:AddMessage("Current Step: " .. Bankraider.State.currentStep)
        DEFAULT_CHAT_FRAME:AddMessage("Active: " .. tostring(Bankraider.Config.isActive))
    elseif msg == "stop" then
        Bankraider.Config.isActive = false
        BankraiderDB.isActive = false
        Bankraider:StopMonitoring()
        Bankraider:UpdateStatus("Monitoring stopped")
    elseif string.find(msg, "char ") == 1 then
        local characterName = string.sub(msg, 6) -- Remove "char " prefix
        if characterName and characterName ~= "" then
            Bankraider.Config.mainCharacter = characterName
            BankraiderDB.mainCharacter = characterName
            Bankraider:UpdateStatus("Character set to: " .. characterName)
        else
            Bankraider:UpdateStatus("Usage: /br char <character name>")
        end
    else
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00Bankraider Commands:|r")
        DEFAULT_CHAT_FRAME:AddMessage("/br or /br show - Toggle GUI")
        DEFAULT_CHAT_FRAME:AddMessage("/br start - Start monitoring")
        DEFAULT_CHAT_FRAME:AddMessage("/br stop - Stop monitoring") 
        DEFAULT_CHAT_FRAME:AddMessage("/br char <name> - Set main character name")
        DEFAULT_CHAT_FRAME:AddMessage("/br debug - Show debug information")
    end
end

-- Simple event scheduling system for vanilla WoW
Bankraider.ScheduledEvents = {}
Bankraider.RepeatingEvents = {}

function Bankraider:ScheduleEvent(eventName, func, delay)
    local time = GetTime() + delay
    Bankraider.ScheduledEvents[eventName] = {time = time, func = func}
end

function Bankraider:ScheduleRepeatingEvent(eventName, func, interval, object)
    local time = GetTime() + interval
    Bankraider.RepeatingEvents[eventName] = {time = time, func = func, interval = interval, object = object}
    return eventName
end

function Bankraider:CancelScheduledEvent(eventName)
    Bankraider.ScheduledEvents[eventName] = nil
    Bankraider.RepeatingEvents[eventName] = nil
end

function Bankraider:ProcessScheduledEvents()
    local currentTime = GetTime()
    
    -- Process one-time events
    for eventName, eventData in pairs(Bankraider.ScheduledEvents) do
        if currentTime >= eventData.time then
            eventData.func()
            Bankraider.ScheduledEvents[eventName] = nil
        end
    end
    
    -- Process repeating events
    for eventName, eventData in pairs(Bankraider.RepeatingEvents) do
        if currentTime >= eventData.time then
            if eventData.object then
                eventData.func(eventData.object)
            else
                eventData.func()
            end
            eventData.time = currentTime + eventData.interval
        end
    end
end

-- Create event frame and register events
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PARTY_MEMBERS_CHANGED")
eventFrame:RegisterEvent("RAID_ROSTER_UPDATE")
eventFrame:RegisterEvent("PARTY_LEADER_CHANGED")
eventFrame:RegisterEvent("PARTY_LOOT_METHOD_CHANGED")

eventFrame:SetScript("OnEvent", function()
    Bankraider:OnEvent(event)
end)

eventFrame:SetScript("OnUpdate", function()
    Bankraider:ProcessScheduledEvents()
end)
