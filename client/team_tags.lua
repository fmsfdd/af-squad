local RESOURCE_NAME = GetCurrentResourceName()
local MAX_RENDER_DISTANCE = 250.0
local REFRESH_MEMBERS_MS = 2500
local TAG_POSITION_MS = 5
local TAG_HEIGHT_OFFSET_Z = 0.22
local TAG_HEAD_BONE = 31086 -- SKEL_Head
local TAG_SCREEN_LIFT = 0.004
local TAG_DUI_WIDTH = 220
local TAG_DUI_HEIGHT = 104
local TAG_MAX_DISTANCE_SQ = MAX_RENDER_DISTANCE * MAX_RENDER_DISTANCE
local TAG_SPRITE_BASE_SCALE = 0.088
local TAG_SPRITE_MIN_SCALE = 0.046
local TAG_SCALE_DECAY_DIST = 115.0
local TAG_DUI_URL = ("nui://%s/web/build/index.html?dui=teamtag"):format(RESOURCE_NAME)

local localServerId = 0
local squadId = 0
local teamMembers = {} -- [serverId] = { name = string }
local teamMemberEntries = {} -- { { id = number, name = string }, ... } — iteration cache
local duiByServerId = {} -- [serverId] = { dui = OxDui, lastDistanceText = string }
local visibleTagDraws = {} -- rebuilt by position thread, consumed by render thread

local function isTeammateDuiEnabled()
    return Config and Config.TeammateDui ~= false
end

local function tagScaleForDistance(dist)
    local scale = TAG_SPRITE_BASE_SCALE * math.exp(-dist / TAG_SCALE_DECAY_DIST)
    return math.max(TAG_SPRITE_MIN_SCALE, scale)
end

local function cleanupMemberDui(serverId)
    local entry = duiByServerId[serverId]
    if not entry then return end
    if entry.dui then
        entry.dui:remove()
    end
    duiByServerId[serverId] = nil
end

local function cleanupAllDuis()
    for serverId, _ in pairs(duiByServerId) do
        cleanupMemberDui(serverId)
    end
end

local function ensureMemberDui(serverId, name)
    if not isTeammateDuiEnabled() then
        return nil
    end

    local existing = duiByServerId[serverId]
    if existing then
        return existing
    end

    local dui = lib.dui:new({
        url = TAG_DUI_URL,
        width = TAG_DUI_WIDTH,
        height = TAG_DUI_HEIGHT,
    })

    local entry = {
        dui = dui,
        lastDistanceText = "",
    }
    duiByServerId[serverId] = entry

    dui:sendMessage({
        type = "setTeamTagData",
        name = name or ("ID " .. tostring(serverId)),
        distance = "",
    })

    return entry
end

