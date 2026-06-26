local PendingInvites = {}
local SquadLimit = (Config and tonumber(Config.SquadLimit)) or 6
local SquadCache = {
    squads = {}, -- [squadID] = { id, name, members = {[citizenid]=member}, waypoints = {[id]=waypoint} }
    playerToSquad = {} -- [citizenid] = squadID
}
local AvatarCache = {} -- [citizenid] = data:image/...;base64,...
local AvatarCaptureCooldown = {} -- [citizenid] = os.time() when next capture is allowed
local AVATAR_CAPTURE_COOLDOWN_SECONDS = 180
local AVATAR_MAX_LENGTH = 1024 * 1024

local function normalizeAvatarData(value)
    if type(value) ~= "string" then
        return nil
    end
    local cleaned = value:gsub("^%s+", ""):gsub("%s+$", "")
    if cleaned == "" or #cleaned > AVATAR_MAX_LENGTH then
        return nil
    end
    if cleaned:find("^data:image/", 1, false) then
        return cleaned
    end
    return "data:image/jpeg;base64," .. cleaned
end

local function setCachedAvatar(citizenid, avatarData)
    if not citizenid or citizenid == "" then
        return
    end
    local normalized = normalizeAvatarData(avatarData)
    if not normalized then
        return
    end
    AvatarCache[tostring(citizenid)] = normalized
end

local function upsertAvatarToDatabase(citizenid, avatarData)
    if not citizenid or citizenid == "" then
        return
    end
    local normalized = normalizeAvatarData(avatarData)
    if not normalized then
        return
    end
    MySQL.update.await([[
        INSERT INTO af_player_avatars (citizenid, avatar_base64, updated_at)
        VALUES (?, ?, NOW())
        ON DUPLICATE KEY UPDATE avatar_base64 = VALUES(avatar_base64), updated_at = NOW()
    ]], { tostring(citizenid), normalized })
    AvatarCache[tostring(citizenid)] = normalized
end

local function queueAvatarCapture(src, reason)
    local playerSrc = tonumber(src)
    if not playerSrc or playerSrc <= 0 then
        return
    end
    if GetResourceState("MugShotBase64") ~= "started" then
        return
    end

    local citizenid = Bridge.GetPlayerIdentifier(playerSrc)
    if not citizenid or citizenid == "" then
        return
    end

    local now = os.time()
    local nextAllowedAt = AvatarCaptureCooldown[citizenid] or 0
    if now < nextAllowedAt then
        return
    end
    AvatarCaptureCooldown[citizenid] = now + AVATAR_CAPTURE_COOLDOWN_SECONDS

    TriggerClientEvent("squad:captureAvatar", playerSrc, reason or "manual")
end

RegisterNetEvent("squad:submitAvatar", function(avatarData)
    local src = source
    local citizenid = Bridge.GetPlayerIdentifier(src)
    if not citizenid or citizenid == "" then
        return
    end

    local normalized = normalizeAvatarData(avatarData)
    if not normalized then
        return
    end

    upsertAvatarToDatabase(citizenid, normalized)

    local squadID = tonumber(SquadCache.playerToSquad[tostring(citizenid)]) or 0
    if squadID and squadID > 0 then
        syncSquadMembersUI(squadID)
    end
end)

local function isOwnerFlag(value)
    if value == true then
        return true
    end
    return tonumber(value) == 1
end

local function getPlayerCharName(playerId)
    return Bridge.GetPlayerName(playerId) or "Unknown"
end

local function ensureSquadEntry(squadID, name)
    local id = tonumber(squadID) or 0
    if id <= 0 then
        return nil
    end
    if not SquadCache.squads[id] then
        SquadCache.squads[id] = {
            id = id,
            name = tostring(name or ("Squad " .. tostring(id))),
            members = {},
            waypoints = {}
        }
    elseif name and name ~= "" then
        SquadCache.squads[id].name = tostring(name)
    end
    return SquadCache.squads[id]
end

