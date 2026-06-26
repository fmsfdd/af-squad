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

export interface CreateSquadModalProps {
  open: boolean;
  onClose: () => void;
  onConfirm: (name: string) => void;
}

const MAX_NAME_LEN = 40;

export const CreateSquadModal: React.FC<CreateSquadModalProps> = ({
  open,
  onClose,
  onConfirm,
}) => {
  const [squadName, setSquadName] = useState("");

  useEffect(() => {
    if (!open) return;
    setSquadName("");
  }, [open]);

  const trimmed = squadName.trim();
  const validName = trimmed.length > 0;

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!validName) return;
    onConfirm(trimmed);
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
            <DialogTitle className="font-headline">Create Squad</DialogTitle>
            <DialogDescription>
              Choose a name for your squad. You will be the squad lead.
            </DialogDescription>
          </DialogHeader>

          <div className="space-y-2">
            <Label htmlFor="squad-name">Squad name</Label>
            <Input
              id="squad-name"
              type="text"
              value={squadName}
              onChange={(e) =>
                setSquadName(e.target.value.slice(0, MAX_NAME_LEN))
              }
              placeholder="e.g. NIGHT RAIDERS"
              maxLength={MAX_NAME_LEN}
              autoFocus
              autoComplete="off"
              spellCheck={false}
            />
          </div>

          <DialogFooter>
            <Button type="button" variant="outline" onClick={onClose}>
              Cancel
            </Button>
            <Button type="submit" disabled={!validName}>
              Create
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
};
