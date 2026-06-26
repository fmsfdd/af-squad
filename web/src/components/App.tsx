import React, { useCallback, useEffect, useMemo, useState } from "react";
import atlasWebp from "../assets/atlas1.webp";
import { getMarkerIconComponent } from "../map/markerIconChoices";
import { AddMarkerModal } from "./AddMarkerModal";
import { CreateSquadModal } from "./CreateSquadModal";
import { InvitePlayerModal } from "./InvitePlayerModal";
import { MapMarkerPin, type MapMarkerModel } from "./MapMarkerPin";
import { PanZoomMapLayer } from "./PanZoomMapLayer";
import { PlayerMarkerPin, type PlayerMarkerPos } from "./PlayerMarkerPin";
import { useDevSquadSimulation } from "../hooks/useDevSquadSimulation";
import { useNuiEvent } from "../hooks/useNuiEvent";
import { useVisibility } from "../providers/VisibilityProvider";
import {
  MOCK_IS_LEADER,
  MOCK_LIVE_POSITIONS,
  MOCK_MEMBERS,
  MOCK_PLAYER_POS,
  MOCK_SQUAD_ID,
  MOCK_SQUAD_LIMIT,
  MOCK_SQUAD_NAME,
  MOCK_WAYPOINTS,
} from "../data/mockSquad";
import { fetchNui } from "../utils/fetchNui";
import { isEnvBrowser } from "../utils/misc";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import { Separator } from "@/components/ui/separator";
import {
  Tooltip,
  TooltipContent,
  TooltipTrigger,
} from "@/components/ui/tooltip";
import "./App.css";

function Icon({ name, className = "" }: { name: string; className?: string }) {
  return (
    <span className={`material-symbols-outlined ${className}`.trim()}>
      {name}
    </span>
  );
}

interface SquadMember {
  id: number;
  citizenid: string;
  name: string;
  avatar?: string | null;
  role?: string;
  isOwner?: boolean;
  online?: boolean;
}

type PlayerPosDebug = PlayerMarkerPos & {
  x?: number;
  y?: number;
  pixelX?: number;
  pixelY?: number;
};

interface SquadLivePos {
  id: number;
  name: string;
  nx: number;
  ny: number;
}

const MAP_SCALE_M = 12000;

function mapDistanceM(
  a: { nx: number; ny: number },
  b: { nx: number; ny: number },
): number {
  const dx = a.nx - b.nx;
  const dy = a.ny - b.ny;
  return Math.round(Math.hypot(dx, dy) * MAP_SCALE_M);
}

