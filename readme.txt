-------Client--------

local squadId = exports['af-squad']:GetSquadID()
local isLeader = exports['af-squad']:IsSquadLeader()

------SERVER---------

local squadId = exports['af-squad']:FindSquadByMember(source)
local members = exports['af-squad']:getSquadMembers(squadId)
local name = exports['af-squad']:GetSquadName(squadId)
local leader = exports['af-squad']:IsSquadLeader(source, squadId)
exports['af-squad']:CreateBlipForSquad(squadId, "mission", {
    coords = vector3(x, y, z),
    sprite = 1,
    color = 1,
    scale = 0.7,
    label = "Objective",
    route = true, -- opcional
})
exports['af-squad']:RemoveBlipForSquad(squadId, "mission")
exports['af-squad']:SquadEvent(squadId, "meu:evento", { arg1, arg2 })