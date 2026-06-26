local RESOURCE_NAME = GetCurrentResourceName()
local MAX_RENDER_DISTANCE = 250.0
local REFRESH_MEMBERS_MS = 2500
local DISTANCE_UPDATE_MS = 200
local TAG_HEIGHT_OFFSET_Z = 1.05
local TAG_DUI_WIDTH = 1920
local TAG_DUI_HEIGHT = 1080
local TAG_BASE_WIDTH = 2.3
local TAG_DISTANCE_SCALE_FACTOR = 0.90
local TAG_MAX_DISTANCE_SQ = MAX_RENDER_DISTANCE * MAX_RENDER_DISTANCE
local TAG_ALWAYS_ON_TOP = true
local TAG_SPRITE_BASE_SCALE = 0.34
local TAG_SPRITE_MIN_SCALE = 0.12
local TAG_SPRITE_DISTANCE_FALLOFF = 0.00055
local TAG_SPRITE_HEIGHT_MULT = 1.9

local localServerId = 0
local squadId = 0
local teamMembers = {} -- [serverId] = { name = string }
local duiByServerId = {} -- [serverId] = { dui, handle, txd, txn, lastDistanceText }

local function isTeammateDuiEnabled()
    return Config and Config.TeammateDui ~= false
end

local function norm(v)
    local len = math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
    if len == 0 then return vec3(0, 0, 0) end
    return vec3(v.x / len, v.y / len, v.z / len)
end

local function cross(a, b)
    return vec3(
        a.y * b.z - a.z * b.y,
        a.z * b.x - a.x * b.z,
        a.x * b.y - a.y * b.x
    )
end

local function drawTexturedQuad(pos, width, height, txd, txn)
    local camPos = GetFinalRenderedCamCoord()
    local halfW = width / 2
    local up = vec3(0.0, 0.0, 1.0)
    local toCamera = camPos - pos
    local forward = norm(vec3(toCamera.x, toCamera.y, 0.0))
    local right = norm(cross(up, forward))
    local halfH = height / 2

    local topLeft = pos - (right * halfW) + (up * halfH)
    local topRight = pos + (right * halfW) + (up * halfH)
    local bottomLeft = pos - (right * halfW) - (up * halfH)
    local bottomRight = pos + (right * halfW) - (up * halfH)

    DrawTexturedPoly(
        topRight.x, topRight.y, topRight.z,
        topLeft.x, topLeft.y, topLeft.z,
        bottomLeft.x, bottomLeft.y, bottomLeft.z,
        255, 255, 255, 255,
        txd, txn,
        1.0, 0.0, 0.0,
        0.0, 0.0, 0.0,
        0.0, 1.0, 0.0
    )

    DrawTexturedPoly(
        topRight.x, topRight.y, topRight.z,
        bottomLeft.x, bottomLeft.y, bottomLeft.z,
        bottomRight.x, bottomRight.y, bottomRight.z,
        255, 255, 255, 255,
        txd, txn,
        1.0, 0.0, 0.0,
        0.0, 1.0, 0.0,
        1.0, 1.0, 0.0
    )
end

local function cleanupMemberDui(serverId)
    local entry = duiByServerId[serverId]
    if not entry then return end
    if entry.dui then
        DestroyDui(entry.dui)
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

    local dui = CreateDui(
        ("https://cfx-nui-%s/web/build/index.html?dui=teamtag"):format(RESOURCE_NAME),
        TAG_DUI_WIDTH,
        TAG_DUI_HEIGHT
    )
    local handle = GetDuiHandle(dui)
    if not handle or handle == "" then
        if dui then
            DestroyDui(dui)
        end
        return nil
    end
    local txdName = ("afsquad_tag_txd_%s"):format(serverId)
    local txnName = "tag"
    local txdHandle = CreateRuntimeTxd(txdName)
    if not txdHandle then
        DestroyDui(dui)
        return nil
    end
    CreateRuntimeTextureFromDuiHandle(txdHandle, txnName, handle)

    local entry = {
        dui = dui,
        handle = handle,
        txd = txdName,
        txn = txnName,
        lastDistanceText = "",
    }
    duiByServerId[serverId] = entry

    SendDuiMessage(dui, json.encode({
        type = "setTeamTagData",
        name = name or ("ID " .. tostring(serverId)),
        distance = "",
    }))

    return entry
