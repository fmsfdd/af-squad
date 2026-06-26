import { useEffect, useState } from "react";
import { IoIosPerson } from "react-icons/io";

interface TeamTagPayload {
  type?: string;
  name?: string;
  distance?: string;
}

function parseTeamTagPayload(raw: unknown): TeamTagPayload | null {
  if (typeof raw === "string") {
    try {
      return JSON.parse(raw) as TeamTagPayload;
    } catch {
      return null;
    }
  }
  if (raw && typeof raw === "object") {
    return raw as TeamTagPayload;
  }
  return null;
}

export const TeamTagDui: React.FC = () => {
  const [name, setName] = useState("");
  const [distance, setDistance] = useState("");

  useEffect(() => {
    const onMessage = (event: MessageEvent) => {
      const payload = parseTeamTagPayload(event.data);
      if (!payload || payload.type !== "setTeamTagData") return;
      setName(String(payload.name ?? ""));
      setDistance(String(payload.distance ?? ""));
    };

    window.addEventListener("message", onMessage);
    return () => window.removeEventListener("message", onMessage);
  }, []);

  return (
    <div
      style={{
        width: "100%",
        height: "100%",
        boxSizing: "border-box",
        display: "flex",
        flexDirection: "column",
        alignItems: "center",
        justifyContent: "center",
        gap: 3,
        padding: "6px 10px",
        pointerEvents: "none",
        background: "transparent",
        color: "#ffffff",
        whiteSpace: "nowrap",
      }}
    >
      <IoIosPerson size={24} color="#ffffff" style={{ filter: "drop-shadow(0 1px 2px rgba(0,0,0,0.85))" }} />
      {name ? (
        <span
          style={{
            fontSize: 20,
            lineHeight: 1,
            fontFamily: '"Space Grotesk", system-ui, sans-serif',
            fontWeight: 700,
            letterSpacing: "0.02em",
            textShadow: "0 1px 3px rgba(0, 0, 0, 0.9), 0 0 8px rgba(0, 0, 0, 0.45)",
          }}
        >
          {name}
        </span>
      ) : null}
      {distance ? (
        <span
          style={{
            fontSize: 15,
            lineHeight: 1,
            fontFamily: '"JetBrains Mono", ui-monospace, monospace',
            fontWeight: 500,
            letterSpacing: "0.04em",
            textShadow: "0 1px 3px rgba(0, 0, 0, 0.9), 0 0 8px rgba(0, 0, 0, 0.45)",
          }}
        >
          {distance}
        </span>
      ) : null}
    </div>
  );
};
