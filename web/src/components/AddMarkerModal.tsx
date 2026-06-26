import React, { useEffect, useState } from "react";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import {
  MARKER_COLOR_SWATCHES,
  MARKER_ICON_CHOICES,
  type MapMarkerIconKey,
} from "../map/markerIconChoices";

export interface NewMapMarkerPayload {
  name: string;
  iconKey: MapMarkerIconKey;
  color: string;
  nx: number;
  ny: number;
}

export interface AddMarkerModalProps {
  open: boolean;
  normalizedPos: { nx: number; ny: number } | null;
  onClose: () => void;
  onConfirm: (data: NewMapMarkerPayload) => void;
}

export const AddMarkerModal: React.FC<AddMarkerModalProps> = ({
  open,
  normalizedPos,
  onClose,
  onConfirm,
}) => {
  const [name, setName] = useState("");
  const [iconKey, setIconKey] = useState<MapMarkerIconKey>(
    MARKER_ICON_CHOICES[0].key,
  );
  const [color, setColor] = useState<string>(MARKER_COLOR_SWATCHES[0].hex);

  useEffect(() => {
    if (!open) return;
    setName("");
    setIconKey(MARKER_ICON_CHOICES[0].key);
    setColor(MARKER_COLOR_SWATCHES[0].hex);
  }, [open]);

  const effectiveOpen = open && normalizedPos != null;

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    const trimmed = name.trim();
    if (!trimmed || !normalizedPos) return;
    onConfirm({
      name: trimmed,
      iconKey,
      color,
      nx: normalizedPos.nx,
      ny: normalizedPos.ny,
    });
    onClose();
  };

  return (
    <Dialog
      open={effectiveOpen}
      onOpenChange={(isOpen) => {
        if (!isOpen) onClose();
      }}
    >
      <DialogContent className="sm:max-w-md">
        <form onSubmit={submit} className="contents">
          <DialogHeader>
            <DialogTitle className="font-headline">Add marker</DialogTitle>
            <DialogDescription>
              Double-click the map to place. Choose icon, colour and label.
            </DialogDescription>
          </DialogHeader>

          <div className="space-y-5">
            <div className="space-y-2">
              <Label htmlFor="marker-name">Name</Label>
              <Input
                id="marker-name"
                type="text"
                value={name}
                onChange={(e) => setName(e.target.value)}
                placeholder="e.g. SUPPLY_DROP"
                autoFocus
                maxLength={48}
              />
            </div>

            <div className="space-y-2">
              <Label>Icon</Label>
              <div className="grid grid-cols-4 gap-2 sm:grid-cols-6">
                {MARKER_ICON_CHOICES.map(({ key, label, Icon }) => {
                  const selected = iconKey === key;
                  return (
                    <Button
                      key={key}
                      type="button"
                      variant="outline"
                      title={label}
                      onClick={() => setIconKey(key)}
                      className={`h-11 w-full ${
                        selected
                          ? "border-primary bg-primary/15 text-foreground"
                          : ""
                      }`}
                    >
                      <Icon className="text-xl" aria-hidden />
                    </Button>
                  );
                })}
              </div>
            </div>

            <div className="space-y-2">
              <Label>Colour</Label>
              <div className="flex flex-wrap gap-2">
                {MARKER_COLOR_SWATCHES.map((sw) => {
                  const selected = color === sw.hex;
                  return (
                    <button
                      key={sw.hex}
                      type="button"
                      title={sw.label}
                      onClick={() => setColor(sw.hex)}
                      className={`h-9 w-9 rounded-md border-2 transition-colors cursor-pointer ${
                        selected
                          ? "border-foreground ring-2 ring-foreground ring-offset-2 ring-offset-background"
                          : "border-transparent opacity-90 hover:opacity-100 hover:border-border"
                      }`}
                      style={{ backgroundColor: sw.hex }}
                    />
                  );
                })}
              </div>
            </div>
          </div>

          <DialogFooter>
            <Button type="button" variant="outline" onClick={onClose}>
              Cancel
            </Button>
            <Button type="submit" disabled={!name.trim()}>
              Place marker
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
};
