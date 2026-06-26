-- =============================================
-- QBCore Bridge - Client Side
-- =============================================

if Bridge.Framework == 'qbcore' then
    local QBCore = exports['qb-core']:GetCoreObject()

    -- Função para obter o objeto do framework
    function Bridge.GetFramework()
        return QBCore
    end

    -- Função para obter o player local
    function Bridge.GetPlayer()
        return QBCore.Functions.GetPlayerData()
    end

    -- Função para obter o citizenid/identifier do player local
    function Bridge.GetPlayerIdentifier()
        local PlayerData = QBCore.Functions.GetPlayerData()
        if not PlayerData then return nil end
        return PlayerData.citizenid
    end

    -- Função para obter o nome completo do personagem local
    function Bridge.GetPlayerName()
        local PlayerData = QBCore.Functions.GetPlayerData()
        if not PlayerData or not PlayerData.charinfo then return "Unknown" end
        
        local char = PlayerData.charinfo
        if char and char.firstname and char.lastname then
            return char.firstname .. " " .. char.lastname
        end
        
        return "Unknown"
    end

    -- Função para obter o nome do framework
    function Bridge.GetFrameworkName()
        return "qbcore"
    end

    -- Função para registar evento de player unload/spawn
    function Bridge.RegisterPlayerUnload(callback)
        RegisterNetEvent('QBCore:Client:OnPlayerUnload', callback)
    end

    -- Função para registar evento de player load/spawn
    function Bridge.RegisterPlayerLoad(callback)
        RegisterNetEvent('QBCore:Client:OnPlayerLoaded', callback)
    end

    -- Função para obter o job do player local
    function Bridge.GetPlayerJob()
        local PlayerData = QBCore.Functions.GetPlayerData()
        if not PlayerData or not PlayerData.job then
            return nil
        end
        
        local job = PlayerData.job
        return {
            name = job.name or 'unemployed',
            label = job.label or 'Unemployed',
            grade = job.grade and job.grade.level or 0,
            grade_name = job.grade and job.grade.name or 'employee',
            grade_label = job.grade and job.grade.name or 'Employee',
            grade_salary = job.grade and job.grade.payment or 0,
            onduty = job.onduty or false
        }
    end

    -- Função para enviar notificação usando ox_lib
    function Bridge.Notify(message, type, duration)
        lib.notify({
            title = '',
            description = message,
            type = type or 'info',
            duration = duration or 5000
        })
    end
end

