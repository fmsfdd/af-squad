-- =============================================
-- ESX Bridge - Server Side
-- =============================================

if Bridge.Framework == 'esx' then
    ESX = exports['es_extended']:getSharedObject()

    -- Função para obter o objeto do framework
    function Bridge.GetFramework()
        return ESX
    end

    -- Função para obter o player pelo source
    function Bridge.GetPlayer(source)
        return ESX.GetPlayerFromId(source)
    end

    -- Função para obter o citizenid/identifier do player
    function Bridge.GetPlayerIdentifier(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return nil end
        return xPlayer.identifier
    end

    -- Função para obter o nome completo do personagem
    function Bridge.GetPlayerName(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return "Unknown" end
        
        local name = xPlayer.getName()
        if name then
            return name
        end
        
        return "Unknown"
    end

    -- Função para verificar se o player está online
    function Bridge.IsPlayerOnline(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        return xPlayer ~= nil
    end

    -- Função para obter todos os players online
    function Bridge.GetPlayers()
        return ESX.GetPlayers()
    end

    -- Função para obter o nome do framework
    function Bridge.GetFrameworkName()
        return "esx"
    end

    -- Função para obter o job do player
    function Bridge.GetPlayerJob(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer or not xPlayer.job then
            return nil
        end
        
        local job = xPlayer.job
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

    -- Função para verificar se o player está morto
    function Bridge.IsPlayerDead(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then
            return false
        end
        
        return xPlayer.dead or false
    end

    -- Função para obter dinheiro do player
    function Bridge.GetMoney(source, moneyType)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return 0 end
        
        if moneyType == 'cash' then
            return xPlayer.getMoney() or 0
        elseif moneyType == 'bank' then
            return xPlayer.getAccount('bank').money or 0
        end
        
        return 0
    end

    -- Função para obter charinfo do player
    function Bridge.GetPlayerCharInfo(Player)
        if not Player then return nil end
        return {
            firstname = Player.get('firstName') or 'Unknown',
            lastname = Player.get('lastName') or 'Unknown'
        }
    end

    -- Função para criar item usável (ESX usa ESX.RegisterUsableItem)
    function Bridge.RegisterUseableItem(itemName, callback)
        ESX.RegisterUsableItem(itemName, callback)
    end

    -- Função para verificar se o player tem o item
    function Bridge.HasItem(source, itemName)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return false end
        local item = xPlayer.getInventoryItem(itemName)
        return item and item.count and item.count > 0
    end

    -- Função para obter a quantidade de um item no inventário
    function Bridge.GetItemCount(source, itemName)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return 0 end
        local item = xPlayer.getInventoryItem(itemName)
        return (item and item.count) and item.count or 0
    end

    -- Função para obter o player pelo identifier (ESX não tem GetPlayerByCitizenId direto)
    function Bridge.GetPlayerByCitizenId(identifier)
        -- ESX não tem GetPlayerByCitizenId direto, precisa iterar ou usar exports específicos
        local players = ESX.GetPlayers()
        for _, playerId in ipairs(players) do
            local xPlayer = ESX.GetPlayerFromId(playerId)
            if xPlayer and xPlayer.identifier == identifier then
                return xPlayer
            end
        end
        return nil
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
        if not Player then return nil end
        return Player.source
    end

    -- Função para adicionar item ao inventário
    function Bridge.AddItem(source, item, count, metadata)
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            return xPlayer.addInventoryItem(item, count)
        end
        return false
    end

    -- Função para remover item do inventário
    function Bridge.RemoveItem(source, item, count, metadata)
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            return xPlayer.removeInventoryItem(item, count)
        end
        return false
    end

    -- Função para adicionar dinheiro
    function Bridge.AddMoney(source, moneyType, amount, reason)
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            if moneyType == 'cash' then
                return xPlayer.addMoney(amount)
            elseif moneyType == 'bank' then
                return xPlayer.addAccountMoney('bank', amount)
            end
        end
        return false
    end

    -- Função para remover dinheiro
    function Bridge.RemoveMoney(source, moneyType, amount, reason)
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            if moneyType == 'cash' then
                return xPlayer.removeMoney(amount)
            elseif moneyType == 'bank' then
                return xPlayer.removeAccountMoney('bank', amount)
            end
        end
        return false
    end
end