local function addOrUpdateCachedMember(squadID, member)
    local squad = ensureSquadEntry(squadID)
    if not squad or not member or not member.citizenid then
        return
    end
    local citizenid = tostring(member.citizenid)
    squad.members[citizenid] = {
        citizenid = citizenid,
        player_name = member.player_name or "Unknown",
        role = member.role or "member",
        is_owner = isOwnerFlag(member.is_owner)
    }
    SquadCache.playerToSquad[citizenid] = squad.id
end

local function removeCachedMember(squadID, citizenid)
    local squad = SquadCache.squads[tonumber(squadID) or 0]
    if not squad or not citizenid then
        return
    end
    local id = tostring(citizenid)
    squad.members[id] = nil
    if SquadCache.playerToSquad[id] == squad.id then
        SquadCache.playerToSquad[id] = nil
    end
end

local function setCachedWaypoint(squadID, waypoint)
    local squad = ensureSquadEntry(squadID)
    if not squad or not waypoint or not waypoint.id then
        return
    end
    squad.waypoints[tonumber(waypoint.id)] = waypoint
end

local function removeCachedWaypoint(squadID, waypointID)
    local squad = SquadCache.squads[tonumber(squadID) or 0]
    if not squad then
        return
    end
    squad.waypoints[tonumber(waypointID) or 0] = nil
end

local function clearCachedWaypoints(squadID)
    local squad = SquadCache.squads[tonumber(squadID) or 0]
    if squad then
        squad.waypoints = {}
    end
end

local function rebuildSquadMemberIndex(squadID)
    local squad = SquadCache.squads[tonumber(squadID) or 0]
    if not squad then
        return
    end
    for citizenid, mappedSquadID in pairs(SquadCache.playerToSquad) do
        if mappedSquadID == squad.id then
            SquadCache.playerToSquad[citizenid] = nil
        end
    end
    for citizenid, _ in pairs(squad.members) do
        SquadCache.playerToSquad[citizenid] = squad.id
    end
end

local function deleteCachedSquad(squadID)
    local id = tonumber(squadID) or 0
    local squad = SquadCache.squads[id]
    if not squad then
        return
    end
    for citizenid, _ in pairs(squad.members) do
        if SquadCache.playerToSquad[citizenid] == id then
            SquadCache.playerToSquad[citizenid] = nil
        end
    end
    SquadCache.squads[id] = nil
end

local function loadSquadCacheFromDatabase()
    SquadCache.squads = {}
    SquadCache.playerToSquad = {}
    AvatarCache = {}

    local squads = MySQL.query.await("SELECT id, name FROM af_squads") or {}
    for _, row in ipairs(squads) do
        ensureSquadEntry(tonumber(row.id) or 0, row.name)
    end

    local members = MySQL.query.await(
        "SELECT squad_id, citizenid, player_name, role, is_owner FROM af_squad_members"
    ) or {}
    for _, row in ipairs(members) do
        addOrUpdateCachedMember(tonumber(row.squad_id) or 0, {
            citizenid = row.citizenid,
            player_name = row.player_name,
            role = row.role,
            is_owner = row.is_owner
        })
    end

    local waypoints = MySQL.query.await(
        "SELECT id, squad_id, label, icon_key, color, nx, ny FROM af_squad_waypoints"
    ) or {}
    for _, row in ipairs(waypoints) do
        setCachedWaypoint(tonumber(row.squad_id) or 0, {
            id = tonumber(row.id),
            label = row.label,
            icon_key = row.icon_key or "danger",
            color = row.color or "#cd412b",
            nx = tonumber(row.nx) or 0,
            ny = tonumber(row.ny) or 0
        })
    end

    local avatars = MySQL.query.await(
        "SELECT citizenid, avatar_base64 FROM af_player_avatars"
    ) or {}
    for _, row in ipairs(avatars) do
        setCachedAvatar(row.citizenid, row.avatar_base64)
    end
end

CreateThread(function()
    loadSquadCacheFromDatabase()
end)

