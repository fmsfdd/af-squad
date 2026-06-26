import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { MapPanZoomContext } from "../map/mapPanZoomContext";
import { useVisibility } from "../providers/VisibilityProvider";
import { Button } from "@/components/ui/button";

const MIN_ZOOM_MULT = 1;
const MAX_ZOOM_MULT = 4;
/** Zoom inicial ao carregar / novo atlas (1 = cobrir viewport; >1 ligeiramente mais próximo). */
const DEFAULT_ZOOM_MULT = 1.6;
const WHEEL_FACTOR = 1.09;
/** Margem extra (px) para puxar o mapa um pouco para além dos bordos “justos”. */
const MAP_PAN_OVERSCROLL_PX = 56;
/** Sobe a vista inicial em relação ao fundo do atlas (px); mais = mapa um pouco mais “para cima”. */
const DEFAULT_PAN_LIFT_PX = 72;

function clampZoomMult(z: number): number {
  return Math.min(MAX_ZOOM_MULT, Math.max(MIN_ZOOM_MULT, z));
}

type Pan = { x: number; y: number };

/** zoomMult 1 = cobrir o viewport; valores iniciais usam DEFAULT_ZOOM_MULT */
type View = { pan: Pan; zoomMult: number };

type Dims = { vw: number; vh: number; nw: number; nh: number };

function coverScale(d: Dims): number {
  return Math.max(d.vw / d.nw, d.vh / d.nh);
}

/**
 * Limita o pan para o mapa não fugir demasiado; overscroll permite arrastar um pouco
 * para além do alinhamento perfeito com o viewport.
 */
function clampPan(pan: Pan, d: Dims, effScale: number): Pan {
  const o = MAP_PAN_OVERSCROLL_PX;
  const W = d.nw * effScale;
  const H = d.nh * effScale;
  const minX = d.vw - W - o;
  const minY = d.vh - H - o;
  const maxX = o;
  const maxY = o;
  return {
    x: Math.min(maxX, Math.max(minX, pan.x)),
    y: Math.min(maxY, Math.max(minY, pan.y)),
  };
}

/** Pan inicial: perto do fundo do atlas, ligeiramente levantado + centrado em X. */
function defaultPan(d: Dims, effScale: number): Pan {
  const W = d.nw * effScale;
  const H = d.nh * effScale;
  const o = MAP_PAN_OVERSCROLL_PX;
  const minY = d.vh - H - o;
  return clampPan(
    { x: (d.vw - W) / 2, y: minY + DEFAULT_PAN_LIFT_PX },
    d,
    effScale,
  );
}

function zoomTowardPoint(
  state: View,
  ex: number,
  ey: number,
  factor: number,
  cs: number,
  d: Dims,
): View {
  const prevEff = cs * state.zoomMult;
  const newMult = clampZoomMult(state.zoomMult * factor);
  const newEff = cs * newMult;
  if (Math.abs(newEff - prevEff) < 1e-9) {
    return state;
  }
  const wx = (ex - state.pan.x) / prevEff;
  const wy = (ey - state.pan.y) / prevEff;
  return {
    zoomMult: newMult,
    pan: clampPan(
      {
        x: ex - wx * newEff,
        y: ey - wy * newEff,
      },
      d,
      newEff,
    ),
  };
}

function Icon({ name, className = "" }: { name: string; className?: string }) {
  return (
    <span className={`material-symbols-outlined ${className}`.trim()}>
      {name}
    </span>
  );
}

export interface PanZoomMapLayerProps {
  atlasSrc: string;
  children?: React.ReactNode;
  /** Fixed overlay; pointer-events none so map/zoom stay usable */
  topLeftOverlay?: React.ReactNode;
  /** Normalized position (0–1) on the atlas; fired on double-click on the map */
  onRequestAddMarker?: (pos: { nx: number; ny: number }) => void;
  /** Normalized position (0–1) on the atlas; fired on single click on the map */
  onMapClick?: (pos: { nx: number; ny: number }) => void;
}

