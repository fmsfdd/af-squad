import { createContext, useContext } from "react";

export interface MapPanZoomContextValue {
  /** Zoom relativo ao “fit” inicial; usado para manter pins legíveis no ecrã */
  zoomMult: number;
}

export const MapPanZoomContext = createContext<MapPanZoomContextValue>({
  zoomMult: 1,
});

export function useMapPanZoom(): MapPanZoomContextValue {
  return useContext(MapPanZoomContext);
}
