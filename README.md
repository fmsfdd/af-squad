# AF Squad

Squad system for FiveM with a modern NUI, shared map, team waypoints, and DUI tags above teammates.

Compatible with **ESX**, **QBCore**, and **QBox** via an integrated bridge.

## Features

- Create, manage, and leave squads
- Invites by server ID
- Member hierarchy (owner, promote, demote, kick)
- Interactive map with pan/zoom and live member positions
- Shared squad waypoints (persisted in the database)
- Set a GTA map waypoint to a member's location
- Member avatars (optional, via MugShotBase64)
- 3D DUI with name and distance above teammates
- Server/client exports for integration with other resources

## Requirements

| Dependency | Required |
|------------|----------|
| [ox_lib](https://github.com/overextended/ox_lib) | Yes |
| [oxmysql](https://github.com/overextended/oxmysql) | Yes |
| ESX, QBCore, or QBox | Yes (one of them) |
| [MugShotBase64](https://github.com/BaziForYou/MugShotBase64) | No (avatars) |

## Installation

1. Place the `af-squad` folder in `resources/`
2. Import the SQL file:

```bash
# File: af_squad.sql
```

3. Add to `server.cfg`:

```cfg
ensure ox_lib
ensure oxmysql
ensure af-squad
```

4. If you change the frontend, build the UI:

```bash
cd web
npm install
npm run build
```

For in-game development with hot-reload:

```bash
cd web
npm run start:game
```

## Configuration

Edit `config.lua`:

```lua
Config.SquadLimit = 12      -- Max members per squad
Config.TeammateDui = true   -- DUI tags with name/distance on teammates
```

## In-game usage

| Command | Description |
|---------|-------------|
| `/squad` | Opens the squad management panel |

### In the panel

- **Create squad** — set a name and become the leader
- **Invite** — enter the player's server ID (leader only)
- **Map** — double-click to add a shared waypoint
- **Members** — hover a row to reveal actions (GTA waypoint, promote, demote, kick)

Close the panel with `Escape` or `Backspace`.

## Exports

### Client

```lua
local squadId = exports['af-squad']:GetSquadID()
local isLeader = exports['af-squad']:IsSquadLeader()
```

| Export | Returns |
|--------|---------|
| `GetSquadID` | `number` — local squad ID (0 if none) |
| `IsSquadLeader` | `boolean` — whether the local player is the owner |

### Server

```lua
local squadId = exports['af-squad']:FindSquadByMember(source)
local members = exports['af-squad']:getSquadMembers(squadId)
local name = exports['af-squad']:GetSquadName(squadId)
local leader = exports['af-squad']:IsSquadLeader(source, squadId)
```

| Export | Parameters | Description |
|--------|------------|-------------|
| `FindSquadByMember` | `src` | Returns the player's `squadID` (0 if none) |
| `getSquadMembers` | `squadID` | List of online server IDs in the squad |
| `IsSquadLeader` | `src`, `squadID` | Whether the player is the squad owner |
| `GetSquadName` | `squadID` | Squad name or `nil` |
| `CreateBlipForSquad` | `squadID`, `name`, `data` | Creates a blip for all online members |
| `RemoveBlipForSquad` | `squadID`, `name` | Removes a blip by name |
| `SquadEvent` | `squadID`, `event`, `args?` | Fires a client event for all online members |

#### Example: shared blip

```lua
exports['af-squad']:CreateBlipForSquad(squadId, "mission", {
    coords = vector3(x, y, z),
    sprite = 1,
    color = 1,
    scale = 0.7,
    label = "Objective",
    route = true, -- optional
})

exports['af-squad']:RemoveBlipForSquad(squadId, "mission")
```

#### Example: squad event

```lua
exports['af-squad']:SquadEvent(squadId, "my:event", { arg1, arg2 })
```

### `CreateBlipForSquad` — supported `data` fields

- `coords` — coordinate blip
- `entity` — entity blip
- `netId` — blip via network id
- `radius` + `coords` — radius blip
- Optional: `color`, `alpha`, `sprite`, `scale`, `label`, `route`, `routeColor`

## UI development

```bash
cd web
npm start
```

Open `http://localhost:5173` in your browser. The panel loads mock data automatically in dev mode.

Team tag DUI preview:

```
http://localhost:5173/?dui=teamtag
```

## Project structure

```
af-squad/
├── bridge/          # ESX / QBCore / QBox compatibility
├── client/          # Client-side scripts
├── server/          # Server-side scripts
├── web/             # React frontend (NUI)
├── config.lua       # Configuration
├── af_squad.sql     # Database schema
└── fxmanifest.lua
```

## License

This project is licensed under the [GNU General Public License v3.0](LICENSE).
