"use client";

import { MemorizationWorkspace } from "./MemorizationWorkspace";
import { ReminderManager } from "./ReminderManager";

export default function MemorizationPage() {
  return (
    <div className="memorization-stack">
      <MemorizationWorkspace />
      <ReminderManager variant="review" />
    </div>
  );
}