local function setTeamMembers(nextMembers)
    local old = teamMembers
    teamMembers = nextMembers

    local entries = {}
    for serverId, member in pairs(nextMembers) do
        entries[#entries + 1] = { id = serverId, name = member.name }
    end
    teamMemberEntries = entries

    for serverId, _ in pairs(old) do
        if not teamMembers[serverId] then
            cleanupMemberDui(serverId)
        end
    end
end

local function refreshTeamMembers()
    if not isTeammateDuiEnabled() then
        setTeamMembers({})
        return
    end

    local squadResult = lib.callback.await("squad:getPlayerSquad", false)
    squadId = (squadResult and tonumber(squadResult.squadID)) or 0

    if squadId <= 0 then
        setTeamMembers({})
        return
    end

    local rows = lib.callback.await("squad:getSquadMembers", false, squadId) or {}
    local nextMembers = {}

    for _, row in ipairs(rows) do
        local memberId = tonumber(row.id) or 0
        if memberId > 0 and memberId ~= localServerId and row.online ~= false then
            local fullName = tostring(row.name or ("ID " .. tostring(memberId)))
            local firstName = fullName:match("^%S+") or fullName
            nextMembers[memberId] = { name = firstName }
        end
    end

    setTeamMembers(nextMembers)
end

CreateThread(function()
    localServerId = GetPlayerServerId(PlayerId())
    refreshTeamMembers()
end)

RegisterNetEvent("squad:updateSquadMembers", function()
    refreshTeamMembers()
end)

RegisterNetEvent("squad:setCurrentSquad", function()
    refreshTeamMembers()
end)

RegisterNetEvent("squad:youWereKicked", function()
    setTeamMembers({})
end)

RegisterNetEvent("squad:squadDestroyed", function()
    setTeamMembers({})
end)

CreateThread(function()
    while true do
        Wait(REFRESH_MEMBERS_MS)
        refreshTeamMembers()
    end
end)

CreateThread(function()
    local texAspect = TAG_DUI_WIDTH / TAG_DUI_HEIGHT
    local screenAspect = GetAspectRatio(false)
    local lastAspectAt = 0
    local ASPECT_CACHE_MS = 2000

    while true do
        if not isTeammateDuiEnabled() then
            visibleTagDraws = {}
            if next(duiByServerId) then
                cleanupAllDuis()
            end
            Wait(500)
            goto continue
        end

        if #teamMemberEntries == 0 then
            visibleTagDraws = {}
            Wait(350)
            goto continue
        end

        if IsPauseMenuActive() then
            visibleTagDraws = {}
            Wait(250)
            goto continue
        end

        local now = GetGameTimer()

        if now - lastAspectAt >= ASPECT_CACHE_MS then
            screenAspect = GetAspectRatio(false)
            lastAspectAt = now
        end

        local myPed = PlayerPedId()
        if not myPed or myPed == 0 then
            visibleTagDraws = {}
            Wait(200)
            goto continue
        end

        local myCoords = GetEntityCoords(myPed)
        local nextDraws = {}

        for i = 1, #teamMemberEntries do
            local member = teamMemberEntries[i]
            local serverId = member.id
            local playerIdx = GetPlayerFromServerId(serverId)
            if playerIdx and playerIdx ~= -1 and NetworkIsPlayerActive(playerIdx) then
                local ped = GetPlayerPed(playerIdx)
                if ped and ped ~= 0 and DoesEntityExist(ped) and not IsEntityDead(ped) then
                    local headPos = GetPedBoneCoords(ped, TAG_HEAD_BONE, 0.0, 0.0, 0.0)
                    local tagPos = vector3(headPos.x, headPos.y, headPos.z + TAG_HEIGHT_OFFSET_Z)

                    local diff = tagPos - myCoords
                    local distSq = (diff.x * diff.x) + (diff.y * diff.y) + (diff.z * diff.z)
                    if distSq <= TAG_MAX_DISTANCE_SQ then
                        local onScreen, sx, sy = GetScreenCoordFromWorldCoord(tagPos.x, tagPos.y, tagPos.z)
                        if onScreen then
                            local duiEntry = ensureMemberDui(serverId, member.name)
                            if duiEntry and duiEntry.dui then
                                local playerDist = math.sqrt(distSq)
                                local distanceText = ("%dm"):format(math.floor(playerDist + 0.5))
                                if duiEntry.lastDistanceText ~= distanceText then
                                    duiEntry.lastDistanceText = distanceText
                                    duiEntry.dui:sendMessage({
                                        type = "setTeamTagData",
                                        name = member.name,
                                        distance = distanceText,
                                    })
                                end

                                local scale = tagScaleForDistance(playerDist)
                                local spriteH = scale * screenAspect / texAspect
                                nextDraws[#nextDraws + 1] = {
                                    serverId = serverId,
                                    sx = sx,
                                    drawY = sy - spriteH * 0.42 - TAG_SCREEN_LIFT,
                                    scale = scale,
                                    spriteH = spriteH,
                                }
                            end
                        end
                    end
                end
            end
        end

        visibleTagDraws = nextDraws
        Wait(TAG_POSITION_MS)

        ::continue::
    end
end)

CreateThread(function()
    while true do
        if not isTeammateDuiEnabled() or IsPauseMenuActive() or #visibleTagDraws == 0 then
            Wait(250)
            goto continue
        end

        for i = 1, #visibleTagDraws do
            local tag = visibleTagDraws[i]
            local duiEntry = duiByServerId[tag.serverId]
            if duiEntry and duiEntry.dui and IsDuiAvailable(duiEntry.dui.duiObject) then
                DrawSprite(
                    duiEntry.dui.dictName,
                    duiEntry.dui.txtName,
                    tag.sx,
                    tag.drawY,
                    tag.scale,
                    tag.spriteH,
                    0.0,
                    255,
                    255,
                    255,
                    255
                )
            end
        end

        Wait(1)

        ::continue::
    end
end)

AddEventHandler("onResourceStop", function(resName)
    if resName ~= RESOURCE_NAME then return end
    cleanupAllDuis()
end)
