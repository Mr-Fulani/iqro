"use client";

// Loaded lazily only once the visitor acts on the page: this module pulls in three.js.
import { useEffect, useEffectEvent, useState } from "react";

import type { SalahSceneView } from "../lib/salah";
import { mount, type SalahScene, type SalahSceneStepId } from "../lib/salah3d/salah-scene.js";

export type Salah3DStageProps = {
  /** The current step's place for the canvas; null when the step has no 3D. */
  slot: HTMLElement | null;
  view: SalahSceneView;
  /** The pose shown and held (the full view only). */
  step: SalahSceneStepId | null;
  /** The last camera button pressed: `id` grows with each press; a zero `turn` resets the view. */
  camera: { id: number; turn: number };
  onReady: () => void;
  onError: () => void;
};

type Stage = { canvas: HTMLCanvasElement; scene: SalahScene };

/**
 * One canvas and scene for the whole lesson: the canvas moves into the current step's
 * slot, so stepping on keeps the WebGL context instead of building a new one per step.
 */
export default function Salah3DStage({
  slot,
  view,
  step,
  camera,
  onReady,
  onError,
}: Salah3DStageProps) {
  const [stage, setStage] = useState<Stage | null>(null);
  const ready = useEffectEvent(onReady);
  const failed = useEffectEvent(onError);
  const initial = useEffectEvent(() => ({ view, step }));

  useEffect(() => {
    const canvas = document.createElement("canvas");
    canvas.className = "salah-3d-canvas";
    // The picture underneath keeps describing the step to assistive technology.
    canvas.setAttribute("aria-hidden", "true");
    let scene: SalahScene;
    try {
      // Each step opens in its pose and holds it: no movement but the visitor's turns.
      scene = mount(canvas, { pageScroll: true, still: true, ...initial() });
    } catch {
      failed();
      return;
    }
    const lost = (event: Event) => {
      event.preventDefault();
      failed();
    };
    canvas.addEventListener("webglcontextlost", lost);
    setStage({ canvas, scene });
    return () => {
      canvas.removeEventListener("webglcontextlost", lost);
      scene.dispose();
      canvas.remove();
      setStage(null);
    };
  }, []);

  useEffect(() => {
    if (!stage || !slot) return;
    slot.append(stage.canvas);
    const frame = requestAnimationFrame(() => ready());
    return () => {
      cancelAnimationFrame(frame);
      stage.canvas.remove();
    };
  }, [slot, stage]);

  // A new pose shows at once, from the step's own view.
  useEffect(() => {
    if (stage && step) stage.scene.setStep(step);
  }, [stage, step]);

  useEffect(() => {
    if (!stage || camera.id === 0) return;
    if (camera.turn) stage.scene.turn(camera.turn);
    else stage.scene.resetCamera();
  }, [camera, stage]);

  return null;
}
