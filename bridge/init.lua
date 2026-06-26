-- =============================================
-- Bridge Initialization
-- =============================================

Bridge = {}
Bridge.Framework = nil

-- Detectar qual framework está sendo usado
local function DetectFramework()
    -- Verificar ESX primeiro (mais específico)
    if GetResourceState('es_extended') == 'started' then
        return 'esx'
    end
    
    -- Verificar QBox primeiro (usa qbx_core)
    if GetResourceState('qbx_core') == 'started' then
        return 'qbox'
    end
    
    -- Verificar QBCore/QBox
    if GetResourceState('qb-core') == 'started' then
        return 'qbcore'
    end
    
    -- Default para QBCore se nenhum for detectado
    return 'qbcore'
end

-- Carregar o bridge apropriado
local framework = DetectFramework()

if framework == 'esx' then
    Bridge.Framework = 'esx'
elseif framework == 'qbox' then
    Bridge.Framework = 'qbox'
else
    Bridge.Framework = 'qbcore'
end


if IsDuplicityVersion() then
    print('^2[Bridge]^0 Framework detectado: ' .. Bridge.Framework)
end