local function buildOnlineIdentifierIndex()
    local index = {}
    local players = Bridge.GetPlayers() or {}
    for _, src in ipairs(players) do
        local identifier = Bridge.GetPlayerIdentifier(src)
        if identifier then
            index[tostring(identifier)] = src
        end
    end
    return index
end

local function getPlayerSquadRowByIdentifier(identifier)
    if not identifier then
        return nil
    end
    local squadID = SquadCache.playerToSquad[identifier]
    if not squadID then
        return nil
    end
    local squad = SquadCache.squads[squadID]
    local member = squad and squad.members[identifier]
    if not squad or not member then
        return nil
    end
    return {
        squad_id = squad.id,
        is_owner = member.is_owner,
        role = member.role,
        name = squad.name
    }
end

local function resolveTargetIdentifier(data)
    local targetIdentifier = data and data.memberCitizenId
    if targetIdentifier and targetIdentifier ~= "" then
        return targetIdentifier
    end

    local memberId = tonumber(data and data.memberId)
    if not memberId or memberId <= 0 then
        return nil
    end

    return Bridge.GetPlayerIdentifier(memberId)
end

local function isMemberOfSquad(squadID, identifier)
    if not squadID or squadID <= 0 or not identifier then
        return false
    end
    local squad = SquadCache.squads[tonumber(squadID) or 0]
    return squad ~= nil and squad.members[tostring(identifier)] ~= nil
end

local function FindSquadByMember(src)
    local identifier = Bridge.GetPlayerIdentifier(src)
    local row = getPlayerSquadRowByIdentifier(identifier)
    return row and (tonumber(row.squad_id) or 0) or 0
end

exports("FindSquadByMember", FindSquadByMember)

