-- =============================================
-- QBox Bridge - Server Side
-- =============================================

if Bridge.Framework == 'qbox' then
    local QBCore = exports['qb-core']:GetCoreObject()

    -- Função para obter o objeto do framework
    function Bridge.GetFramework()
        return QBCore
    end

    -- Função para obter o player pelo source
    function Bridge.GetPlayer(source)
        return QBCore.Functions.GetPlayer(source)
    end

    -- Função para obter o citizenid/identifier do player
    function Bridge.GetPlayerIdentifier(source)
        local xPlayer = QBCore.Functions.GetPlayer(source)
        if not xPlayer then return nil end
        return xPlayer.PlayerData.citizenid
    end

    -- Função para obter o nome completo do personagem
    function Bridge.GetPlayerName(source)
        local xPlayer = QBCore.Functions.GetPlayer(source)
        if not xPlayer or not xPlayer.PlayerData then return "Unknown" end
        
        local char = xPlayer.PlayerData.charinfo
        if char and char.firstname and char.lastname then
            return char.firstname .. " " .. char.lastname
        end
        
        return "Unknown"
    end

    -- Função para verificar se o player está online
    function Bridge.IsPlayerOnline(source)
        local xPlayer = QBCore.Functions.GetPlayer(source)
        return xPlayer ~= nil
    end

    -- Função para obter todos os players online
    function Bridge.GetPlayers()
        return QBCore.Functions.GetPlayers()
    end

    -- Função para obter o nome do framework
    function Bridge.GetFrameworkName()
        return "qbcore"
    end

    -- Função para obter o job do player
    function Bridge.GetPlayerJob(source)
        local xPlayer = QBCore.Functions.GetPlayer(source)
        if not xPlayer or not xPlayer.PlayerData or not xPlayer.PlayerData.job then
            return nil
        end
        
        local job = xPlayer.PlayerData.job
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

    -- Função para verificar se o player está morto
    function Bridge.IsPlayerDead(source)
        local Player = QBCore.Functions.GetPlayer(source)
        if not Player or not Player.PlayerData then
            return false
        end
        
        -- Verificar metadata se disponível
        if Player.PlayerData.metadata and Player.PlayerData.metadata.isdead then
            return Player.PlayerData.metadata.isdead
        end
        
        return false
    end

    -- Função para obter dinheiro do player
    function Bridge.GetMoney(source, moneyType)
        local Player = QBCore.Functions.GetPlayer(source)
        if not Player then return 0 end
        
        if moneyType == 'cash' then
            return Player.PlayerData.money.cash or 0
        elseif moneyType == 'bank' then
            return Player.PlayerData.money.bank or 0
        end
        
        return 0
    end

    -- Função para obter charinfo do player
    function Bridge.GetPlayerCharInfo(Player)
        if not Player or not Player.PlayerData then return nil end
        return Player.PlayerData.charinfo
    end

    -- Função para criar item usável
    function Bridge.RegisterUseableItem(itemName, callback)
        QBCore.Functions.CreateUseableItem(itemName, callback)
    end

    -- Função para verificar se o player tem o item
    function Bridge.HasItem(source, itemName)
        return QBCore.Functions.HasItem(source, itemName)
    end

    -- Função para obter a quantidade de um item no inventário
    function Bridge.GetItemCount(source, itemName)
        local Player = QBCore.Functions.GetPlayer(source)
        if not Player or not Player.PlayerData or not Player.PlayerData.items then return 0 end
        local total = 0
        --print(json.encode(Player.PlayerData.items, {indent = true}))
        for _, slot in pairs(Player.PlayerData.items) do
            if slot and slot.name == itemName then
                total = total + (slot.count or 0)
            end
        end
        --print(total)
        return total
    end

    -- Função para obter o player pelo citizenid
    function Bridge.GetPlayerByCitizenId(citizenid)
        return QBCore.Functions.GetPlayerByCitizenId(citizenid)
    end

    -- Função para enviar notificação usando ox_lib
    function Bridge.Notify(source, message, type, duration)
        lib.notify(source, {
            title = '',
            description = message,
            type = type or 'info',
            duration = duration or 5000
        })
    end

    -- Função para obter o source do player object
    function Bridge.GetPlayerSource(Player)
        if not Player or not Player.PlayerData then return nil end
        return Player.PlayerData.source
    end

    -- Função para adicionar item ao inventário
    function Bridge.AddItem(source, item, count, metadata, slot)
        local Player = QBCore.Functions.GetPlayer(source)
        if Player then
            return Player.Functions.AddItem(item, count, slot, metadata)
        end
        return false
    end

    -- Função para remover item do inventário
    function Bridge.RemoveItem(source, item, count, metadata, slot)
        local Player = QBCore.Functions.GetPlayer(source)
        if Player then
            return Player.Functions.RemoveItem(item, count, slot, metadata)
        end
        return false
    end

    -- Função para adicionar dinheiro
    function Bridge.AddMoney(source, moneyType, amount, reason)
        local Player = QBCore.Functions.GetPlayer(source)
        if Player then
            return Player.Functions.AddMoney(moneyType, amount, reason)
        end
        return false
    end

    -- Função para remover dinheiro
    function Bridge.RemoveMoney(source, moneyType, amount, reason)
        local Player = QBCore.Functions.GetPlayer(source)
        if Player then
            return Player.Functions.RemoveMoney(moneyType, amount, reason)
        end
        return false
    end
end

