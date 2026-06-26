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

export interface InvitePlayerModalProps {
  open: boolean;
  onClose: () => void;
  onConfirm: (playerId: number) => void;
}

export const InvitePlayerModal: React.FC<InvitePlayerModalProps> = ({
  open,
  onClose,
  onConfirm,
}) => {
  const [playerIdInput, setPlayerIdInput] = useState("");

  useEffect(() => {
    if (!open) return;
    setPlayerIdInput("");
  }, [open]);

  const playerId = Number(playerIdInput);
  const validPlayerId = Number.isInteger(playerId) && playerId > 0;

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!validPlayerId) return;
    onConfirm(playerId);
    onClose();
  };

  return (
    <Dialog
      open={open}
      onOpenChange={(isOpen) => {
        if (!isOpen) onClose();
      }}
    >
      <DialogContent className="sm:max-w-sm">
        <form onSubmit={submit} className="contents">
          <DialogHeader>
            <DialogTitle className="font-headline">Invite Player</DialogTitle>
            <DialogDescription>
              Enter the server ID of the player you want to invite.
            </DialogDescription>
          </DialogHeader>

          <div className="space-y-2">
            <Label htmlFor="invite-player-id">Player ID</Label>
            <Input
              id="invite-player-id"
              type="number"
              min={1}
              step={1}
              value={playerIdInput}
              onChange={(e) => setPlayerIdInput(e.target.value)}
              placeholder="e.g. 12"
              className="appearance-none [moz-appearance:textfield] [&::-webkit-inner-spin-button]:appearance-none [&::-webkit-outer-spin-button]:appearance-none"
              autoFocus
            />
          </div>

          <DialogFooter>
            <Button type="button" variant="outline" onClick={onClose}>
              Cancel
            </Button>
            <Button type="submit" disabled={!validPlayerId}>
              Invite
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
};
