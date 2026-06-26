local SquadID = 0
local isSquadLeader = false
local SquadBlips = {}

-- Map calibration for converting GTA world coords -> atlas normalized coords (0..1).
-- This mirrors the linear transform used in the crimetablet map, but the atlas image
-- may need different values depending on the `atlas1` artwork.
-- IMPORTANT: set these to the *actual* atlas image pixel dimensions.
-- Your current atlas is 1920x2377.
local ATLAS_WIDTH_PX = 1920.0
local ATLAS_HEIGHT_PX = 2377.0
local ATLAS_ZERO_X_PX = 980.3
local ATLAS_ZERO_Y_PX = 1580.7
local ATLAS_SCALE_X = 0.1995
local ATLAS_SCALE_Y = 0.1995
local ATLAS_INVERT_X = false
local ATLAS_INVERT_Y = true

local function clamp01(v)
    if v < 0.0 then return 0.0 end
    if v > 1.0 then return 1.0 end
    return v
end

local function worldToAtlasNormalized(x, y)
    local sx = ATLAS_INVERT_X and -1.0 or 1.0
    local sy = ATLAS_INVERT_Y and -1.0 or 1.0
    local pixelX = ATLAS_ZERO_X_PX + (x * ATLAS_SCALE_X * sx)
    local pixelY = ATLAS_ZERO_Y_PX + (y * ATLAS_SCALE_Y * sy)
    return clamp01(pixelX / ATLAS_WIDTH_PX), clamp01(pixelY / ATLAS_HEIGHT_PX)
end

local function worldToAtlasDebug(x, y)
    local sx = ATLAS_INVERT_X and -1.0 or 1.0
    local sy = ATLAS_INVERT_Y and -1.0 or 1.0
    local pixelX = ATLAS_ZERO_X_PX + (x * ATLAS_SCALE_X * sx)
    local pixelY = ATLAS_ZERO_Y_PX + (y * ATLAS_SCALE_Y * sy)
    local nx = clamp01(pixelX / ATLAS_WIDTH_PX)
    local ny = clamp01(pixelY / ATLAS_HEIGHT_PX)
    return nx, ny, pixelX, pixelY
end

local function syncPlayerSquadState()
    local result = lib.callback.await("squad:getPlayerSquad", false)
    if not result then
        return false
    end

    SquadID = tonumber(result.squadID) or 0
    isSquadLeader = result.isLeader == true
    return true
end

local function captureAndUploadAvatar()
    if GetResourceState("MugShotBase64") ~= "started" then
        return
    end

    local ped = PlayerPedId()
    if not ped or ped == 0 then
        return
    end

    local ok, mugshot = pcall(function()
        return exports["MugShotBase64"]:GetMugShotBase64(ped, true)
    end)
    if not ok or type(mugshot) ~= "string" or mugshot == "" then
        return
    end

    TriggerServerEvent("squad:submitAvatar", mugshot)
end

Bridge.RegisterPlayerLoad(function()

    if not syncPlayerSquadState() then
        return
    end
    captureAndUploadAvatar()

end)

CreateThread(function()
    syncPlayerSquadState()
end)

