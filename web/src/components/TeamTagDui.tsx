import { useEffect, useState } from "react";
import { IoIosPerson } from "react-icons/io";

interface TeamTagPayload {
  type: "setTeamTagData";
  name?: string;
  distance?: string;
}

export const TeamTagDui: React.FC = () => {
  const [name, setName] = useState("Member");
  const [distance, setDistance] = useState("");

  useEffect(() => {
    const onMessage = (event: MessageEvent<TeamTagPayload>) => {
      const payload = event.data;
      if (!payload || payload.type !== "setTeamTagData") return;
      setName(String(payload.name ?? "Member"));
      setDistance(String(payload.distance ?? ""));
    };

    window.addEventListener("message", onMessage as EventListener);
    return () => window.removeEventListener("message", onMessage as EventListener);
  }, []);

  return (
    <div
      style={{
        width: "100vw",
        height: "100vh",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        pointerEvents: "none",
        background: "transparent",
      }}
    >
      <div
        style={{
          display: "inline-flex",
          flexDirection: "column",
          alignItems: "center",
          gap: 4,
          padding: "12px 16px",
          borderRadius: 14,
          color: "#ffffff",
          whiteSpace: "nowrap",
          textShadow: "0 1px 2px rgba(0, 0, 0, 0.75)",
        }}
      >
        <IoIosPerson size={34} color="#ffffff" />
        <span
          style={{
            fontSize: 32,
            lineHeight: 1,
            color: "#ffffff",
            fontFamily: '"Space Grotesk", sans-serif',
            fontWeight: 700,
            letterSpacing: "0.02em",
          }}
        >
          {name}
        </span>
        <span
          style={{
            fontSize: 24,
            lineHeight: 1,
            color: "#ffffff",
            fontFamily: '"JetBrains Mono", ui-monospace, monospace',
            fontWeight: 500,
            letterSpacing: "0.04em",
          }}
        >
          {distance}
        </span>
      </div>
    </div>
  );
};
