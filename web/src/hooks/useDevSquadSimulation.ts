import { useEffect } from "react";
import {
  MOCK_LIVE_POSITIONS,
  MOCK_PLAYER_POS,
} from "../data/mockSquad";
import { isEnvBrowser } from "../utils/misc";

type SquadLivePos = {
  id: number;
  name: string;
  nx: number;
  ny: number;
};

function dispatchNui(action: string, data: unknown, delayMs = 0): void {
  const fire = () => {
    window.dispatchEvent(
      new MessageEvent("message", {
        data: { action, data },
      }),
    );
  };
  if (delayMs > 0) {
    window.setTimeout(fire, delayMs);
    return;
  }
  fire();
}

/**
 * Seeds browser dev mode with live squad positions and subtle movement.
 */
export function useDevSquadSimulation(): void {
  useEffect(() => {
    if (!isEnvBrowser()) return;

    dispatchNui("setVisible", true, 100);
    dispatchNui("squad:playerPos", MOCK_PLAYER_POS, 150);
    dispatchNui("squad:memberPositions", MOCK_LIVE_POSITIONS, 200);

    let tick = 0;
    const timer = window.setInterval(() => {
      tick += 1;
      const wobble = Math.sin(tick * 0.4) * 0.008;
      const members: SquadLivePos[] = MOCK_LIVE_POSITIONS.map((m, i) => ({
        ...m,
        nx: Math.min(1, Math.max(0, m.nx + wobble * (i + 1))),
        ny: Math.min(1, Math.max(0, m.ny + wobble * 0.6 * (i + 1))),
      }));

      dispatchNui("squad:memberPositions", members);
    }, 2500);

    return () => window.clearInterval(timer);
  }, []);
}
