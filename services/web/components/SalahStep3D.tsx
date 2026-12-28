"use client";

import { lazy, type ReactNode, Suspense, useCallback, useEffect, useState } from "react";

import { SALAH_SCENE_TURN, type SalahStepScene } from "../lib/salah-3d";
import type { Salah3DStageProps } from "./Salah3DStage";

function Salah3DLoadFailed({ onError }: Salah3DStageProps) {
  useEffect(() => onError(), [onError]);
  return null;
}

// three.js stays out of the page load; a failed chunk leaves the still in place. The stage
// renders only in the browser, once the visitor acts on the page. React.lazy rather than
// next/dynamic keeps the lesson's own chunk small enough to carry this import's loader, so
// the page does not pay one more request for it (scripts/lighthouse-budget.mjs).
const Salah3DStage = lazy(() =>
  import("./Salah3DStage").catch(() => ({ default: Salah3DLoadFailed })),
);

function hasWebgl(): boolean {
  try {
    const canvas = document.createElement("canvas");
    const gl = canvas.getContext("webgl2") || canvas.getContext("webgl");
    gl?.getExtension("WEBGL_lose_context")?.loseContext();
    return gl !== null;
  } catch {
    return false;
  }
}

// The first sign of a visitor at the page starts the scene: the page itself loads light.
const ENGAGE_EVENTS = ["pointerdown", "pointermove", "keydown", "touchstart", "wheel", "scroll"] as const;

export type Salah3D = {
  /** The current step shows the running scene over its still. */
  shown: boolean;
  ready: boolean;
  slot: (element: HTMLDivElement | null) => void;
  /** Turns the figure a step to the left (-1) or to the right (1). */
  turn: (direction: -1 | 1) => void;
  /** Back to the view the step opened with. */
  resetCamera: () => void;
  /** Render once in the player; it draws into the current step's slot. */
  stage: ReactNode;
};

/**
 * The schematic 3D scene in place of the pose stills: it starts once the visitor acts on the
 * page and needs WebGL (it plays with reduced motion too, as in the app); any failure leaves
 * the stills for the visit.
 * Each step shows its pose at once and holds it; the visitor only turns the figure.
 */
export function useSalah3D(scene: SalahStepScene | null, lessonHasScenes: boolean): Salah3D {
  const [capable, setCapable] = useState(false);
  const [engaged, setEngaged] = useState(false);
  const [failed, setFailed] = useState(false);
  const [ready, setReady] = useState(false);
  const [camera, setCamera] = useState({ id: 0, turn: 0 });
  const [slot, setSlot] = useState<HTMLDivElement | null>(null);

  useEffect(() => {
    setCapable("WebGLRenderingContext" in window);
  }, []);

  const wanted = capable && lessonHasScenes && !failed;
  useEffect(() => {
    if (!wanted || engaged) return;
    const engage = () => {
      if (hasWebgl()) setEngaged(true);
      else setFailed(true);
    };
    for (const name of ENGAGE_EVENTS) window.addEventListener(name, engage, { once: true, passive: true });
    return () => {
      for (const name of ENGAGE_EVENTS) window.removeEventListener(name, engage);
    };
  }, [engaged, wanted]);

  const fail = useCallback(() => {
    setFailed(true);
    setReady(false);
  }, []);
  const markReady = useCallback(() => setReady(true), []);

  const active = wanted && engaged;
  const view = scene?.view ?? "full";
  return {
    shown: active && scene !== null,
    ready,
    slot: setSlot,
    // Dragging the figure to the right lowers the camera's azimuth; the buttons do the same.
    turn: (direction) => setCamera(({ id }) => ({ id: id + 1, turn: -direction * SALAH_SCENE_TURN })),
    resetCamera: () => setCamera(({ id }) => ({ id: id + 1, turn: 0 })),
    stage: active ? (
      <Suspense fallback={null}>
        <Salah3DStage
          // A view is chosen when the scene mounts.
          key={view}
          slot={slot}
          view={view}
          step={scene && scene.view === "full" ? scene.pose : null}
          camera={camera}
          onReady={markReady}
          onError={fail}
        />
      </Suspense>
    ) : null,
  };
}