end

local function setTeamMembers(nextMembers)
    local old = teamMembers
    teamMembers = nextMembers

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
        if memberId > 0 and memberId ~= localServerId then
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
    local lastDistancePushAt = 0
    local aspect = TAG_DUI_WIDTH / TAG_DUI_HEIGHT

    while true do
        local memberCount = 0
        for _ in pairs(teamMembers) do
            memberCount = memberCount + 1
        end

        if not isTeammateDuiEnabled() then
            if next(duiByServerId) then
                cleanupAllDuis()
            end
            Wait(500)
            goto continue
        end

        -- No squad members to render: back off hard.
        if memberCount == 0 then
            Wait(350)
            goto continue
        end

        -- Rendering does not need sub-frame cadence.
        Wait(3)

        if IsPauseMenuActive() then
            goto continue
        end

        local now = GetGameTimer()
        local camPos = GetFinalRenderedCamCoord()

        local myPed = PlayerPedId()
        if not myPed or myPed == 0 then
            goto continue
        end

        local myCoords = GetEntityCoords(myPed)
        local shouldPushDistance = now >= lastDistancePushAt
        if shouldPushDistance then
            lastDistancePushAt = now + DISTANCE_UPDATE_MS
        end

        for serverId, member in pairs(teamMembers) do
            local playerIdx = GetPlayerFromServerId(serverId)
            if playerIdx and playerIdx ~= -1 and NetworkIsPlayerActive(playerIdx) then
                local ped = GetPlayerPed(playerIdx)
                if ped and ped ~= 0 and DoesEntityExist(ped) and not IsEntityDead(ped) then
                    local pedPos = GetEntityCoords(ped)
                    local tagPos = vector3(pedPos.x, pedPos.y, pedPos.z + TAG_HEIGHT_OFFSET_Z)

                    local diff = tagPos - myCoords
                    local distSq = (diff.x * diff.x) + (diff.y * diff.y) + (diff.z * diff.z)
                    if distSq <= TAG_MAX_DISTANCE_SQ then
                        local onScreen, sx, sy = GetScreenCoordFromWorldCoord(tagPos.x, tagPos.y, tagPos.z)
                        if onScreen then
                            local duiEntry = ensureMemberDui(serverId, member.name)
                            if not duiEntry then
                                goto continue_member
                            end

                            if shouldPushDistance then
                                local distance = math.sqrt(distSq)
                                local distanceText = ("%dm"):format(math.floor(distance + 0.5))
                                if duiEntry.lastDistanceText ~= distanceText then
                                    duiEntry.lastDistanceText = distanceText
                                    SendDuiMessage(duiEntry.dui, json.encode({
                                        type = "setTeamTagData",
                                        name = member.name,
                                        distance = distanceText,
                                    }))
                                end
                            end

                            local available = IsDuiAvailable(duiEntry.dui)
                            if available then
                                local camDist = #(camPos - tagPos)
                                if TAG_ALWAYS_ON_TOP then
                                    -- 2D HUD render: stays visible over world geometry.
                                    local scale = math.max(
                                        TAG_SPRITE_MIN_SCALE,
                                        TAG_SPRITE_BASE_SCALE - (camDist * TAG_SPRITE_DISTANCE_FALLOFF)
                                    )
                                    DrawSprite(
                                        duiEntry.txd,
                                        duiEntry.txn,
                                        sx,
                                        sy,
                                        scale,
                                        (scale / aspect) * TAG_SPRITE_HEIGHT_MULT,
                                        0.0,
                                        255,
                                        255,
                                        255,
                                        245
                                    )
                                else
                                    local width = TAG_BASE_WIDTH * (1.0 + (camDist * TAG_DISTANCE_SCALE_FACTOR))
                                    local height = width / (TAG_DUI_WIDTH / TAG_DUI_HEIGHT)
                                    drawTexturedQuad(tagPos, width, height, duiEntry.txd, duiEntry.txn)
                                end
                            end
                        end
                    end
                end
            end
            ::continue_member::
        end

        ::continue::
    end
end)

AddEventHandler("onResourceStop", function(resName)
    if resName ~= RESOURCE_NAME then return end
    cleanupAllDuis()
end)

