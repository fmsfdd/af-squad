import React, { useMemo } from "react";
import { useMapPanZoom } from "../map/mapPanZoomContext";
import {
  getMarkerIconComponent,
  type MapMarkerIconKey,
} from "../map/markerIconChoices";

const MAP_MARKER_GLYPH_COLOR = "#ffffff";

function markerScreenCompensator(zoomMult: number): number {
  const inv = 1 / Math.max(zoomMult, 0.08);
  const boosted = inv * 1.32;
  return Math.min(2.25, Math.max(0.3, boosted));
}

export interface MapMarkerModel {
  id: string;
  name: string;
  iconKey: MapMarkerIconKey;
  color: string;
  nx: number;
  ny: number;
}

export const MapMarkerPin: React.FC<{ marker: MapMarkerModel }> = ({
  marker,
}) => {
  const { zoomMult } = useMapPanZoom();
  const pinScale = useMemo(() => markerScreenCompensator(zoomMult), [zoomMult]);
  const I = getMarkerIconComponent(marker.iconKey);

  return (
    <div
      data-map-marker
      className="group/marker pointer-events-auto absolute z-[1] cursor-pointer"
      style={{
        left: `${marker.nx * 100}%`,
        top: `${marker.ny * 100}%`,
        transform: `translate(-50%, -50%) scale(${pinScale})`,
        transformOrigin: "center center",
      }}
    >
      <div
        className="flex items-center justify-center rounded-md border border-black/30 p-2"
        style={{
          backgroundColor: marker.color,
          color: MAP_MARKER_GLYPH_COLOR,
        }}
      >
        <I
          className="map-marker-pin-glyph shrink-0"
          color={MAP_MARKER_GLYPH_COLOR}
          size={36}
          style={{ color: MAP_MARKER_GLYPH_COLOR, fill: MAP_MARKER_GLYPH_COLOR }}
          aria-hidden
        />
      </div>
      <div className="absolute left-1/2 top-full z-[2] mt-2 hidden -translate-x-1/2 whitespace-nowrap rounded-md border border-border/50 bg-popover px-3 py-1.5 group-hover/marker:block">
        <p className="font-headline text-sm font-semibold text-popover-foreground">
          {marker.name}
        </p>
      </div>
    </div>
  );
};
