import React from "react";
import { Composition } from "remotion";
import { CombatXRayReelV2 } from "./CombatXRayReelV2";
import timeline from "./timeline.json";

export const RemotionRoot: React.FC = () => {
  return (
    <Composition
      id="CombatXRayReelV2"
      component={CombatXRayReelV2}
      durationInFrames={timeline.totalFrames}
      fps={timeline.fps}
      width={timeline.width}
      height={timeline.height}
    />
  );
};