RegisterNetEvent("squad:createBlip", function(name, data)
    if data == nil then
        return print("Invalid data passed to squad:createBlip")
    end

    if FindBlipByName(name) then
        TriggerEvent("squad:removeBlip", name)
    end

    local blip = nil
    if data.entity then
        blip = AddBlipForEntity(data.entity)
    elseif data.netId then
        blip = AddBlipForEntity(NetworkGetEntityFromNetworkId(data.netId))
    elseif data.radius then
        blip = AddBlipForRadius(data.coords.x, data.coords.y, data.coords.z, data.radius)
    else
        blip = AddBlipForCoord(data.coords)
    end

    data.color = data.color or 1
    data.alpha = data.alpha or 255

    if not data.radius then
        data.sprite = data.sprite or 1
        data.scale = data.scale or 0.7
        data.label = data.label or "NO LABEL FOUND"

        SetBlipSprite(blip, data.sprite)
        SetBlipScale(blip, data.scale)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentSubstringPlayerName(data.label)
        EndTextCommandSetBlipName(blip)
    end

    SetBlipColour(blip, data.color)
    SetBlipAlpha(blip, data.alpha)

    if data.route then
        SetBlipRoute(blip, true)
        data.routeColor = data.routeColor or data.color
        SetBlipRouteColour(blip, data.routeColor)
    end

    SquadBlips[#SquadBlips + 1] = { name = name, blip = blip }
end)

RegisterNetEvent("squad:removeBlip", function(name)
    local i = FindBlipByName(name)
    if i then
        local blip = SquadBlips[i].blip
        SetBlipRoute(blip, false)
        RemoveBlip(blip)
        SquadBlips[i] = nil
    end
end)

function FindBlipByName(name)
    for i = 1, #SquadBlips do
        if SquadBlips[i] ~= nil and SquadBlips[i].name == name then
            return i
        end
    end
    return false
end

exports("GetSquadID", function()
    return SquadID
end)

exports("IsSquadLeader", function()
    return isSquadLeader
end)

RegisterNUICallback("getSquadID", function(_, cb)
    cb(SquadID or 0)
end)

RegisterNUICallback("isSquadLeader", function(_, cb)
    cb(isSquadLeader or false)
end)

RegisterNUICallback("getSquadLimit", function(_, cb)
    cb((Config and tonumber(Config.SquadLimit)) or 6)
end)

RegisterNUICallback("getSquadName", function(squadID, cb)
    if not squadID or squadID == 0 then
        return cb("")
    end

    lib.callback("squad:getSquadName", false, function(name)
        cb(name or "")
    end, squadID)
end)

RegisterNUICallback("squad:getSquadMembers", function(squadID, cb)
    if not squadID or squadID == 0 then
        return cb({})
    end

    lib.callback("squad:getSquadMembers", false, function(members)
        cb(members or {})
    end, squadID)
end)

RegisterNUICallback("squad:getActiveSquads", function(_, cb)
    lib.callback("squad:getActiveSquads", false, function(squads)
        cb(squads or {})
    end)
end)

RegisterNUICallback("createSquad", function(data, cb)
    local name = data.name

    if not name or name == "" then
        return cb(false)
    end

    lib.callback("squad:requestCreateSquad", false, function(result)
        if result and result.squadID then
            SquadID = result.squadID
            isSquadLeader = true
            cb(true)
        else
            cb(false)
        end
    end, name)
end)

RegisterNUICallback("joinSquad", function(data, cb)
    if not data.squadID or data.squadID == 0 then
        return cb(false)
    end

    lib.callback("squad:requestJoinSquad", false, function(success)
        if success then
            SquadID = data.squadID
            isSquadLeader = false
            cb(true)
        else
            cb(false)
        end
    end, data.squadID, data.password)
end)

RegisterNUICallback("leaveSquad", function(squadID, cb)
    if not squadID or squadID == 0 then
        return cb(false)
    end

    TriggerServerEvent("squad:leaveSquad", squadID)
    SquadID = 0
    isSquadLeader = false
    cb(true)
end)

RegisterNetEvent("squad:squadDestroyed", function()
    SquadID = 0
    isSquadLeader = false

    for i = 1, #SquadBlips do
        if SquadBlips[i] then
            RemoveBlip(SquadBlips[i].blip)
            SquadBlips[i] = nil
        end
    end
end)

RegisterNetEvent("squad:youWereKicked", function(squadID)
    SquadID = 0
    isSquadLeader = false

    for i = 1, #SquadBlips do
        if SquadBlips[i] then
            RemoveBlip(SquadBlips[i].blip)
            SquadBlips[i] = nil
        end
    end

    SendReactMessage("squad:youWereKicked", squadID)
    SendReactMessage("squad:updateSquadMembers", 0)
end)

RegisterNetEvent("squad:updateSquadMembers", function(squadID)
    syncPlayerSquadState()
    SendReactMessage("squad:updateSquadMembers", squadID)
end)

RegisterNetEvent("squad:setCurrentSquad", function(squadID, leaderState)
    SquadID = tonumber(squadID) or 0
    isSquadLeader = leaderState == true
    SendReactMessage("squad:updateSquadMembers", SquadID)
end)

RegisterNetEvent("squad:captureAvatar", function()
    captureAndUploadAvatar()
end)

RegisterNetEvent("squad:receiveInvite", function(data)
    if not data or not data.squadID or not data.inviterSource then
        return
    end

    local inviterName = data.inviterName or ("ID " .. tostring(data.inviterSource))
    local squadName = data.squadName or ("Squad #" .. tostring(data.squadID))

    local result = lib.alertDialog({
        header = "Squad Invite",
        content = inviterName .. " invited you to join " .. squadName .. ".",
        centered = true,
        cancel = true,
        labels = {
            confirm = "Accept",
            cancel = "Decline"
        }
    })

    TriggerServerEvent("squad:respondInvite", {
        squadID = data.squadID,
        inviterSource = data.inviterSource,
        accepted = result == "confirm"
    })
end)

RegisterNUICallback("squad:kickMember", function(data, cb)
    local result = lib.callback.await("squad:kickMember", false, data)
    cb(result)
end)

RegisterNUICallback("squad:invitePlayer", function(data, cb)
    local result = lib.callback.await("squad:invitePlayer", false, data)
    cb(result)
end)

RegisterNUICallback("squad:promoteMember", function(data, cb)
    local result = lib.callback.await("squad:promoteMember", false, data)
    cb(result)
end)

RegisterNUICallback("squad:demoteMember", function(data, cb)
    local result = lib.callback.await("squad:demoteMember", false, data)
    cb(result)
end)

RegisterNUICallback("squad:getWaypoints", function(squadID, cb)
    if not squadID or squadID == 0 then
        return cb({})
    end

    local result = lib.callback.await("squad:getWaypoints", false, squadID)
    cb(result or {})
end)

RegisterNUICallback("squad:addWaypoint", function(data, cb)
    local result = lib.callback.await("squad:addWaypoint", false, data)
    cb(result == true)
end)

RegisterNUICallback("squad:removeWaypoint", function(data, cb)
    local result = lib.callback.await("squad:removeWaypoint", false, data)
    cb(result == true)
end)

RegisterNUICallback("squad:clearWaypoints", function(squadID, cb)
    local result = lib.callback.await("squad:clearWaypoints", false, squadID)
    cb(result == true)
end)

RegisterNetEvent("squad:waypointsUpdated", function(squadID)
    SendReactMessage("squad:waypointsUpdated", squadID)
end)

local cachedMemberWorldById = {}

RegisterNUICallback("squad:setMemberWaypoint", function(data, cb)
    local memberId = tonumber(data and data.memberId)
    local memberName = tostring(data and data.memberName or "Member")
    if not memberId or memberId <= 0 then
        return cb(false)
    end

    local x, y
    local myServerId = GetPlayerServerId(PlayerId())

    if memberId == myServerId then
        local ped = PlayerPedId()
        if not ped or ped == 0 then
            return cb(false)
        end
        local coords = GetEntityCoords(ped)
        x, y = coords.x, coords.y
    else
        local cached = cachedMemberWorldById[memberId]
        if not cached then
            Bridge.Notify(("Could not locate %s on the map."):format(memberName), "error")
            return cb(false)
        end
        x, y = cached.x, cached.y
    end

    SetNewWaypoint(x, y)
    Bridge.Notify(("Waypoint set to %s's location."):format(memberName), "success")
    cb(true)
end)

CreateThread(function()
    local nextMemberRefreshAt = 0
    local cachedMembersPayload = {}

    while true do
        Wait(500)

        if not IsNuiFocused() then
            SendReactMessage("squad:memberPositions", {})
            goto continue
        end

        local ped = PlayerPedId()
        if not ped or ped == 0 then
            SendReactMessage("squad:memberPositions", {})
            goto continue
        end

        local c = GetEntityCoords(ped)
        local nx, ny, px, py = worldToAtlasDebug(c.x, c.y)
        SendReactMessage("squad:playerPos", { nx = nx, ny = ny, x = c.x, y = c.y, pixelX = px, pixelY = py })

        local now = GetGameTimer()
        if now >= nextMemberRefreshAt then
            nextMemberRefreshAt = now + 1500
            if SquadID and SquadID > 0 then
                local rows = lib.callback.await("squad:getLiveMemberWorldPositions", false, SquadID) or {}
                local membersPayload = {}
                for _, row in ipairs(rows) do
                    local wx = tonumber(row.x)
                    local wy = tonumber(row.y)
                    local memberSrc = tonumber(row.id) or 0
                    if wx and wy and memberSrc > 0 then
                        cachedMemberWorldById[memberSrc] = {
                            x = wx,
                            y = wy,
                            name = tostring(row.name or "Unknown"),
                        }
                        local mnx, mny = worldToAtlasNormalized(wx, wy)
                        membersPayload[#membersPayload + 1] = {
                            id = memberSrc,
                            name = tostring(row.name or "Unknown"),
                            nx = mnx,
                            ny = mny
                        }
                    end
                end
                cachedMembersPayload = membersPayload
            else
                cachedMembersPayload = {}
                cachedMemberWorldById = {}
            end
        end
        SendReactMessage("squad:memberPositions", cachedMembersPayload)

        ::continue::
    end
end)

