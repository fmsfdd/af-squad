import type { IconType } from "react-icons";
import { BsExclamationTriangleFill } from "react-icons/bs";
import {
  FaCar,
  FaCrosshairs,
  FaFlag,
  FaSkull,
  FaWineBottle,
} from "react-icons/fa";
import { FaFire, FaGun, FaHouse } from "react-icons/fa6";
import { GiChickenLeg } from "react-icons/gi";
import { MdDangerous, MdPlace } from "react-icons/md";

export const MARKER_ICON_CHOICES = [
  { key: "drumstick", label: "Drumstick", Icon: GiChickenLeg },
  { key: "waterBottle", label: "Water bottle", Icon: FaWineBottle },
  { key: "house", label: "House", Icon: FaHouse },
  { key: "danger", label: "Danger", Icon: MdDangerous },
  { key: "exclamation", label: "Exclamation", Icon: BsExclamationTriangleFill },
  { key: "car", label: "Car", Icon: FaCar },
  { key: "skull", label: "Skull", Icon: FaSkull },
  { key: "crosshairs", label: "Crosshairs", Icon: FaCrosshairs },
  { key: "gun", label: "Weapon", Icon: FaGun },
  { key: "pin", label: "Pin", Icon: MdPlace },
  { key: "flag", label: "Flag", Icon: FaFlag },
  { key: "fire", label: "Fire", Icon: FaFire },
] as const;

export type MapMarkerIconKey = (typeof MARKER_ICON_CHOICES)[number]["key"];

export function getMarkerIconComponent(
  key: MapMarkerIconKey,
): IconType {
  const row = MARKER_ICON_CHOICES.find((c) => c.key === key);
  return row?.Icon ?? BsExclamationTriangleFill;
}

export const MARKER_COLOR_SWATCHES = [
  { hex: "#cd412b", label: "Red" },
  { hex: "#b0d27f", label: "Green" },
  { hex: "#007ba8", label: "Blue" },
  { hex: "#f5a524", label: "Amber" },
  { hex: "#8b5cf6", label: "Violet" },
  { hex: "#ffb4a6", label: "Salmon" },
  { hex: "#151311", label: "Dark" },
] as const;
