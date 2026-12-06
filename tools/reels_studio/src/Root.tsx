import React from "react";
import { Composition } from "remotion";
import { CombatXRayReelV2 } from "./CombatXRayReelV2";
import {
  PATCHNOTE_TOTAL_FRAMES,
  PatchNoteReel3Split,
  PatchNoteReelProps,
} from "./PatchNoteReel3Split";
import patchnoteProps from "./patchnote_props.json";
import timeline from "./timeline.json";

export const RemotionRoot: React.FC = () => {
  return (
    <>
      <Composition
        id="PatchNoteReel3Split"
        component={PatchNoteReel3Split}
        durationInFrames={PATCHNOTE_TOTAL_FRAMES}
        fps={30}
        width={1080}
        height={1920}
        defaultProps={patchnoteProps as PatchNoteReelProps}
      />
      <Composition
        id="CombatXRayReelV2"
        component={CombatXRayReelV2}
        durationInFrames={timeline.totalFrames}
        fps={timeline.fps}
        width={timeline.width}
        height={timeline.height}
      />
    </>
  );
};