local function getOnlineSquadMembers(squadID)
    local members = {}
    local onlineIndex = buildOnlineIdentifierIndex()
    local squad = SquadCache.squads[tonumber(squadID) or 0]
    if not squad then
        return members
    end
    for citizenid, _ in pairs(squad.members) do
        local src = onlineIndex[tostring(citizenid)]
        if src then
            members[#members + 1] = src
        end
    end

    return members
end

local function getSquadMembers(squadID)
    return getOnlineSquadMembers(squadID)
end

exports("getSquadMembers", getSquadMembers)

local function IsSquadLeader(src, squadID)
    local identifier = Bridge.GetPlayerIdentifier(src)
    if not identifier then
        return false
    end

    local squad = SquadCache.squads[tonumber(squadID) or 0]
    local member = squad and squad.members[identifier]
    return member and isOwnerFlag(member.is_owner) or false
end

exports("IsSquadLeader", IsSquadLeader)

local function GetSquadName(squadID)
    local squad = SquadCache.squads[tonumber(squadID) or 0]
    return squad and squad.name or nil
end

exports("GetSquadName", GetSquadName)

function syncSquadMembersUI(squadID)
    local members = getOnlineSquadMembers(squadID)
    for _, memberSrc in ipairs(members) do
        local row = getPlayerSquadRowByIdentifier(Bridge.GetPlayerIdentifier(memberSrc))
        local isLeader = row and isOwnerFlag(row.is_owner) or false
        TriggerClientEvent("squad:setCurrentSquad", memberSrc, squadID, isLeader)
        TriggerClientEvent("squad:updateSquadMembers", memberSrc, squadID)
    end
end

local function CreateBlipForSquad(squadID, name, data)
    if squadID == nil then
        return print("CreateBlipForSquad was sent an invalid squadID: " .. tostring(squadID))
    end

    local members = getOnlineSquadMembers(squadID)
    for i = 1, #members do
        TriggerClientEvent("squad:createBlip", members[i], name, data)
    end
end

exports("CreateBlipForSquad", CreateBlipForSquad)

local function RemoveBlipForSquad(squadID, name)
    if squadID == nil then
        return print("RemoveBlipForSquad was sent an invalid squadID: " .. tostring(squadID))
    end

    local members = getOnlineSquadMembers(squadID)
    for i = 1, #members do
        TriggerClientEvent("squad:removeBlip", members[i], name)
    end
end

exports("RemoveBlipForSquad", RemoveBlipForSquad)

lib.callback.register("squad:getPlayerSquad", function(source)
    local identifier = Bridge.GetPlayerIdentifier(source)
    local row = getPlayerSquadRowByIdentifier(identifier)
    if not row then
        return { squadID = 0, isLeader = false }
    end

    return {
        squadID = tonumber(row.squad_id) or 0,
        isLeader = isOwnerFlag(row.is_owner)
    }
end)

lib.callback.register("squad:requestCreateSquad", function(source, name)
    local src = source
    local identifier = Bridge.GetPlayerIdentifier(src)
    if not identifier then
        return false
    end

    if FindSquadByMember(src) > 0 then
        return false
    end

    local squadName = name or ("Squad " .. tostring(src))
    local squadID = MySQL.insert.await("INSERT INTO af_squads (name) VALUES (?)", { squadName })
    if not squadID then
        return false
    end

    MySQL.insert.await([[
        INSERT INTO af_squad_members (squad_id, citizenid, player_name, is_owner, role)
        VALUES (?, ?, ?, 1, 'owner')
    ]], { squadID, identifier, getPlayerCharName(src) })
    ensureSquadEntry(squadID, squadName)
    addOrUpdateCachedMember(squadID, {
        citizenid = identifier,
        player_name = getPlayerCharName(src),
        is_owner = true,
        role = "owner"
    })

    TriggerClientEvent("squad:setCurrentSquad", src, squadID, true)
    TriggerClientEvent("squad:updateSquadMembers", src, squadID)
    queueAvatarCapture(src, "create_squad")

    return { squadID = squadID, name = squadName, id = src }
end)

lib.callback.register("squad:getSquadName", function(_, squadID)
    return GetSquadName(squadID) or ""
end)

lib.callback.register("squad:getActiveSquads", function()
    local temp = {}
    for squadID, squad in pairs(SquadCache.squads) do
        local memberCount = 0
        for _, _ in pairs(squad.members) do
            memberCount = memberCount + 1
        end
        temp[#temp + 1] = {
            id = squadID,
            name = squad.name,
            private = false,
            members = memberCount
        }
    end
    table.sort(temp, function(a, b) return a.id < b.id end)
    return temp
end)

lib.callback.register("squad:requestJoinSquad", function()
    return false
end)

lib.callback.register("squad:getSquadMembers", function(source, squadID)
    local squad = SquadCache.squads[tonumber(squadID) or 0]
    if not squad then
        return {}
    end
    local myIdentifier = Bridge.GetPlayerIdentifier(source)
    local rows = {}
    for _, row in pairs(squad.members) do
        rows[#rows + 1] = row
    end
    table.sort(rows, function(a, b)
        local ao = isOwnerFlag(a.is_owner) and 1 or 0
        local bo = isOwnerFlag(b.is_owner) and 1 or 0
        if ao ~= bo then
            return ao > bo
        end
        return tostring(a.citizenid) < tostring(b.citizenid)
    end)
    local onlineIndex = buildOnlineIdentifierIndex()
    local members = {}
    for _, row in ipairs(rows) do
        local src = onlineIndex[tostring(row.citizenid)]
        members[#members + 1] = {
            id = src or 0,
            citizenid = row.citizenid,
            name = src and getPlayerCharName(src) or (row.player_name or "Unknown"),
            avatar = AvatarCache[row.citizenid] or nil,
            role = row.role or "member",
            isOwner = isOwnerFlag(row.is_owner),
            online = src ~= nil,
            isSelf = myIdentifier ~= nil
                and tostring(row.citizenid) == tostring(myIdentifier),
        }
    end

    return members
end)

lib.callback.register("squad:getLiveMemberWorldPositions", function(source, squadID)
    local src = source
    local id = tonumber(squadID)
    local identifier = Bridge.GetPlayerIdentifier(src)
    if not id or id <= 0 or not identifier or not isMemberOfSquad(id, identifier) then
        return {}
    end

    local onlineIndex = buildOnlineIdentifierIndex()
    local squad = SquadCache.squads[id]
    if not squad then
        return {}
    end

    local out = {}
    for citizenid, member in pairs(squad.members) do
        local memberSrc = onlineIndex[tostring(citizenid)]
        if memberSrc and memberSrc ~= src then
            local ped = GetPlayerPed(memberSrc)
            if ped and ped ~= 0 then
                local coords = GetEntityCoords(ped)
                out[#out + 1] = {
                    id = memberSrc,
                    name = member and member.player_name or getPlayerCharName(memberSrc),
                    x = coords.x,
                    y = coords.y
                }
            end
        end
    end

    return out
end)

lib.callback.register("squad:getWaypoints", function(source, squadID)
    local src = source
    local id = tonumber(squadID)
    local identifier = Bridge.GetPlayerIdentifier(src)
    if not id or id <= 0 or not isMemberOfSquad(id, identifier) then
        return {}
    end

    local squad = SquadCache.squads[id]
    if not squad then
        return {}
    end
    local markers = {}
    for _, row in pairs(squad.waypoints) do
        markers[#markers + 1] = {
            id = tostring(row.id),
            name = row.label,
            iconKey = row.icon_key or "danger",
            color = row.color or "#cd412b",
            nx = tonumber(row.nx) or 0,
            ny = tonumber(row.ny) or 0
        }
    end
    table.sort(markers, function(a, b) return tonumber(a.id) < tonumber(b.id) end)
    return markers
end)

lib.callback.register("squad:addWaypoint", function(source, data)
    local src = source
    local squadID = tonumber(data and data.squadID)
    local identifier = Bridge.GetPlayerIdentifier(src)
    if not squadID or squadID <= 0 or not isMemberOfSquad(squadID, identifier) then
        return false
    end

    local label = tostring((data and data.name) or ""):sub(1, 96)
    if label == "" then
        return false
    end

    local iconKey = tostring((data and data.iconKey) or "danger"):sub(1, 32)
    local color = tostring((data and data.color) or "#cd412b"):sub(1, 16)
    local nx = tonumber(data and data.nx)
    local ny = tonumber(data and data.ny)
    if not nx or not ny then
        return false
    end

    nx = math.max(0.0, math.min(1.0, nx))
    ny = math.max(0.0, math.min(1.0, ny))

    local inserted = MySQL.insert.await([[
        INSERT INTO af_squad_waypoints (squad_id, label, icon_key, color, nx, ny, created_by)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], { squadID, label, iconKey, color, nx, ny, identifier })
    setCachedWaypoint(squadID, {
        id = inserted,
        label = label,
        icon_key = iconKey,
        color = color,
        nx = nx,
        ny = ny
    })


    if not inserted then
        return false
    end

    syncSquadMembersUI(squadID)
    for _, memberSrc in ipairs(getOnlineSquadMembers(squadID)) do
        TriggerClientEvent("squad:waypointsUpdated", memberSrc, squadID)
    end
    return true
end)

lib.callback.register("squad:removeWaypoint", function(source, data)
    local src = source
    local squadID = tonumber(data and data.squadID)
    local waypointID = tonumber(data and data.waypointId)
    local identifier = Bridge.GetPlayerIdentifier(src)
    if not squadID or squadID <= 0 or not waypointID or waypointID <= 0 then
        return false
    end
    if not isMemberOfSquad(squadID, identifier) then
        return false
    end

    local affected = MySQL.update.await(
        "DELETE FROM af_squad_waypoints WHERE id = ? AND squad_id = ?",
        { waypointID, squadID }
    )
    if not affected or affected < 1 then
        return false
    end
    removeCachedWaypoint(squadID, waypointID)

    syncSquadMembersUI(squadID)
    for _, memberSrc in ipairs(getOnlineSquadMembers(squadID)) do
        TriggerClientEvent("squad:waypointsUpdated", memberSrc, squadID)
    end
    return true
end)

lib.callback.register("squad:clearWaypoints", function(source, squadID)
    local src = source
    local id = tonumber(squadID)
    local identifier = Bridge.GetPlayerIdentifier(src)
    if not id or id <= 0 or not isMemberOfSquad(id, identifier) then
        return false
    end

    MySQL.update.await("DELETE FROM af_squad_waypoints WHERE squad_id = ?", { id })
    clearCachedWaypoints(id)
    syncSquadMembersUI(id)
    for _, memberSrc in ipairs(getOnlineSquadMembers(id)) do
        TriggerClientEvent("squad:waypointsUpdated", memberSrc, id)
    end
    return true
end)

RegisterNetEvent("squad:leaveSquad", function(squadID)
    local src = source
    local identifier = Bridge.GetPlayerIdentifier(src)
    if not identifier or not squadID or squadID == 0 then
        return
    end

    local squad = SquadCache.squads[tonumber(squadID) or 0]
    local row = squad and squad.members[identifier] or nil
    if not row then
        return
    end

    if isOwnerFlag(row.is_owner) then
        local successorIdentifier = nil
        for memberIdentifier, memberRow in pairs(squad.members) do
            if memberIdentifier ~= identifier then
                if not successorIdentifier then
                    successorIdentifier = memberIdentifier
                elseif (memberRow.role == "officer" and squad.members[successorIdentifier].role ~= "officer") then
                    successorIdentifier = memberIdentifier
                elseif memberRow.role == squad.members[successorIdentifier].role and memberIdentifier < successorIdentifier then
                    successorIdentifier = memberIdentifier
                end
            end
        end

        if successorIdentifier then
            MySQL.update.await(
                "UPDATE af_squad_members SET is_owner = 0, role = 'member' WHERE squad_id = ? AND citizenid = ?",
                { squadID, identifier }
            )
            MySQL.update.await(
                "UPDATE af_squad_members SET is_owner = 1, role = 'owner' WHERE squad_id = ? AND citizenid = ?",
                { squadID, successorIdentifier }
            )
            MySQL.update.await(
                "DELETE FROM af_squad_members WHERE squad_id = ? AND citizenid = ?",
                { squadID, identifier }
            )
            addOrUpdateCachedMember(squadID, {
                citizenid = successorIdentifier,
                player_name = squad.members[successorIdentifier].player_name,
                is_owner = true,
                role = "owner"
            })
            removeCachedMember(squadID, identifier)
            syncSquadMembersUI(squadID)
        else
            local members = getOnlineSquadMembers(squadID)
            MySQL.update.await("DELETE FROM af_squads WHERE id = ?", { squadID })
            deleteCachedSquad(squadID)
            for _, memberSrc in ipairs(members) do
                if memberSrc ~= src then
                    TriggerClientEvent("squad:squadDestroyed", memberSrc)
                end
            end
        end
    else
        MySQL.update.await(
            "DELETE FROM af_squad_members WHERE squad_id = ? AND citizenid = ?",
            { squadID, identifier }
        )
        removeCachedMember(squadID, identifier)
        syncSquadMembersUI(squadID)
    end
end)

lib.callback.register("squad:kickMember", function(source, data)
    local src = source
    local squadID = tonumber(data and data.squadID)
    if not squadID then
        return false
    end

    local srcIdentifier = Bridge.GetPlayerIdentifier(src)
    local memberIdentifier = resolveTargetIdentifier(data)
    if not srcIdentifier or not memberIdentifier then
        return false
    end
    if srcIdentifier == memberIdentifier then
        return false
    end

    local squad = SquadCache.squads[tonumber(squadID) or 0]
    local srcMember = squad and squad.members[srcIdentifier]
    local targetMember = squad and squad.members[memberIdentifier]
    if not srcMember or not targetMember or not isOwnerFlag(srcMember.is_owner) or isOwnerFlag(targetMember.is_owner) then
        return false
    end

    local affected = MySQL.update.await([[
        DELETE FROM af_squad_members
        WHERE squad_id = ? AND citizenid = ? AND is_owner = 0
    ]], { squadID, memberIdentifier })

    if not affected or affected < 1 then
        return false
    end
    removeCachedMember(squadID, memberIdentifier)

    local onlineIndex = buildOnlineIdentifierIndex()
    local onlineSrc = onlineIndex[tostring(memberIdentifier)]
    if onlineSrc then
        TriggerClientEvent("squad:youWereKicked", onlineSrc, squadID)
    end
    syncSquadMembersUI(squadID)
    return true
end)

lib.callback.register("squad:promoteMember", function(source, data)
    local src = source
    local squadID = tonumber(data and data.squadID)
    if not squadID then
        return false
    end

    local srcIdentifier = Bridge.GetPlayerIdentifier(src)
    local memberIdentifier = resolveTargetIdentifier(data)
    if not srcIdentifier or not memberIdentifier then
        return false
    end
    if srcIdentifier == memberIdentifier then
        return false
    end

    local squad = SquadCache.squads[tonumber(squadID) or 0]
    local srcMember = squad and squad.members[srcIdentifier]
    local targetMember = squad and squad.members[memberIdentifier]
    if not srcMember or not targetMember or not isOwnerFlag(srcMember.is_owner) then
        return false
    end

    MySQL.update.await(
        "UPDATE af_squad_members SET is_owner = 0, role = 'officer' WHERE squad_id = ? AND citizenid = ?",
        { squadID, srcIdentifier }
    )
    MySQL.update.await(
        "UPDATE af_squad_members SET is_owner = 1, role = 'owner' WHERE squad_id = ? AND citizenid = ?",
        { squadID, memberIdentifier }
    )
    addOrUpdateCachedMember(squadID, {
        citizenid = srcIdentifier,
        player_name = srcMember.player_name,
        is_owner = false,
        role = "officer"
    })
    addOrUpdateCachedMember(squadID, {
        citizenid = memberIdentifier,
        player_name = targetMember.player_name,
        is_owner = true,
        role = "owner"
    })

    local onlineIndex = buildOnlineIdentifierIndex()
    local promotedSrc = onlineIndex[tostring(memberIdentifier)]
    TriggerClientEvent("squad:setCurrentSquad", src, squadID, false)
    if promotedSrc then
        TriggerClientEvent("squad:setCurrentSquad", promotedSrc, squadID, true)
    end
    syncSquadMembersUI(squadID)
    return true
end)

lib.callback.register("squad:demoteMember", function(source, data)
    local src = source
    local squadID = tonumber(data and data.squadID)
    if not squadID then
        return false
    end

    local srcIdentifier = Bridge.GetPlayerIdentifier(src)
    local memberIdentifier = resolveTargetIdentifier(data)
    if not srcIdentifier or not memberIdentifier then
        return false
    end

    local squad = SquadCache.squads[tonumber(squadID) or 0]
    local srcMember = squad and squad.members[srcIdentifier]
    local targetMember = squad and squad.members[memberIdentifier]
    if not srcMember or not targetMember or not isOwnerFlag(srcMember.is_owner) or isOwnerFlag(targetMember.is_owner) then
        return false
    end

    local affected = MySQL.update.await([[
        UPDATE af_squad_members
        SET role = 'member'
        WHERE squad_id = ? AND citizenid = ? AND is_owner = 0
    ]], { squadID, memberIdentifier })

    if not affected or affected < 1 then
        return false
    end
    addOrUpdateCachedMember(squadID, {
        citizenid = memberIdentifier,
        player_name = targetMember.player_name,
        is_owner = false,
        role = "member"
    })

    syncSquadMembersUI(squadID)
    return true
end)

lib.callback.register("squad:invitePlayer", function(source, data)
    local src = source
    local playerId = tonumber(data and data.playerId)
    if not playerId or playerId <= 0 then
        return false
    end

    local squadID = FindSquadByMember(src)
    if squadID <= 0 then
        return false
    end

    local srcIdentifier = Bridge.GetPlayerIdentifier(src)
    local targetIdentifier = Bridge.GetPlayerIdentifier(playerId)
    if not srcIdentifier or not targetIdentifier then
        return false
    end

    local squad = SquadCache.squads[tonumber(squadID) or 0]
    local inviterMember = squad and squad.members[srcIdentifier]
    if not inviterMember or not isOwnerFlag(inviterMember.is_owner) then
        return false
    end

    local alreadyInSquad = getPlayerSquadRowByIdentifier(targetIdentifier)
    if alreadyInSquad then
        return false
    end

    local memberCount = 0
    if squad then
        for _, _ in pairs(squad.members) do
            memberCount = memberCount + 1
        end
    end
    if memberCount >= SquadLimit then
        return false
    end

    PendingInvites[playerId] = {
        squadID = squadID,
        inviterSource = src
    }

    TriggerClientEvent("squad:receiveInvite", playerId, {
        squadID = squadID,
        inviterSource = src,
        inviterName = getPlayerCharName(src),
        squadName = GetSquadName(squadID)
    })

    return true
end)

RegisterNetEvent("squad:respondInvite", function(data)
    local src = source
    local invite = PendingInvites[src]
    if not invite or not data then
        return
    end

    if invite.squadID ~= tonumber(data.squadID) or invite.inviterSource ~= tonumber(data.inviterSource) then
        return
    end

    PendingInvites[src] = nil

    if not data.accepted then
        Bridge.Notify(invite.inviterSource, ("Player %s declined your squad invite."):format(getPlayerCharName(src)), "error")
        return
    end

    local targetIdentifier = Bridge.GetPlayerIdentifier(src)
    if not targetIdentifier then
        return
    end

    if getPlayerSquadRowByIdentifier(targetIdentifier) then
        Bridge.Notify(src, "You are already in a squad.", "error")
        return
    end

    local squad = SquadCache.squads[tonumber(invite.squadID) or 0]
    if not squad then
        Bridge.Notify(src, "This squad no longer exists.", "error")
        return
    end

    local memberCount = 0
    for _, _ in pairs(squad.members) do
        memberCount = memberCount + 1
    end
    if memberCount >= SquadLimit then
        Bridge.Notify(src, "Squad is full.", "error")
        return
    end

    MySQL.insert.await([[
        INSERT INTO af_squad_members (squad_id, citizenid, player_name, is_owner, role)
        VALUES (?, ?, ?, 0, 'member')
    ]], { invite.squadID, targetIdentifier, getPlayerCharName(src) })
    addOrUpdateCachedMember(invite.squadID, {
        citizenid = targetIdentifier,
        player_name = getPlayerCharName(src),
        is_owner = false,
        role = "member"
    })

    TriggerClientEvent("squad:setCurrentSquad", src, invite.squadID, false)
    syncSquadMembersUI(invite.squadID)
    queueAvatarCapture(src, "invite_accept")

    local squadName = GetSquadName(invite.squadID) or ("Squad " .. tostring(invite.squadID))
    Bridge.Notify(src, ("You joined squad %s."):format(squadName), "success")
    Bridge.Notify(invite.inviterSource, ("%s accepted your squad invite."):format(getPlayerCharName(src)), "success")
end)

local function SquadEvent(squadID, event, args)
    if squadID == nil then
        return print("SquadEvent was sent an invalid squadID: " .. tostring(squadID))
    end
    if event == nil then
        return print("No valid event was passed to SquadEvent")
    end

    local members = getOnlineSquadMembers(squadID)
    for i = 1, #members do
        if args ~= nil then
            TriggerClientEvent(event, members[i], table.unpack(args))
        else
            TriggerClientEvent(event, members[i])
        end
    end
end

exports("SquadEvent", SquadEvent)

AddEventHandler("playerDropped", function()
    local src = source
    local squadID = FindSquadByMember(src)
    PendingInvites[src] = nil
    for targetSrc, invite in pairs(PendingInvites) do
        if invite and invite.inviterSource == src then
            PendingInvites[targetSrc] = nil
        end
    end
    if squadID > 0 then
        syncSquadMembersUI(squadID)
    end
end)