export const PanZoomMapLayer: React.FC<PanZoomMapLayerProps> = ({
  atlasSrc,
  children,
  topLeftOverlay,
  onRequestAddMarker,
  onMapClick,
}) => {
  const viewportRef = useRef<HTMLDivElement>(null);
  const viewRef = useRef<View>({
    pan: { x: 0, y: 0 },
    zoomMult: DEFAULT_ZOOM_MULT,
  });
  const [view, setView] = useState<View>({
    pan: { x: 0, y: 0 },
    zoomMult: DEFAULT_ZOOM_MULT,
  });
  viewRef.current = view;

  const [dims, setDims] = useState<Dims | null>(null);
  const fittedKeyRef = useRef<string | null>(null);
  const prevAtlasSrcRef = useRef<string | null>(null);
  const imgRef = useRef<HTMLImageElement>(null);
  const { visible } = useVisibility();

  /** Só limpar dims quando o ficheiro do atlas muda — no 1º mount não, senão apaga o onLoad (imagem em cache). */
  useEffect(() => {
    if (prevAtlasSrcRef.current === null) {
      prevAtlasSrcRef.current = atlasSrc;
      return;
    }
    if (prevAtlasSrcRef.current !== atlasSrc) {
      prevAtlasSrcRef.current = atlasSrc;
      fittedKeyRef.current = null;
      setDims(null);
    }
  }, [atlasSrc]);

  const dragRef = useRef<{
    pointerId: number;
    startX: number;
    startY: number;
    originPan: Pan;
  } | null>(null);
  const draggedRef = useRef(false);

  const cs = useMemo(() => (dims ? coverScale(dims) : 0), [dims]);
  const effScale = dims ? cs * view.zoomMult : 0;
  const mapReady = dims != null && cs > 0;

  const setViewSafe = useCallback((updater: (v: View) => View) => {
    setView((prev) => {
      const next = updater(prev);
      viewRef.current = next;
      return next;
    });
  }, []);

  const applyAtlasDims = useCallback((im: HTMLImageElement, depth = 0) => {
    const vp = viewportRef.current;
    if (!vp || im.naturalWidth < 1 || im.naturalHeight < 1) return;
    const vw = vp.clientWidth;
    const vh = vp.clientHeight;
    if (vw < 1 || vh < 1) {
      if (depth < 40) {
        requestAnimationFrame(() => applyAtlasDims(im, depth + 1));
      }
      return;
    }
    setDims({
      vw,
      vh,
      nw: im.naturalWidth,
      nh: im.naturalHeight,
    });
  }, []);

  const onAtlasLoad = useCallback(
    (e: React.SyntheticEvent<HTMLImageElement>) => {
      applyAtlasDims(e.currentTarget);
    },
    [applyAtlasDims],
  );

  const remeasureAtlas = useCallback(() => {
    const im = imgRef.current;
    if (im?.complete && im.naturalWidth > 0) {
      applyAtlasDims(im);
    }
  }, [applyAtlasDims]);

  /** Imagem já em cache: onLoad pode ter corrido antes do handler existir */
  useEffect(() => {
    remeasureAtlas();
  }, [atlasSrc, remeasureAtlas]);

  /** NUI starts hidden (display:none) — viewport is 0×0 until opened; remeasure on show/resize */
  useEffect(() => {
    if (!visible) return;
    remeasureAtlas();
    const t1 = window.setTimeout(remeasureAtlas, 0);
    const t2 = window.setTimeout(remeasureAtlas, 100);
    return () => {
      window.clearTimeout(t1);
      window.clearTimeout(t2);
    };
  }, [visible, remeasureAtlas]);

  useEffect(() => {
    const vp = viewportRef.current;
    if (!vp) return;

    const ro = new ResizeObserver(() => {
      remeasureAtlas();
    });
    ro.observe(vp);
    return () => ro.disconnect();
  }, [remeasureAtlas]);

  useEffect(() => {
    if (!dims) return;
    const key = `${dims.nw}x${dims.nh}`;
    if (fittedKeyRef.current === key) return;
    fittedKeyRef.current = key;
    const cs0 = coverScale(dims);
    const eff0 = cs0 * DEFAULT_ZOOM_MULT;
    const pan0 = defaultPan(dims, eff0);
    const v = { pan: pan0, zoomMult: DEFAULT_ZOOM_MULT };
    setView(v);
    viewRef.current = v;
  }, [dims?.nw, dims?.nh]);

  const onWheelNative = useCallback(
    (e: WheelEvent) => {
      if (!dims || cs <= 0) return;
      const el = viewportRef.current;
      if (!el) return;
      if (e.cancelable) {
        e.preventDefault();
      }
      e.stopPropagation();
      const rect = el.getBoundingClientRect();
      const ex = e.clientX - rect.left;
      const ey = e.clientY - rect.top;
      const factor = e.deltaY < 0 ? WHEEL_FACTOR : 1 / WHEEL_FACTOR;
      setViewSafe((v) => zoomTowardPoint(v, ex, ey, factor, cs, dims));
    },
    [setViewSafe, dims, cs],
  );

  useEffect(() => {
    const el = viewportRef.current;
    if (!el) return;

    el.addEventListener("wheel", onWheelNative, { passive: false });
    return () => {
      el.removeEventListener("wheel", onWheelNative);
    };
  }, [onWheelNative]);

  const zoomByButton = useCallback(
    (factor: number) => {
      if (!dims || cs <= 0) return;
      const el = viewportRef.current;
      if (!el) return;
      const rect = el.getBoundingClientRect();
      setViewSafe((v) =>
        zoomTowardPoint(
          v,
          rect.width / 2,
          rect.height / 2,
          factor,
          cs,
          dims,
        ),
      );
    },
    [setViewSafe, dims, cs],
  );

  const onPointerDown = useCallback(
    (e: React.PointerEvent) => {
      if (e.button !== 0) return;
      const target = e.target as HTMLElement;
      if (target.closest("[data-map-ui]") || target.closest("[data-map-marker]")) {
        return;
      }
      draggedRef.current = false;
      e.currentTarget.setPointerCapture(e.pointerId);
      dragRef.current = {
        pointerId: e.pointerId,
        startX: e.clientX,
        startY: e.clientY,
        originPan: { ...viewRef.current.pan },
      };
    },
    [],
  );

  const onPointerMove = useCallback(
    (e: React.PointerEvent) => {
      const d = dragRef.current;
      if (!d || e.pointerId !== d.pointerId) return;
      if (!dims || cs <= 0) return;
      const dx = e.clientX - d.startX;
      const dy = e.clientY - d.startY;
      if (Math.abs(dx) > 3 || Math.abs(dy) > 3) {
        draggedRef.current = true;
      }
      setViewSafe((v) => {
        const eff = cs * v.zoomMult;
        return {
          ...v,
          pan: clampPan(
            { x: d.originPan.x + dx, y: d.originPan.y + dy },
            dims,
            eff,
          ),
        };
      });
    },
    [setViewSafe, dims, cs],
  );

  const endDrag = useCallback((e: React.PointerEvent) => {
    const d = dragRef.current;
    if (d && e.pointerId === d.pointerId) {
      dragRef.current = null;
      try {
        (e.currentTarget as HTMLElement).releasePointerCapture(e.pointerId);
      } catch {
        /* already released */
      }
    }
  }, []);

  const eventToNormalized = useCallback(
    (e: React.MouseEvent): { nx: number; ny: number } | null => {
      if (!dims) return null;
      const vp = viewportRef.current;
      if (!vp) return null;
      const rect = vp.getBoundingClientRect();
      const ex = e.clientX - rect.left;
      const ey = e.clientY - rect.top;
      const { pan: p, zoomMult: zm } = viewRef.current;
      const eff = coverScale(dims) * zm;
      const cx = (ex - p.x) / eff;
      const cy = (ey - p.y) / eff;
      return {
        nx: Math.min(1, Math.max(0, cx / dims.nw)),
        ny: Math.min(1, Math.max(0, cy / dims.nh)),
      };
    },
    [dims],
  );

  const onDoubleClick = useCallback(
    (e: React.MouseEvent) => {
      const el = e.target as HTMLElement;
      if (el.closest("[data-map-ui]") || el.closest("[data-map-marker]")) {
        return;
      }
      if (!onRequestAddMarker || !dims) return;
      e.preventDefault();
      e.stopPropagation();
      const pos = eventToNormalized(e);
      if (!pos) return;
      onRequestAddMarker(pos);
    },
    [dims, eventToNormalized, onRequestAddMarker],
  );

  const onClick = useCallback(
    (e: React.MouseEvent) => {
      if (!onMapClick) return;
      if (draggedRef.current) {
        draggedRef.current = false;
        return;
      }
      const el = e.target as HTMLElement;
      if (el.closest("[data-map-ui]") || el.closest("[data-map-marker]")) {
        return;
      }
      const pos = eventToNormalized(e);
      if (!pos) return;
      onMapClick(pos);
    },
    [eventToNormalized, onMapClick],
  );

  const { pan } = view;

  return (
    <div
      ref={viewportRef}
      className="absolute inset-0 overflow-hidden touch-none select-none cursor-grab bg-card active:cursor-grabbing"
      onPointerDown={onPointerDown}
      onPointerMove={onPointerMove}
      onPointerUp={endDrag}
      onPointerCancel={endDrag}
      onClick={onClick}
      onDoubleClick={onDoubleClick}
      style={{ touchAction: "none" }}
    >
      <div className="map-tactical-grid absolute inset-0 z-[1]" aria-hidden />
      <div className="map-scanlines absolute inset-0 z-[1]" aria-hidden />

      <div
        className="absolute left-0 top-0"
        style={{
          transform: `translate3d(${pan.x}px, ${pan.y}px, 0) scale(${mapReady ? effScale : 1})`,
          transformOrigin: "0 0",
        }}
      >
        <MapPanZoomContext.Provider value={{ zoomMult: view.zoomMult }}>
          <img
            ref={imgRef}
            src={atlasSrc}
            alt=""
            draggable={false}
            decoding="async"
            onLoad={onAtlasLoad}
            width={dims ? dims.nw : undefined}
            height={dims ? dims.nh : undefined}
            className={`atlas-map-img pointer-events-none block max-w-none select-none ${
              dims
                ? "opacity-100"
                : "absolute inset-0 h-full w-full object-cover opacity-100"
            }`}
            style={
              dims
                ? { width: dims.nw, height: dims.nh }
                : undefined
            }
          />
          {mapReady ? children : null}
        </MapPanZoomContext.Provider>
      </div>

      {topLeftOverlay != null ? (
        <div className="pointer-events-none absolute left-4 top-4 z-10">
          {topLeftOverlay}
        </div>
      ) : null}

      <div
        className="absolute bottom-3 right-3 z-20 flex flex-col gap-1 rounded-lg border border-border/70 bg-card p-1"
        data-map-ui
      >
        <Button
          variant="ghost"
          size="icon"
          data-map-ui
          title="Aumentar zoom"
          disabled={!mapReady}
          onClick={() => zoomByButton(WHEEL_FACTOR)}
        >
          <Icon name="add" className="text-lg" />
        </Button>
        <Button
          variant="ghost"
          size="icon"
          data-map-ui
          title="Reduzir zoom"
          disabled={!mapReady}
          onClick={() => zoomByButton(1 / WHEEL_FACTOR)}
        >
          <Icon name="remove" className="text-lg" />
        </Button>
      </div>
    </div>
  );
};
