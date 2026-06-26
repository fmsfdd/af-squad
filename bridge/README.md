# Bridge System - ESX, QBCore e QBox

Este sistema de bridge permite que o tablet funcione com qualquer um dos três frameworks: ESX, QBCore ou QBox.

## Funcionalidades

### Server-Side

- `Bridge.GetFramework()` - Retorna o objeto do framework
- `Bridge.GetPlayer(source)` - Obtém o player pelo source
- `Bridge.GetPlayerIdentifier(source)` - Obtém o citizenid/identifier
- `Bridge.GetPlayerName(source)` - Obtém o nome completo do personagem
- `Bridge.IsPlayerOnline(source)` - Verifica se o player está online
- `Bridge.GetPlayers()` - Obtém todos os players online
- `Bridge.GetFrameworkName()` - Retorna o nome do framework ('esx', 'qbcore' ou 'qbox')
- `Bridge.GetPlayerJob(source)` - Obtém o job do player (retorna tabela com name, label, grade, grade_name, grade_label, grade_salary, onduty)
- `Bridge.IsPlayerDead(source)` - Verifica se o player está morto (retorna true/false)

### Client-Side

- `Bridge.GetFramework()` - Retorna o objeto do framework
- `Bridge.GetPlayer()` - Obtém os dados do player local
- `Bridge.GetPlayerIdentifier()` - Obtém o citizenid/identifier local
- `Bridge.GetPlayerName()` - Obtém o nome completo do personagem local
- `Bridge.GetFrameworkName()` - Retorna o nome do framework
- `Bridge.GetPlayerJob()` - Obtém o job do player local (retorna tabela com name, label, grade, grade_name, grade_label, grade_salary, onduty)
- `Bridge.IsPlayerDead()` - Verifica se o player local está morto (retorna true/false)
- `Bridge.RegisterPlayerUnload(callback)` - Regista callback para quando o player sai/desconecta
- `Bridge.RegisterPlayerLoad(callback)` - Regista callback para quando o player carrega/spawna

## Exemplo de Uso

### Usar eventos unificados:

```lua
-- Em vez de:
RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    -- código
end)

-- Ou:
AddEventHandler('esx:onPlayerSpawn', function()
    -- código
end)

-- Use:
Bridge.RegisterPlayerUnload(function()
    -- código que funciona em todos os frameworks
end)

Bridge.RegisterPlayerLoad(function()
    -- código que funciona em todos os frameworks
end)
```

### Obter dados do player:

```lua
-- Server-side
local player = Bridge.GetPlayer(source)
local identifier = Bridge.GetPlayerIdentifier(source)
local name = Bridge.GetPlayerName(source)
local job = Bridge.GetPlayerJob(source)
-- job.name, job.label, job.grade, etc.
local isDead = Bridge.IsPlayerDead(source)

-- Client-side
local playerData = Bridge.GetPlayer()
local identifier = Bridge.GetPlayerIdentifier()
local name = Bridge.GetPlayerName()
local job = Bridge.GetPlayerJob()
-- job.name, job.label, job.grade, etc.
local isDead = Bridge.IsPlayerDead()
```

## Detecção Automática

O sistema detecta automaticamente qual framework está ativo na ordem:
1. ESX (se `es_extended` estiver ativo)
2. QBox (se `qb-core` estiver ativo e usar sintaxe `:GetPlayer()`)
3. QBCore (padrão se `qb-core` estiver ativo)

