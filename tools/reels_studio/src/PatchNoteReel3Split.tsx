import React, { useMemo } from "react";
import {
  AbsoluteFill,
  Img,
  Loop,
  OffthreadVideo,
  Sequence,
  interpolate,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";
import defaultPatchNoteProps from "./patchnote_props.json";

export type PatchItem = {
  num: string | number;
  tag: string;
  headline: string;
  subline: string;
  video_file: string;
  clip_start_sec?: number;
  clip_duration_sec?: number;
};

export type WordBoundaryCaption = {
  start_sec: number;
  end_sec: number;
  text: string;
  highlight: boolean;
};

export type PatchNoteReelProps = {
  release_label?: string;
  title_main?: string;
  title_sub?: string;
  patches?: PatchItem[];
  captions?: WordBoundaryCaption[];
};

const FPS = 30;
const WIDTH = 1080;
const HEIGHT = 1920;

const TITLE_START = 0;
const TITLE_DUR = 75; // 0.0 - 2.5s
const P1_START = 75;
const P1_DUR = 210; // 2.5 - 9.5s
const P2_START = 285;
const P2_DUR = 210; // 9.5 - 16.5s
const P3_START = 495;
const P3_DUR = 210; // 16.5 - 23.5s
const SPLIT_START = 705;
const SPLIT_DUR = 120; // 23.5 - 27.5s
export const PATCHNOTE_TOTAL_FRAMES = 825;

// Editorial Palette: Obsidian + Paper Ivory + Vermilion + Warm Gold (ZERO neon cyan/magenta/purple)
const OBSIDIAN = "#0E1016";
const OBSIDIAN_SURFACE = "#151822";
const OBSIDIAN_ELEVATED = "#1C202D";
const OBSIDIAN_DEEP = "#090B10";
const IVORY = "#FAF8F4";
const IVORY_MUTED = "#C7C2B8";
const IVORY_SOFT = "#9D988E";
const VERMILION = "#E5392D";
const GOLD = "#FACC15";

const FONT_STACK =
  "'Pretendard', 'Noto Sans KR', 'Malgun Gothic', -apple-system, sans-serif";
const MONO_STACK = "'JetBrains Mono', 'Consolas', monospace";

const SCENE_CUTS_SEC = [2.5, 9.5, 16.5, 23.5];

const FontStyle: React.FC = () => (
  <style>{`
    @import url('https://cdn.jsdelivr.net/gh/orioncactus/pretendard/dist/web/static/pretendard.css');
    @import url('https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@600;800&display=swap');
    * { box-sizing: border-box; }
  `}</style>
);

type DisplayChunk = {
  words: WordBoundaryCaption[];
  startSec: number;
  endSec: number;
};

function crossesSceneCut(aEnd: number, bStart: number): boolean {
  return SCENE_CUTS_SEC.some((cut) => aEnd <= cut + 0.05 && bStart >= cut - 0.05);
}

function groupCaptions(captions: WordBoundaryCaption[]): DisplayChunk[] {
  if (!captions || captions.length === 0) return [];
  const sorted = [...captions].sort((a, b) => a.start_sec - b.start_sec);
  const chunks: DisplayChunk[] = [];
  let i = 0;
  while (i < sorted.length) {
    const first = sorted[i];
    if (first.text.trim().includes(" ")) {
      chunks.push({
        words: [first],
        startSec: first.start_sec,
        endSec: first.end_sec,
      });
      i += 1;
      continue;
    }

    const grp: WordBoundaryCaption[] = [first];
    if (i + 1 < sorted.length) {
      const second = sorted[i + 1];
      const gap1 = second.start_sec - first.end_sec;
      if (
        !second.text.trim().includes(" ") &&
        gap1 < 0.35 &&
        !crossesSceneCut(first.end_sec, second.start_sec)
      ) {
        grp.push(second);
        if (i + 2 < sorted.length) {
          const third = sorted[i + 2];
          const twoLen = first.text.length + second.text.length;
          const gap2 = third.start_sec - second.end_sec;
          if (
            twoLen <= 5 &&
            !third.text.trim().includes(" ") &&
            gap2 < 0.32 &&
            !crossesSceneCut(second.end_sec, third.start_sec)
          ) {
            grp.push(third);
          }
        }
      }
    }

    chunks.push({
      words: grp,
      startSec: grp[0].start_sec,
      endSec: grp[grp.length - 1].end_sec,
    });
    i += grp.length;
  }
  return chunks;
}

const KineticCaptions: React.FC<{
  chunks: DisplayChunk[];
  globalStartSec: number;
  globalEndSec: number;
  bottom?: number;
}> = ({ chunks, globalStartSec, globalEndSec, bottom = 175 }) => {
  const localFrame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const nowSec = globalStartSec + localFrame / fps;

  const sceneChunks = useMemo(
    () =>
      chunks.filter(
        (c) => c.endSec > globalStartSec - 0.05 && c.startSec < globalEndSec - 0.05
      ),
    [chunks, globalStartSec, globalEndSec]
  );

  if (sceneChunks.length === 0) return null;

  let activeIdx = sceneChunks.findIndex(
    (c, idx) =>
      nowSec >= c.startSec - 0.04 &&
      (nowSec <= c.endSec + 0.16 ||
        (idx === sceneChunks.length - 1 && nowSec >= c.startSec && nowSec <= globalEndSec))
  );
  if (activeIdx === -1 && nowSec < sceneChunks[0].startSec && sceneChunks[0].startSec - nowSec < 0.35) {
    activeIdx = 0;
  }
  if (activeIdx === -1) return null;

  const cap = sceneChunks[activeIdx];
  const popFrame = Math.max(0, Math.round((nowSec - cap.startSec) * fps));
  const pop = spring({
    frame: popFrame,
    fps,
    config: { damping: 14, stiffness: 280, mass: 0.55 },
  });
  const scale = interpolate(pop, [0, 1], [0.85, 1]);
  const translateY = interpolate(pop, [0, 1], [18, 0]);

  return (
    <div
      style={{
        position: "absolute",
        left: 44,
        right: 44,
        bottom,
        display: "flex",
        justifyContent: "center",
        alignItems: "center",
        pointerEvents: "none",
        zIndex: 45,
      }}
    >
      <div
        style={{
          display: "flex",
          flexWrap: "wrap",
          justifyContent: "center",
          gap: "10px 16px",
          transform: `scale(${scale}) translateY(${translateY}px)`,
          padding: "16px 28px",
          borderRadius: 20,
          background: "rgba(14, 16, 22, 0.90)",
          border: "2px solid rgba(250, 248, 244, 0.22)",
          borderBottom: `4px solid ${VERMILION}`,
          boxShadow: "0 18px 48px rgba(0, 0, 0, 0.72)",
        }}
      >
        {cap.words.map((w, idx) => {
          const isSpoken = nowSec >= w.start_sec - 0.02 && nowSec <= w.end_sec + 0.08;
          const isHot = w.highlight || isSpoken;
          return (
            <span
              key={`${activeIdx}-${idx}`}
              style={{
                fontFamily: FONT_STACK,
                fontWeight: 900,
                fontSize: 60,
                lineHeight: 1.14,
                letterSpacing: "-0.03em",
                color: isHot ? GOLD : IVORY,
                textShadow: isHot
                  ? `0 5px 0 ${OBSIDIAN_DEEP}, 0 0 18px rgba(250, 204, 21, 0.35)`
                  : `0 5px 0 ${OBSIDIAN_DEEP}, 0 8px 18px rgba(0, 0, 0, 0.85)`,
                WebkitTextStroke: `2px ${OBSIDIAN_DEEP}`,
                display: "inline-block",
                transform: isHot ? "scale(1.06)" : "none",
              }}
            >
              {w.text}
            </span>
          );
        })}
      </div>
    </div>
  );
};

const TopProgressBar: React.FC<{ totalFrames: number }> = ({ totalFrames }) => {
  const frame = useCurrentFrame();
  const pct = Math.min(100, Math.max(0, (frame / totalFrames) * 100));
  return (
    <div
      style={{
        position: "absolute",
        top: 14,
        left: 36,
        right: 36,
        height: 6,
        borderRadius: 99,
        background: "rgba(250, 248, 244, 0.16)",
        overflow: "hidden",
        zIndex: 80,
      }}
    >
      <div
        style={{
          width: `${pct}%`,
          height: "100%",
          borderRadius: 99,
          background: `linear-gradient(90deg, ${VERMILION} 0%, ${GOLD} 100%)`,
        }}
      />
    </div>
  );
};

const LoopingClip: React.FC<{
  videoFile: string;
  clipStartSec?: number;
  clipDurationSec?: number;
  playbackRate?: number;
  style?: React.CSSProperties;
}> = ({ videoFile, clipStartSec = 0, clipDurationSec = 3.0, playbackRate = 1.0, style }) => {
  const { fps } = useVideoConfig();
  const safeStart = Math.max(0, clipStartSec);
  const startFrom = Math.round(safeStart * fps);
  const remainingSec = Math.max(1.2, (clipDurationSec || 3.0) - safeStart);
  const loopFrames = Math.max(30, Math.floor(remainingSec * fps) - 2);

  return (
    <Loop durationInFrames={loopFrames}>
      <OffthreadVideo
        src={staticFile(videoFile)}
        startFrom={startFrom}
        playbackRate={playbackRate}
        muted
        style={{
          width: "100%",
          height: "100%",
          objectFit: "cover",
          ...style,
        }}
      />
    </Loop>
  );
};

/* ============================================================================
 * SCENE 0 (0-75f, 0.0-2.5s): EDITORIAL TITLE CARD
 * ========================================================================== */
const SceneTitleCard: React.FC<{
  releaseLabel: string;
  titleMain: string;
  titleSub: string;
  patches: PatchItem[];
  chunks: DisplayChunk[];
}> = ({ releaseLabel, titleMain, titleSub, patches, chunks }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const headPop = spring({ frame, fps, config: { damping: 14, stiffness: 220 } });

  return (
    <AbsoluteFill style={{ backgroundColor: OBSIDIAN, overflow: "hidden" }}>
      {/* Subtle architectural paper grid */}
      <AbsoluteFill
        style={{
          backgroundImage:
            "linear-gradient(to right, rgba(250,248,244,0.035) 1px, transparent 1px), linear-gradient(to bottom, rgba(250,248,244,0.035) 1px, transparent 1px)",
          backgroundSize: "72px 72px",
        }}
      />
      <div
        style={{
          position: "absolute",
          top: 0,
          left: 0,
          right: 0,
          height: 6,
          backgroundColor: VERMILION,
        }}
      />

      {/* Top Brand Masthead */}
      <div
        style={{
          position: "absolute",
          top: 52,
          left: 48,
          right: 48,
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
          transform: `translateY(${interpolate(headPop, [0, 1], [-18, 0])}px)`,
          opacity: headPop,
        }}
      >
        <div style={{ display: "flex", alignItems: "center", gap: 18 }}>
          <div
            style={{
              width: 88,
              height: 88,
              borderRadius: 20,
              overflow: "hidden",
              border: "2px solid rgba(250, 248, 244, 0.2)",
              background: OBSIDIAN_SURFACE,
              flexShrink: 0,
            }}
          >
            <Img
              src={staticFile("brand/bioforge_mark_dark.svg")}
              style={{ width: "100%", height: "100%", display: "block" }}
            />
          </div>
          <div style={{ display: "flex", flexDirection: "column", gap: 8 }}>
            <div
              style={{
                fontFamily: MONO_STACK,
                fontSize: 22,
                fontWeight: 800,
                letterSpacing: "0.14em",
                color: IVORY_MUTED,
              }}
            >
              BIOFORGE × HEROCRAFT
            </div>
            <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
              <span
                style={{
                  padding: "7px 18px",
                  borderRadius: 8,
                  background: VERMILION,
                  color: IVORY,
                  fontFamily: FONT_STACK,
                  fontWeight: 900,
                  fontSize: 26,
                }}
              >
                📦 데일리 패치노트
              </span>
            </div>
          </div>
        </div>

        <div
          style={{
            padding: "10px 18px",
            borderRadius: 10,
            background: OBSIDIAN_ELEVATED,
            border: "2px solid rgba(250, 248, 244, 0.2)",
            fontFamily: MONO_STACK,
            fontSize: 22,
            fontWeight: 800,
            color: GOLD,
          }}
        >
          {releaseLabel}
        </div>
      </div>

      {/* Main Editorial Title */}
      <div
        style={{
          position: "absolute",
          top: 205,
          left: 48,
          right: 48,
          display: "flex",
          flexDirection: "column",
          gap: 16,
          opacity: headPop,
          transform: `translateY(${interpolate(headPop, [0, 1], [16, 0])}px)`,
        }}
      >
        <div
          style={{
            fontFamily: FONT_STACK,
            fontWeight: 900,
            fontSize: 76,
            lineHeight: 1.12,
            letterSpacing: "-0.035em",
            color: IVORY,
          }}
        >
          {titleMain}
        </div>
        <div
          style={{
            fontFamily: FONT_STACK,
            fontWeight: 700,
            fontSize: 30,
            lineHeight: 1.35,
            color: IVORY_MUTED,
            paddingLeft: 16,
            borderLeft: `5px solid ${VERMILION}`,
          }}
        >
          {titleSub}
        </div>
      </div>

      {/* 3-Patch Numbered Preview Strip */}
      <div
        style={{
          position: "absolute",
          top: 445,
          left: 48,
          right: 48,
          display: "flex",
          flexDirection: "column",
          gap: 22,
        }}
      >
        {patches.slice(0, 3).map((p, idx) => {
          const cardPop = spring({
            frame: Math.max(0, frame - (8 + idx * 8)),
            fps,
            config: { damping: 14, stiffness: 220 },
          });
          const numText = String(p.num).startsWith("#") ? String(p.num) : `#${p.num}`;
          return (
            <div
              key={idx}
              style={{
                display: "flex",
                alignItems: "center",
                gap: 24,
                padding: "24px 28px",
                minHeight: 230,
                borderRadius: 16,
                background: OBSIDIAN_SURFACE,
                border: "2px solid rgba(250, 248, 244, 0.14)",
                borderLeft: `10px solid ${VERMILION}`,
                boxShadow: "0 16px 36px rgba(0, 0, 0, 0.45)",
                transform: `translateX(${interpolate(cardPop, [0, 1], [-36, 0])}px)`,
                opacity: cardPop,
              }}
            >
              <div
                style={{
                  minWidth: 96,
                  height: 96,
                  borderRadius: 14,
                  background: OBSIDIAN_ELEVATED,
                  border: `2px solid ${VERMILION}`,
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  fontFamily: MONO_STACK,
                  fontWeight: 800,
                  fontSize: 44,
                  color: GOLD,
                  flexShrink: 0,
                }}
              >
                {numText}
              </div>
              <div style={{ display: "flex", flexDirection: "column", gap: 10, flex: 1 }}>
                <div
                  style={{
                    fontFamily: MONO_STACK,
                    fontWeight: 800,
                    fontSize: 22,
                    letterSpacing: "0.08em",
                    color: GOLD,
                  }}
                >
                  {p.tag}
                </div>
                <div
                  style={{
                    fontFamily: FONT_STACK,
                    fontWeight: 900,
                    fontSize: 36,
                    lineHeight: 1.24,
                    color: IVORY,
                  }}
                >
                  {p.headline}
                </div>
                <div
                  style={{
                    fontFamily: FONT_STACK,
                    fontWeight: 600,
                    fontSize: 25,
                    lineHeight: 1.32,
                    color: IVORY_MUTED,
                  }}
                >
                  {p.subline}
                </div>
              </div>
            </div>
          );
        })}
      </div>

      {/* Co-Founders Internal Screening Footer Strip */}
      <div
        style={{
          position: "absolute",
          top: 1260,
          left: 48,
          right: 48,
          display: "flex",
          justifyContent: "space-between",
          alignItems: "center",
          padding: "16px 24px",
          borderRadius: 12,
          background: OBSIDIAN_ELEVATED,
          border: "1.5px solid rgba(250, 248, 244, 0.16)",
        }}
      >
        <span
          style={{
            fontFamily: MONO_STACK,
            fontSize: 21,
            fontWeight: 800,
            color: IVORY_MUTED,
          }}
        >
          CO-FOUNDERS DELIVERY · 07:30 / 19:30 KST
        </span>
        <span
          style={{
            fontFamily: MONO_STACK,
            fontSize: 21,
            fontWeight: 800,
            color: VERMILION,
          }}
        >
          AUTO_UPLOAD=FALSE
        </span>
      </div>

      <KineticCaptions
        chunks={chunks}
        globalStartSec={TITLE_START / FPS}
        globalEndSec={(TITLE_START + TITLE_DUR) / FPS}
        bottom={185}
      />
    </AbsoluteFill>
  );
};

/* ============================================================================
 * SCENES 1-3 (75-285f, 285-495f, 495-705f): FULL-BLEED PATCH SHOWCASE
 * ========================================================================== */
const ScenePatchShowcase: React.FC<{
  patchIndex: number;
  patch: PatchItem;
  releaseLabel: string;
  sceneStartFrame: number;
  sceneDurationFrames: number;
  chunks: DisplayChunk[];
}> = ({ patchIndex, patch, releaseLabel, sceneStartFrame, sceneDurationFrames, chunks }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const enterPop = spring({ frame, fps, config: { damping: 14, stiffness: 220 } });
  const videoZoom = interpolate(frame, [0, sceneDurationFrames], [1.0, 1.05], {
    extrapolateRight: "clamp",
  });
  const patchPadded = String(patchIndex + 1).padStart(2, "0");

  return (
    <AbsoluteFill style={{ backgroundColor: OBSIDIAN, overflow: "hidden" }}>
      {/* Subtle live blurred ambient background */}
      <AbsoluteFill style={{ transform: "scale(1.9)", filter: "blur(30px) brightness(0.32)" }}>
        <LoopingClip
          videoFile={patch.video_file}
          clipStartSec={patch.clip_start_sec}
          clipDurationSec={patch.clip_duration_sec}
        />
      </AbsoluteFill>
      <AbsoluteFill style={{ background: "rgba(14, 16, 22, 0.72)" }} />

      {/* Top Editorial Masthead */}
      <div
        style={{
          position: "absolute",
          top: 48,
          left: 44,
          right: 44,
          display: "flex",
          flexDirection: "column",
          gap: 16,
          opacity: enterPop,
          transform: `translateY(${interpolate(enterPop, [0, 1], [16, 0])}px)`,
          zIndex: 25,
        }}
      >
        <div
          style={{
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
            gap: 12,
          }}
        >
          <div style={{ display: "flex", alignItems: "center", gap: 14 }}>
            <Img
              src={staticFile("brand/bioforge_mark_dark.svg")}
              style={{
                width: 46,
                height: 46,
                borderRadius: 10,
                border: "1.5px solid rgba(250, 248, 244, 0.25)",
              }}
            />
            <div
              style={{
                padding: "9px 22px",
                borderRadius: 10,
                background: VERMILION,
                border: `2px solid ${OBSIDIAN_DEEP}`,
                color: IVORY,
                fontFamily: MONO_STACK,
                fontWeight: 800,
                fontSize: 25,
                letterSpacing: "0.04em",
              }}
            >
              PATCH {patchPadded} // {patch.tag}
            </div>
          </div>
          <div
            style={{
              fontFamily: MONO_STACK,
              fontSize: 21,
              fontWeight: 700,
              color: IVORY_SOFT,
            }}
          >
            {releaseLabel}
          </div>
        </div>

        <div
          style={{
            fontFamily: FONT_STACK,
            fontWeight: 900,
            fontSize: 54,
            lineHeight: 1.18,
            letterSpacing: "-0.03em",
            color: IVORY,
          }}
        >
          {patch.headline}
        </div>
        <div
          style={{
            fontFamily: FONT_STACK,
            fontWeight: 700,
            fontSize: 28,
            lineHeight: 1.32,
            color: IVORY_MUTED,
          }}
        >
          {patch.subline}
        </div>
      </div>

      {/* Full-Width Live Gameplay Stage (1080 x 675) */}
      <div
        style={{
          position: "absolute",
          top: 410,
          left: 0,
          right: 0,
          height: 675,
          overflow: "hidden",
          borderTop: `4px solid ${VERMILION}`,
          borderBottom: `4px solid ${VERMILION}`,
          backgroundColor: OBSIDIAN_DEEP,
          boxShadow: "0 24px 72px rgba(0, 0, 0, 0.8)",
        }}
      >
        <AbsoluteFill style={{ transform: `scale(${videoZoom})`, transformOrigin: "50% 50%" }}>
          <LoopingClip
            videoFile={patch.video_file}
            clipStartSec={patch.clip_start_sec}
            clipDurationSec={patch.clip_duration_sec}
          />
        </AbsoluteFill>

        {/* Flush Top-Left Patch Marker */}
        <div
          style={{
            position: "absolute",
            top: 0,
            left: 0,
            padding: "12px 24px",
            borderBottomRightRadius: 14,
            background: OBSIDIAN,
            borderRight: `3px solid ${VERMILION}`,
            borderBottom: `3px solid ${VERMILION}`,
            fontFamily: MONO_STACK,
            fontWeight: 800,
            fontSize: 22,
            color: GOLD,
            zIndex: 15,
          }}
        >
          ● LIVE CAPTURE · PATCH {patchPadded} / 03
        </div>
      </div>

      {/* Step Tracker & Key Note Strip below video */}
      <div
        style={{
          position: "absolute",
          top: 1125,
          left: 44,
          right: 44,
          display: "flex",
          flexDirection: "column",
          gap: 16,
          opacity: enterPop,
        }}
      >
        <div style={{ display: "flex", gap: 14 }}>
          {[0, 1, 2].map((i) => {
            const active = i === patchIndex;
            const label = `0${i + 1}`;
            return (
              <div
                key={i}
                style={{
                  flex: active ? 2 : 1,
                  padding: "12px 18px",
                  borderRadius: 10,
                  background: active ? OBSIDIAN_ELEVATED : OBSIDIAN_SURFACE,
                  border: active
                    ? `2px solid ${GOLD}`
                    : "1.5px solid rgba(250, 248, 244, 0.14)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "space-between",
                  fontFamily: MONO_STACK,
                  fontWeight: 800,
                  fontSize: 22,
                  color: active ? GOLD : IVORY_SOFT,
                }}
              >
                <span>PATCH {label}</span>
                <span>{active ? "NOW PLAYING" : i < patchIndex ? "DONE" : "NEXT"}</span>
              </div>
            );
          })}
        </div>

        <div
          style={{
            padding: "16px 22px",
            borderRadius: 12,
            background: OBSIDIAN_SURFACE,
            border: "1.5px solid rgba(250, 248, 244, 0.14)",
            borderLeft: `6px solid ${GOLD}`,
            fontFamily: FONT_STACK,
            fontWeight: 700,
            fontSize: 26,
            color: IVORY,
          }}
        >
          {patch.subline}
        </div>
      </div>

      <KineticCaptions
        chunks={chunks}
        globalStartSec={sceneStartFrame / FPS}
        globalEndSec={(sceneStartFrame + sceneDurationFrames) / FPS}
        bottom={180}
      />
    </AbsoluteFill>
  );
};

/* ============================================================================
 * SCENE 4 (705-825f, 23.5-27.5s): 3-SPLIT VERTICAL STACK (120 + 560*3 + 120)
 * ========================================================================== */
const SceneThreeSplitStack: React.FC<{
  releaseLabel: string;
  patches: PatchItem[];
  chunks: DisplayChunk[];
}> = ({ releaseLabel, patches, chunks }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const headerPop = spring({ frame, fps, config: { damping: 16, stiffness: 240 } });

  return (
    <AbsoluteFill style={{ backgroundColor: OBSIDIAN, overflow: "hidden" }}>
      {/* Top Header Bar: exact 120px */}
      <div
        style={{
          position: "absolute",
          top: 0,
          left: 0,
          width: WIDTH,
          height: 120,
          backgroundColor: OBSIDIAN,
          borderBottom: `4px solid ${VERMILION}`,
          padding: "24px 36px 8px",
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
          zIndex: 30,
          opacity: headerPop,
        }}
      >
        <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
          <Img
            src={staticFile("brand/bioforge_mark_dark.svg")}
            style={{
              width: 52,
              height: 52,
              borderRadius: 10,
              border: "1.5px solid rgba(250, 248, 244, 0.25)",
            }}
          />
          <div
            style={{
              fontFamily: FONT_STACK,
              fontWeight: 900,
              fontSize: 40,
              letterSpacing: "-0.03em",
              color: IVORY,
            }}
          >
            한눈에 보는 오늘의 패치 3종
          </div>
        </div>

        <div
          style={{
            padding: "8px 16px",
            borderRadius: 8,
            background: VERMILION,
            color: IVORY,
            fontFamily: MONO_STACK,
            fontWeight: 800,
            fontSize: 21,
          }}
        >
          {releaseLabel.split("·").pop()?.trim() || "v1.2.3"}
        </div>
      </div>

      {/* 3 Equal Stacked Live Video Slots: 3 x 560px = 1680px */}
      {patches.slice(0, 3).map((patch, idx) => {
        const topY = 120 + idx * 560;
        const badgePop = spring({
          frame: Math.max(0, frame - idx * 5),
          fps,
          config: { damping: 15, stiffness: 240 },
        });
        const numText = String(patch.num).startsWith("#") ? String(patch.num) : `#${patch.num}`;

        return (
          <div
            key={idx}
            style={{
              position: "absolute",
              top: topY,
              left: 0,
              width: WIDTH,
              height: 560,
              overflow: "hidden",
              backgroundColor: OBSIDIAN_DEEP,
              borderTop: idx === 0 ? "none" : `4px solid ${OBSIDIAN}`,
              borderBottom: `4px solid ${VERMILION}`,
              borderLeft: `4px solid ${OBSIDIAN}`,
              borderRight: `4px solid ${OBSIDIAN}`,
            }}
          >
            <LoopingClip
              videoFile={patch.video_file}
              clipStartSec={patch.clip_start_sec}
              clipDurationSec={patch.clip_duration_sec}
            />

            {/* Crisp Top Scrim for Label Legibility */}
            <div
              style={{
                position: "absolute",
                top: 0,
                left: 0,
                right: 0,
                height: 112,
                background:
                  "linear-gradient(180deg, rgba(14,16,22,0.82) 0%, rgba(14,16,22,0) 100%)",
                pointerEvents: "none",
              }}
            />

            {/* Top-Left Patch Tag + Headline */}
            <div
              style={{
                position: "absolute",
                top: 14,
                left: 16,
                right: 16,
                display: "flex",
                alignItems: "center",
                gap: 14,
                opacity: badgePop,
                transform: `translateX(${interpolate(badgePop, [0, 1], [-20, 0])}px)`,
              }}
            >
              <div
                style={{
                  padding: "8px 16px",
                  borderRadius: 8,
                  background: VERMILION,
                  border: `2px solid ${OBSIDIAN}`,
                  color: IVORY,
                  fontFamily: MONO_STACK,
                  fontWeight: 800,
                  fontSize: 23,
                  flexShrink: 0,
                }}
              >
                PATCH {numText}
              </div>
              <div
                style={{
                  padding: "8px 18px",
                  borderRadius: 8,
                  background: "rgba(14, 16, 22, 0.90)",
                  border: "1.5px solid rgba(250, 248, 244, 0.24)",
                  display: "flex",
                  alignItems: "center",
                  gap: 12,
                  maxWidth: 850,
                }}
              >
                <span
                  style={{
                    fontFamily: MONO_STACK,
                    fontWeight: 800,
                    fontSize: 20,
                    color: GOLD,
                    flexShrink: 0,
                  }}
                >
                  {patch.tag}
                </span>
                <span
                  style={{
                    fontFamily: FONT_STACK,
                    fontWeight: 800,
                    fontSize: 25,
                    color: IVORY,
                    whiteSpace: "nowrap",
                    overflow: "hidden",
                    textOverflow: "ellipsis",
                  }}
                >
                  {patch.headline}
                </span>
              </div>
            </div>
          </div>
        );
      })}

      {/* Bottom CTA Bar: exact 120px (top: 1800..1920) */}
      <div
        style={{
          position: "absolute",
          top: 1800,
          left: 0,
          width: WIDTH,
          height: 120,
          backgroundColor: OBSIDIAN,
          borderTop: `4px solid ${VERMILION}`,
          padding: "0 36px",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          gap: 16,
          zIndex: 30,
        }}
      >
        <span
          style={{
            padding: "8px 18px",
            borderRadius: 8,
            background: VERMILION,
            color: IVORY,
            fontFamily: FONT_STACK,
            fontWeight: 900,
            fontSize: 26,
          }}
        >
          시사·선정실
        </span>
        <span
          style={{
            fontFamily: MONO_STACK,
            fontWeight: 800,
            fontSize: 27,
            color: GOLD,
          }}
        >
          /studio/review/
        </span>
        <span
          style={{
            fontFamily: MONO_STACK,
            fontWeight: 800,
            fontSize: 25,
            color: IVORY_MUTED,
          }}
        >
          · auto_upload=false
        </span>
      </div>

      <KineticCaptions
        chunks={chunks}
        globalStartSec={SPLIT_START / FPS}
        globalEndSec={(SPLIT_START + SPLIT_DUR) / FPS}
        bottom={138}
      />
    </AbsoluteFill>
  );
};

/* ============================================================================
 * MASTER COMPOSITION: PatchNoteReel3Split (1080x1920, 30fps, 825f = 27.5s)
 * ========================================================================== */
export const PatchNoteReel3Split: React.FC<PatchNoteReelProps> = (incomingProps) => {
  const releaseLabel = incomingProps.release_label ?? defaultPatchNoteProps.release_label;
  const titleMain = incomingProps.title_main ?? defaultPatchNoteProps.title_main;
  const titleSub = incomingProps.title_sub ?? defaultPatchNoteProps.title_sub;
  const patches = (incomingProps.patches ?? defaultPatchNoteProps.patches) as PatchItem[];
  const rawCaptions = (incomingProps.captions ??
    defaultPatchNoteProps.captions) as WordBoundaryCaption[];

  const chunks = useMemo(() => groupCaptions(rawCaptions), [rawCaptions]);

  const p1 = patches[0];
  const p2 = patches[1] ?? patches[0];
  const p3 = patches[2] ?? patches[0];

  return (
    <AbsoluteFill style={{ backgroundColor: OBSIDIAN, width: WIDTH, height: HEIGHT }}>
      <FontStyle />

      <Sequence from={TITLE_START} durationInFrames={TITLE_DUR}>
        <SceneTitleCard
          releaseLabel={releaseLabel}
          titleMain={titleMain}
          titleSub={titleSub}
          patches={patches}
          chunks={chunks}
        />
      </Sequence>

      <Sequence from={P1_START} durationInFrames={P1_DUR}>
        <ScenePatchShowcase
          patchIndex={0}
          patch={p1}
          releaseLabel={releaseLabel}
          sceneStartFrame={P1_START}
          sceneDurationFrames={P1_DUR}
          chunks={chunks}
        />
      </Sequence>

      <Sequence from={P2_START} durationInFrames={P2_DUR}>
        <ScenePatchShowcase
          patchIndex={1}
          patch={p2}
          releaseLabel={releaseLabel}
          sceneStartFrame={P2_START}
          sceneDurationFrames={P2_DUR}
          chunks={chunks}
        />
      </Sequence>

      <Sequence from={P3_START} durationInFrames={P3_DUR}>
        <ScenePatchShowcase
          patchIndex={2}
          patch={p3}
          releaseLabel={releaseLabel}
          sceneStartFrame={P3_START}
          sceneDurationFrames={P3_DUR}
          chunks={chunks}
        />
      </Sequence>

      <Sequence from={SPLIT_START} durationInFrames={SPLIT_DUR}>
        <SceneThreeSplitStack releaseLabel={releaseLabel} patches={patches} chunks={chunks} />
      </Sequence>

      <TopProgressBar totalFrames={PATCHNOTE_TOTAL_FRAMES} />
    </AbsoluteFill>
  );
};
