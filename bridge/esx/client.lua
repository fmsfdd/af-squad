-- =============================================
-- ESX Bridge - Client Side
-- =============================================

if Bridge.Framework == 'esx' then
    ESX = exports['es_extended']:getSharedObject()

    -- Função para obter o objeto do framework
    function Bridge.GetFramework()
        return ESX
    end

    -- Função para obter o player local
    function Bridge.GetPlayer()
        return ESX.GetPlayerData()
    end

    -- Função para obter o citizenid/identifier do player local
    function Bridge.GetPlayerIdentifier()
        local PlayerData = ESX.GetPlayerData()
        if not PlayerData then return nil end
        return PlayerData.identifier
    end

    -- Função para obter o nome completo do personagem local
    function Bridge.GetPlayerName()
        local PlayerData = ESX.GetPlayerData()
        if not PlayerData then return "Unknown" end
        
        local name = PlayerData.name
        if name then
            return name
        end
        
        return "Unknown"
    end

    -- Função para obter o nome do framework
    function Bridge.GetFrameworkName()
        return "esx"
    end

    -- Função para registar evento de player unload/spawn
    function Bridge.RegisterPlayerUnload(callback)
        -- ESX não tem evento direto equivalente ao OnPlayerUnload do QBCore
        -- Usar o evento nativo do FiveM que é chamado quando o player desconecta
        AddEventHandler('playerDropped', function(reason)
            callback()
        end)
    end

    -- Função para registar evento de player load/spawn
    function Bridge.RegisterPlayerLoad(callback)
        -- ESX Legacy usa esx:playerLoaded
        AddEventHandler('esx:playerLoaded', function(playerData, isNew, skin)
            callback()
        end)
        -- ESX 1.2+ pode usar esx:onPlayerSpawn
        AddEventHandler('esx:onPlayerSpawn', function()
            callback()
        end)
    end

    -- Função para obter o job do player local
    function Bridge.GetPlayerJob()
        local PlayerData = ESX.GetPlayerData()
        if not PlayerData or not PlayerData.job then
            return nil
        end
        
        local job = PlayerData.job
        return {
            name = job.name or 'unemployed',
            label = job.label or 'Unemployed',
            grade = job.grade or 0,
            grade_name = job.grade_name or 'employee',
            grade_label = job.grade_label or 'Employee',
            grade_salary = job.grade_salary or 0,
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

