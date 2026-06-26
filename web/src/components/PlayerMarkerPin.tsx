import React, { useMemo } from "react";
import { FaMapMarkerAlt } from "react-icons/fa";
import { useMapPanZoom } from "../map/mapPanZoomContext";

function markerScreenCompensator(zoomMult: number): number {
  const inv = 1 / Math.max(zoomMult, 0.08);
  const boosted = inv * 1.32;
  return Math.min(2.25, Math.max(0.3, boosted));
}

export interface PlayerMarkerPos {
  nx: number;
  ny: number;
}

interface PlayerMarkerPinProps {
  pos: PlayerMarkerPos;
  color?: string;
  label?: string;
  distanceM?: number | null;
  highlighted?: boolean;
  isSelf?: boolean;
}

export const PlayerMarkerPin: React.FC<PlayerMarkerPinProps> = ({
  pos,
  color = "#00d9ff",
  label,
  distanceM,
  highlighted = false,
  isSelf = false,
}) => {
  const { zoomMult } = useMapPanZoom();
  const scale = useMemo(() => markerScreenCompensator(zoomMult), [zoomMult]);
  const glow = isSelf ? `${color}66` : `${color}55`;

  return (
    <div
      aria-label={label ? `${label} position` : "Player position"}
      className={`pointer-events-none absolute z-[2] ${highlighted ? "z-[3]" : ""}`}
      style={{
        left: `${pos.nx * 100}%`,
        top: `${pos.ny * 100}%`,
        transform: `translate(-50%, -100%) scale(${scale})`,
        transformOrigin: "bottom center",
      }}
    >
      {highlighted ? (
        <span
          className="absolute left-1/2 top-1/2 h-14 w-14 -translate-x-1/2 -translate-y-1/2 rounded-full border-2 border-foreground/40 animate-pulse"
          aria-hidden
        />
      ) : null}
      <FaMapMarkerAlt
        size={46}
        style={{
          color,
          filter: `drop-shadow(0 0 7px ${glow}) drop-shadow(1px 0 0 rgba(0,0,0,0.7)) drop-shadow(-1px 0 0 rgba(0,0,0,0.7)) drop-shadow(0 1px 0 rgba(0,0,0,0.7)) drop-shadow(0 -1px 0 rgba(0,0,0,0.7))`,
        }}
      />
      {label ? (
        <div
          className="absolute left-1/2 top-full -translate-x-1/2 whitespace-nowrap rounded-lg bg-popover/90 backdrop-blur-sm px-3 py-1.5 text-sm font-medium text-popover-foreground shadow-md"
          style={{ transform: "translate(-50%, 2px)" }}
        >
          {label}
          {distanceM != null ? (
            <span className="font-data ml-1.5 text-[10px] text-muted-foreground">
              {distanceM}m
            </span>
          ) : null}
        </div>
      ) : null}
    </div>
  );
};
