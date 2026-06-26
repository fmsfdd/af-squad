import type { MapMarkerModel } from "../components/MapMarkerPin";
import type { PlayerMarkerPos } from "../components/PlayerMarkerPin";

export interface MockSquadMember {
  id: number;
  citizenid: string;
  name: string;
  avatar?: string | null;
  role?: string;
  isOwner?: boolean;
  online?: boolean;
  isSelf?: boolean;
}

export const MOCK_SQUAD_ID = 1;
export const MOCK_SQUAD_NAME = "NIGHT RAIDERS";
export const MOCK_SQUAD_LIMIT = 6;
export const MOCK_IS_LEADER = true;

export const MOCK_MEMBERS: MockSquadMember[] = [
  {
    id: 1,
    citizenid: "ABC123",
    name: "Ghost Operative",
    role: "Owner",
    isOwner: true,
    online: true,
    isSelf: true,
  },
  {
    id: 2,
    citizenid: "DEF456",
    name: "Viper Kane",
    role: "Officer",
    isOwner: false,
    online: true,
  },
  {
    id: 3,
    citizenid: "GHI789",
    name: "Nova Reyes",
    role: "Member",
    isOwner: false,
    online: true,
  },
  {
    id: 4,
    citizenid: "JKL012",
    name: "Rook Silva",
    role: "Member",
    isOwner: false,
    online: false,
  },
];

export const MOCK_WAYPOINTS: MapMarkerModel[] = [
  {
    id: "1",
    name: "SUPPLY CACHE",
    iconKey: "drumstick",
    color: "#b0d27f",
    nx: 0.42,
    ny: 0.58,
  },
  {
    id: "2",
    name: "HOSTILE ZONE",
    iconKey: "skull",
    color: "#cd412b",
    nx: 0.68,
    ny: 0.35,
  },
  {
    id: "3",
    name: "RALLY POINT",
    iconKey: "flag",
    color: "#f5a524",
    nx: 0.31,
    ny: 0.72,
  },
];

export const MOCK_PLAYER_POS: PlayerMarkerPos = { nx: 0.52, ny: 0.48 };

export const MOCK_LIVE_POSITIONS = [
  { id: 2, name: "Viper Kane", nx: 0.58, ny: 0.44 },
  { id: 3, name: "Nova Reyes", nx: 0.47, ny: 0.62 },
  { id: 4, name: "Rook Silva", nx: 0.71, ny: 0.51 },
];

export function getMockNuiResponse<T>(eventName: string, data?: unknown): T | undefined {
  switch (eventName) {
    case "getSquadID":
      return MOCK_SQUAD_ID as T;
    case "getSquadName":
      return MOCK_SQUAD_NAME as T;
    case "isSquadLeader":
      return MOCK_IS_LEADER as T;
    case "getSquadLimit":
      return MOCK_SQUAD_LIMIT as T;
    case "squad:getSquadMembers":
      return MOCK_MEMBERS as T;
    case "squad:getWaypoints":
      return MOCK_WAYPOINTS as T;
    case "createSquad":
    case "leaveSquad":
    case "squad:addWaypoint":
    case "squad:removeWaypoint":
    case "squad:clearWaypoints":
    case "squad:promoteMember":
    case "squad:demoteMember":
    case "squad:kickMember":
    case "squad:invitePlayer":
    case "squad:setMemberWaypoint":
      return true as T;
    default:
      return undefined;
  }
}