const App: React.FC = () => {
  const { visible } = useVisibility();
  const isDev = isEnvBrowser();
  const [uiEntered, setUiEntered] = useState(isDev);
  const [markersPanelOpen, setMarkersPanelOpen] = useState(true);
  const [mapMarkers, setMapMarkers] = useState<MapMarkerModel[]>(
    isDev ? MOCK_WAYPOINTS : [],
  );
  const [markerModalOpen, setMarkerModalOpen] = useState(false);
  const [createSquadModalOpen, setCreateSquadModalOpen] = useState(false);
  const [inviteModalOpen, setInviteModalOpen] = useState(false);
  const [squadId, setSquadId] = useState(isDev ? MOCK_SQUAD_ID : 0);
  const [squadName, setSquadName] = useState(isDev ? MOCK_SQUAD_NAME : "");
  const [isSquadLeader, setIsSquadLeader] = useState(isDev ? MOCK_IS_LEADER : false);
  const [squadLimit, setSquadLimit] = useState(isDev ? MOCK_SQUAD_LIMIT : 6);
  const [squadMembers, setSquadMembers] = useState<SquadMember[]>(
    isDev ? MOCK_MEMBERS : [],
  );
  const [playerPos, setPlayerPos] = useState<PlayerMarkerPos | null>(
    isDev ? MOCK_PLAYER_POS : null,
  );
  const [squadLivePositions, setSquadLivePositions] = useState<SquadLivePos[]>(
    isDev ? MOCK_LIVE_POSITIONS : [],
  );
  const [selectedMemberId, setSelectedMemberId] = useState<number | null>(null);
  const [pendingMarkerPos, setPendingMarkerPos] = useState<{
    nx: number;
    ny: number;
  } | null>(null);

  const hasSquad = squadId > 0;

  useDevSquadSimulation();

  useEffect(() => {
    if (!visible) {
      setUiEntered(false);
      return;
    }
    const frame = requestAnimationFrame(() => setUiEntered(true));
    return () => cancelAnimationFrame(frame);
  }, [visible]);

  const refreshWaypoints = useCallback(async (id: number) => {
    if (id <= 0) {
      setMapMarkers([]);
      return;
    }

    const waypoints = await fetchNui<MapMarkerModel[]>(
      "squad:getWaypoints",
      id,
      [],
    );
    setMapMarkers(Array.isArray(waypoints) ? waypoints : []);
  }, []);

  const refreshSquadState = useCallback(async () => {
    const id = Number(await fetchNui<number>("getSquadID", {}, 0)) || 0;
    setSquadId(id);
    if (id <= 0) {
      setSquadName("");
      setIsSquadLeader(false);
      setSquadMembers([]);
      setMapMarkers([]);
      setSquadLivePositions([]);
      setSelectedMemberId(null);
      return;
    }

    const [leader, name, members] = await Promise.all([
      fetchNui<boolean>("isSquadLeader", {}, false),
      fetchNui<string>("getSquadName", id, ""),
      fetchNui<SquadMember[]>("squad:getSquadMembers", id, []),
    ]);

    setIsSquadLeader(leader === true);
    setSquadName(String(name ?? "").trim());
    setSquadMembers(Array.isArray(members) ? members : []);
    await refreshWaypoints(id);
  }, [refreshWaypoints]);

  useEffect(() => {
    void refreshSquadState();
  }, [refreshSquadState]);

  useEffect(() => {
    if (!visible) return;
    void refreshSquadState();
  }, [visible, refreshSquadState]);

  useEffect(() => {
    void fetchNui<number>("getSquadLimit", {}, 6).then((limit) => {
      const parsed = Number(limit) || 6;
      setSquadLimit(Math.max(1, parsed));
    });
  }, []);

  useNuiEvent<number>("squad:updateSquadMembers", () => {
    void refreshSquadState();
  });

  useNuiEvent<number>("squad:youWereKicked", () => {
    void refreshSquadState();
  });

  useNuiEvent<number>("squad:waypointsUpdated", (id) => {
    const waypointSquadId = Number(id) || 0;
    if (waypointSquadId <= 0 || waypointSquadId !== squadId) return;
    void refreshWaypoints(waypointSquadId);
  });

  useNuiEvent<PlayerPosDebug>("squad:playerPos", (pos) => {
    if (!pos) return;
    const nx = typeof pos.nx === "number" ? pos.nx : Number(pos.nx);
    const ny = typeof pos.ny === "number" ? pos.ny : Number(pos.ny);
    if (!Number.isFinite(nx) || !Number.isFinite(ny)) return;
    setPlayerPos({
      nx: Math.min(1, Math.max(0, nx)),
      ny: Math.min(1, Math.max(0, ny)),
    });
  });

  useNuiEvent<SquadLivePos[]>("squad:memberPositions", (members) => {
    if (!Array.isArray(members)) {
      setSquadLivePositions([]);
      return;
    }

    const cleaned = members
      .map((m) => ({
        id: Number(m.id) || 0,
        name: String(m.name ?? ""),
        nx: Number(m.nx),
        ny: Number(m.ny),
      }))
      .filter(
        (m) =>
          m.id > 0 &&
          m.name.length > 0 &&
          Number.isFinite(m.nx) &&
          Number.isFinite(m.ny),
      )
      .map((m) => ({
        ...m,
        nx: Math.min(1, Math.max(0, m.nx)),
        ny: Math.min(1, Math.max(0, m.ny)),
      }));

    setSquadLivePositions(cleaned);
  });

  const livePosByMemberId = useMemo(() => {
    const map = new Map<number, SquadLivePos>();
    for (const pos of squadLivePositions) {
      map.set(pos.id, pos);
    }
    return map;
  }, [squadLivePositions]);

  const selectedMemberDistance = useMemo(() => {
    if (!selectedMemberId || !playerPos) return null;
    const live = livePosByMemberId.get(selectedMemberId);
    if (!live) return null;
    return mapDistanceM(playerPos, live);
  }, [livePosByMemberId, playerPos, selectedMemberId]);

  const handleRequestAddMarker = useCallback(
    (pos: { nx: number; ny: number }) => {
      if (squadId <= 0) return;
      setPendingMarkerPos(pos);
      setMarkerModalOpen(true);
    },
    [squadId],
  );

  const closeMarkerModal = useCallback(() => {
    setMarkerModalOpen(false);
    setPendingMarkerPos(null);
  }, []);

  const removeMapMarker = useCallback(
    (id: string) => {
      if (squadId <= 0) return;
      const waypointId = Number(id);
      if (!Number.isFinite(waypointId)) return;
      void fetchNui<boolean>("squad:removeWaypoint", {
        squadID: squadId,
        waypointId,
      }).then((ok) => {
        if (ok) {
          void refreshWaypoints(squadId);
        }
      });
    },
    [refreshWaypoints, squadId],
  );

  const setMemberGtaWaypoint = useCallback((member: SquadMember) => {
    if (!member.online || member.id <= 0) return;
    void fetchNui<boolean>("squad:setMemberWaypoint", {
      memberId: member.id,
      memberName: member.name,
    });
  }, []);

  const renderMemberActions = (
    member: SquadMember,
    canManage: boolean,
  ) => (
    <div className="flex items-center gap-0.5">
      <Tooltip>
        <TooltipTrigger asChild>
          <Button
            variant="ghost"
            size="icon-xs"
            disabled={!canManage}
            onClick={(e) => {
              e.stopPropagation();
              if (!canManage) return;
              void fetchNui<boolean>("squad:promoteMember", {
                squadID: squadId,
                memberId: member.id,
                memberCitizenId: member.citizenid,
              }).then((ok) => {
                if (ok) void refreshSquadState();
              });
            }}
            aria-label="Promote member"
          >
            <Icon name="arrow_upward" className="text-sm" />
          </Button>
        </TooltipTrigger>
        <TooltipContent>Promote</TooltipContent>
      </Tooltip>
      <Tooltip>
        <TooltipTrigger asChild>
          <Button
            variant="ghost"
            size="icon-xs"
            disabled={!canManage}
            onClick={(e) => {
              e.stopPropagation();
              if (!canManage) return;
              void fetchNui<boolean>("squad:demoteMember", {
                squadID: squadId,
                memberId: member.id,
                memberCitizenId: member.citizenid,
              }).then((ok) => {
                if (ok) void refreshSquadState();
              });
            }}
            aria-label="Demote member"
          >
            <Icon name="arrow_downward" className="text-sm" />
          </Button>
        </TooltipTrigger>
        <TooltipContent>Demote</TooltipContent>
      </Tooltip>
      <Tooltip>
        <TooltipTrigger asChild>
          <Button
            variant="ghost"
            size="icon-xs"
            disabled={!canManage}
            onClick={(e) => {
              e.stopPropagation();
              if (!canManage) return;
              void fetchNui<boolean>("squad:kickMember", {
                squadID: squadId,
                memberId: member.id,
                memberCitizenId: member.citizenid,
              }).then((ok) => {
                if (ok) void refreshSquadState();
              });
            }}
            aria-label="Kick member"
            className="text-destructive hover:text-destructive"
          >
            <Icon name="close" className="text-sm" />
          </Button>
        </TooltipTrigger>
        <TooltipContent>Kick from squad</TooltipContent>
      </Tooltip>
    </div>
  );

  return (
    <div className={`nui-wrapper ${isDev ? "nui-wrapper--dev" : ""}`}>
      <div
        className={`squad-ui min-h-screen flex items-center justify-center p-4 sm:p-6 lg:p-8 ${
          uiEntered ? "squad-ui--visible" : ""
        }`}
      >
        <main className="w-full max-w-7xl grid grid-cols-12 gap-3 sm:gap-4 h-[min(820px,calc(100vh-2rem))] min-h-[520px]">
          {/* ── Left Panel: Squad Management ── */}
          <section className="squad-panel col-span-12 lg:col-span-4 min-h-0 h-full flex flex-col rounded-xl border bg-card overflow-hidden">
            <div className="squad-panel-header p-4 shrink-0">
              <div className="flex items-center justify-between gap-3">
                <div className="flex items-center gap-3 min-w-0">
                  <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-lg bg-primary">
                    <Icon name="shield" className="text-lg text-primary-foreground" />
                  </div>
                  <div className="min-w-0">
                    <h2 className="font-headline text-base font-bold leading-tight tracking-wide">
                      {hasSquad ? squadName || "Squad" : "Squad"}
                    </h2>
                    <p className="text-xs text-muted-foreground">
                      {hasSquad
                        ? `${squadMembers.length}/${squadLimit} members`
                        : "Manage your squad"}
                    </p>
                  </div>
                </div>
                {hasSquad && (
                  <div className="flex shrink-0 gap-2">
                    {isSquadLeader && (
                      <Button
                        size="sm"
                        onClick={() => setInviteModalOpen(true)}
                      >
                        <Icon name="person_add" className="text-base" />
                        Invite
                      </Button>
                    )}
                    <Button
                      size="sm"
                      variant="outline"
                      onClick={() => {
                        void fetchNui<boolean>("leaveSquad", squadId).then(() => {
                          void refreshSquadState();
                        });
                      }}
                    >
                      Leave
                    </Button>
                  </div>
                )}
              </div>
            </div>

            <Separator />

            <div className="scroll-tactical flex-1 min-h-0 overflow-y-auto">
              {!hasSquad ? (
                <div className="flex flex-col items-center justify-center h-full px-6 text-center -mt-12">
                  <div className="rounded-full bg-muted p-4 mb-4">
                    <Icon name="groups" className="text-4xl text-muted-foreground" />
                  </div>
                  <h3 className="font-headline text-base font-semibold mb-1">
                    No squad yet
                  </h3>
                  <p className="text-sm text-muted-foreground mb-6 max-w-[16rem]">
                    Create a squad to lead the team, share map markers, and invite
                    players.
                  </p>
                  <Button onClick={() => setCreateSquadModalOpen(true)}>
                    <Icon name="add" className="text-base" />
                    Create Squad
                  </Button>
                </div>
              ) : (
                <div className="p-3 space-y-1">
                  {squadMembers.map((member) => {
                    const roleLabel = member.isOwner
                      ? "Owner"
                      : (member.role ?? "Member");
                    const canManage =
                      isSquadLeader && !member.isOwner && !!member.citizenid;
                    const isSelected = selectedMemberId === member.id;
                    const live = livePosByMemberId.get(member.id);
                    const distance =
                      isSelected && playerPos && live
                        ? mapDistanceM(playerPos, live)
                        : null;

                    return (
                      <div
                        key={member.id}
                        role="button"
                        tabIndex={0}
                        onClick={() =>
                          setSelectedMemberId((prev) =>
                            prev === member.id ? null : member.id,
                          )
                        }
                        onKeyDown={(e) => {
                          if (e.key === "Enter" || e.key === " ") {
                            e.preventDefault();
                            setSelectedMemberId((prev) =>
                              prev === member.id ? null : member.id,
                            );
                          }
                        }}
                        className={`group flex cursor-pointer items-center justify-between rounded-lg border p-3 transition-colors hover:bg-accent/40 ${
                          isSelected ? "member-row--selected" : ""
                        }`}
                      >
                        <div className="flex items-center gap-3 min-w-0">
                          <div className="relative shrink-0">
                            <div className="w-10 h-10 rounded-full bg-muted flex items-center justify-center overflow-hidden ring-1 ring-border/50">
                              {member.avatar ? (
                                <img
                                  src={member.avatar}
                                  alt={`${member.name} avatar`}
                                  className="w-full h-full object-cover"
                                />
                              ) : (
                                <span className="font-headline text-xs font-semibold text-muted-foreground">
                                  {member.id > 0 ? `#${member.id}` : "?"}
                                </span>
                              )}
                            </div>
                            <span
                              className={`absolute -bottom-0.5 -right-0.5 block h-3 w-3 rounded-full border-2 border-card ${
                                member.online ? "bg-green-500" : "bg-muted-foreground/50"
                              }`}
                              title={member.online ? "Online" : "Offline"}
                            />
                          </div>
                          <div className="min-w-0">
                            <p className="text-sm font-medium truncate">
                              {member.name}
                            </p>
                            <div className="mt-0.5 flex flex-wrap items-center gap-1.5">
                              <Badge variant="secondary" className="text-[10px] px-1.5 py-0">
                                {roleLabel}
                              </Badge>
                              {distance != null ? (
                                <span className="font-data text-[10px] text-muted-foreground">
                                  {distance}m away
                                </span>
                              ) : null}
                            </div>
                          </div>
                        </div>

                        <div
                          className={`flex shrink-0 items-center gap-0.5 transition-opacity ${
                            isSelected
                              ? "opacity-100"
                              : "opacity-100 lg:opacity-0 lg:group-hover:opacity-100"
                          }`}
                        >
                          <Tooltip>
                            <TooltipTrigger asChild>
                              <Button
                                variant="ghost"
                                size="icon-xs"
                                disabled={!member.online || member.id <= 0}
                                onClick={(e) => {
                                  e.stopPropagation();
                                  setMemberGtaWaypoint(member);
                                }}
                                aria-label={`Set GTA waypoint to ${member.name}`}
                              >
                                <Icon name="near_me" className="text-sm" />
                              </Button>
                            </TooltipTrigger>
                            <TooltipContent>
                              {member.online
                                ? "Set GTA waypoint"
                                : "Member is offline"}
                            </TooltipContent>
                          </Tooltip>

                          {isSquadLeader &&
                            renderMemberActions(member, canManage)}
                        </div>
                      </div>
                    );
                  })}

                  {Array.from({
                    length: Math.max(0, squadLimit - squadMembers.length),
                  }).map((_, idx) => (
                    <div
                      key={`slot-${idx}`}
                      className="flex items-center gap-3 rounded-lg border border-dashed border-border/70 p-3 opacity-50"
                    >
                      <div className="w-10 h-10 rounded-full border border-dashed border-border flex items-center justify-center">
                        <Icon name="add" className="text-muted-foreground text-base" />
                      </div>
                      <span className="text-sm text-muted-foreground">
                        Empty slot
                      </span>
                    </div>
                  ))}
                </div>
              )}
            </div>
          </section>

          {/* ── Right Panel: Map ── */}
          <section className="squad-panel col-span-12 lg:col-span-8 relative min-h-0 h-full rounded-xl border bg-card overflow-hidden">
            <PanZoomMapLayer
              atlasSrc={atlasWebp}
              playerCoords={playerPos}
              onRequestAddMarker={hasSquad ? handleRequestAddMarker : undefined}
            >
              {playerPos ? (
                <PlayerMarkerPin
                  pos={playerPos}
                  color="#d66a6a"
                  label="ME"
                  isSelf
                />
              ) : null}
              {squadLivePositions.map((member) => {
                const isHighlighted = selectedMemberId === member.id;
                const distance =
                  isHighlighted && playerPos
                    ? mapDistanceM(playerPos, member)
                    : null;
                return (
                  <PlayerMarkerPin
                    key={`member-live-${member.id}`}
                    pos={{ nx: member.nx, ny: member.ny }}
                    color="#ffffff"
                    label={(member.name || "").trim().split(/\s+/)[0] || "MEMBER"}
                    highlighted={isHighlighted}
                    distanceM={distance}
                  />
                );
              })}
              {mapMarkers.map((marker) => (
                <MapMarkerPin key={marker.id} marker={marker} />
              ))}
            </PanZoomMapLayer>

            {selectedMemberId && selectedMemberDistance != null ? (
              <div className="pointer-events-none absolute bottom-3 left-3 z-20 rounded-md border bg-card/90 px-3 py-2 backdrop-blur-sm shadow-md">
                <p className="font-data text-[10px] uppercase tracking-widest text-muted-foreground">
                  Selected ally
                </p>
                <p className="font-headline text-sm font-semibold">
                  {selectedMemberDistance}m
                </p>
              </div>
            ) : null}

            <Button
              variant="outline"
              size="icon"
              onClick={() => setMarkersPanelOpen((o) => !o)}
              aria-expanded={markersPanelOpen}
              aria-controls="active-markers-panel"
              title={markersPanelOpen ? "Hide markers" : "Show markers"}
              className={`absolute top-1/2 -translate-y-1/2 z-30 bg-card/90 backdrop-blur-sm shadow-md transition-[right] duration-200 ease-out ${
                markersPanelOpen ? "right-[calc(16rem+0.75rem)]" : "right-3"
              }`}
            >
              <Icon
                name={markersPanelOpen ? "chevron_right" : "chevron_left"}
                className="text-lg"
              />
            </Button>

            <aside
              id="active-markers-panel"
              aria-hidden={!markersPanelOpen}
              className={`absolute top-0 right-0 h-full w-64 flex flex-col bg-card/95 backdrop-blur-md border-l border-border/70 shadow-xl transition-transform duration-200 ease-out z-20 ${
                markersPanelOpen
                  ? "translate-x-0"
                  : "translate-x-full pointer-events-none"
              }`}
            >
              <div className="p-4 shrink-0">
                <h3 className="font-headline text-sm font-semibold tracking-wide">
                  Active Markers
                </h3>
                <p className="text-xs text-muted-foreground">
                  {mapMarkers.length} marker{mapMarkers.length !== 1 ? "s" : ""} placed
                </p>
              </div>
              <Separator />
              <div className="scroll-tactical flex-1 min-h-0 overflow-y-auto p-3 space-y-1">
                {mapMarkers.length === 0 ? (
                  <div className="flex flex-col items-center justify-center py-8 text-center">
                    <Icon name="location_off" className="text-3xl text-muted-foreground mb-2" />
                    <p className="text-xs text-muted-foreground max-w-[10rem]">
                      {hasSquad
                        ? "No markers yet. Double-click the map to add one."
                        : "Join or create a squad to place markers."}
                    </p>
                  </div>
                ) : (
                  mapMarkers.map((m) => {
                    const Ri = getMarkerIconComponent(m.iconKey);
                    return (
                      <div
                        key={m.id}
                        className="group flex cursor-pointer items-center justify-between rounded-lg p-2.5 hover:bg-accent/40 transition-colors"
                      >
                        <div className="flex min-w-0 items-center gap-2.5">
                          <Ri
                            className="shrink-0 text-lg"
                            style={{ color: m.color }}
                            aria-hidden
                          />
                          <span className="text-sm truncate">{m.name}</span>
                        </div>
                        <Button
                          variant="ghost"
                          size="icon-xs"
                          title="Remove marker"
                          onClick={() => removeMapMarker(m.id)}
                          className="shrink-0 opacity-100 lg:opacity-0 lg:group-hover:opacity-100 transition-opacity"
                        >
                          <Icon name="close" className="text-xs" />
                        </Button>
                      </div>
                    );
                  })
                )}
              </div>
              {mapMarkers.length > 0 && (
                <>
                  <Separator />
                  <div className="p-3 shrink-0">
                    <Button
                      variant="outline"
                      size="sm"
                      onClick={() => {
                        if (squadId <= 0) return;
                        void fetchNui<boolean>("squad:clearWaypoints", squadId).then(
                          (ok) => {
                            if (ok) {
                              void refreshWaypoints(squadId);
                            }
                          },
                        );
                      }}
                      className="w-full"
                    >
                      <Icon name="delete_sweep" className="text-base" />
                      Clear all
                    </Button>
                  </div>
                </>
              )}
            </aside>

            <AddMarkerModal
              open={markerModalOpen}
              normalizedPos={pendingMarkerPos}
              onClose={closeMarkerModal}
              onConfirm={(payload) => {
                if (squadId <= 0) return;
                void fetchNui<boolean>("squad:addWaypoint", {
                  squadID: squadId,
                  name: payload.name,
                  iconKey: payload.iconKey,
                  color: payload.color,
                  nx: payload.nx,
                  ny: payload.ny,
                }).then((ok) => {
                  if (ok) {
                    void refreshWaypoints(squadId);
                  }
                });
              }}
            />
            <InvitePlayerModal
              open={inviteModalOpen}
              onClose={() => setInviteModalOpen(false)}
              onConfirm={(playerId) => {
                void fetchNui("squad:invitePlayer", { playerId }).then(() => {
                  void refreshSquadState();
                  let runs = 0;
                  const timer = window.setInterval(() => {
                    runs += 1;
                    void refreshSquadState();
                    if (runs >= 12) {
                      window.clearInterval(timer);
                    }
                  }, 1000);
                });
              }}
            />
            <CreateSquadModal
              open={createSquadModalOpen}
              onClose={() => setCreateSquadModalOpen(false)}
              onConfirm={(name) => {
                void fetchNui<boolean>("createSquad", { name }).then((ok) => {
                  if (ok) {
                    void refreshSquadState();
                  }
                });
              }}
            />
          </section>
        </main>

        {isDev ? (
          <div className="fixed bottom-3 left-1/2 z-50 -translate-x-1/2 rounded-full border border-border/60 bg-card/90 px-4 py-1.5 text-[11px] text-muted-foreground backdrop-blur-sm">
            Dev preview · Team tag:{" "}
            <a
              href="?dui=teamtag"
              className="text-foreground underline-offset-2 hover:underline"
            >
              ?dui=teamtag
            </a>
          </div>
        ) : null}
      </div>
    </div>
  );
};

export default App;
