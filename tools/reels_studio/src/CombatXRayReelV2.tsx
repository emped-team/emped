import React from "react";
import {
  AbsoluteFill,
  Audio,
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
import timeline from "./timeline.json";

type WordItem = { text: string; highlight: boolean };
type CaptionChunk = { words: WordItem[]; startMs: number; endMs: number };
type SceneData = {
  id: string;
  audioFile: string;
  speechSec: number;
  durationSec: number;
  durationInFrames: number;
  startFrame: number;
  endFrame: number;
  captions: CaptionChunk[];
};

const FONT_STACK =
  "'Pretendard', 'Noto Sans KR', 'Malgun Gothic', -apple-system, sans-serif";
const MONO_STACK = "'JetBrains Mono', 'Consolas', monospace";

const FontStyle: React.FC = () => (
  <style>{`
    @import url('https://cdn.jsdelivr.net/gh/orioncactus/pretendard/dist/web/static/pretendard.css');
    @import url('https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@600;800&display=swap');
    * { box-sizing: border-box; }
  `}</style>
);

const KineticCaptions: React.FC<{ captions: CaptionChunk[]; bottom?: number }> = ({
  captions,
  bottom = 250,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const nowMs = (frame / fps) * 1000;

  let activeIdx = captions.findIndex(
    (c, idx) =>
      nowMs >= c.startMs - 40 &&
      (nowMs <= c.endMs + 140 || (idx === captions.length - 1 && nowMs >= c.startMs))
  );
  if (activeIdx === -1 && nowMs < (captions[0]?.startMs ?? 0)) {
    activeIdx = 0;
  }
  if (activeIdx === -1) return null;

  const cap = captions[activeIdx];
  const localFrame = Math.max(0, Math.round(((nowMs - cap.startMs) / 1000) * fps));
  const pop = spring({
    frame: localFrame,
    fps,
    config: { damping: 13, stiffness: 280, mass: 0.55 },
  });
  const scale = interpolate(pop, [0, 1], [0.82, 1]);
  const translateY = interpolate(pop, [0, 1], [22, 0]);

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
        zIndex: 40,
      }}
    >
      <div
        style={{
          display: "flex",
          flexWrap: "wrap",
          justifyContent: "center",
          gap: "12px 18px",
          transform: `scale(${scale}) translateY(${translateY}px)`,
          padding: "16px 30px",
          borderRadius: 24,
          background: "rgba(8, 10, 18, 0.78)",
          backdropFilter: "blur(10px)",
          border: "2px solid rgba(255,255,255,0.16)",
          boxShadow: "0 18px 50px rgba(0,0,0,0.7)",
        }}
      >
        {cap.words.map((w, i) => (
          <span
            key={`${activeIdx}-${i}`}
            style={{
              fontFamily: FONT_STACK,
              fontWeight: 900,
              fontSize: 70,
              lineHeight: 1.12,
              letterSpacing: "-0.03em",
              color: w.highlight ? "#FFE600" : "#FFFFFF",
              textShadow: w.highlight
                ? "0 5px 0 #000, 0 0 28px rgba(255,230,0,0.55)"
                : "0 5px 0 #000, 0 10px 24px rgba(0,0,0,0.9)",
              WebkitTextStroke: "2.5px #05070d",
              display: "inline-block",
              transform: w.highlight ? "scale(1.07) rotate(-1deg)" : "none",
            }}
          >
            {w.text}
          </span>
        ))}
      </div>
    </div>
  );
};

const TopProgressBar: React.FC<{ totalFrames: number }> = ({ totalFrames }) => {
  const frame = useCurrentFrame();
  const pct = Math.min(100, (frame / totalFrames) * 100);
  return (
    <div
      style={{
        position: "absolute",
        top: 52,
        left: 36,
        right: 36,
        height: 7,
        borderRadius: 99,
        background: "rgba(255,255,255,0.2)",
        overflow: "hidden",
        zIndex: 60,
      }}
    >
      <div
        style={{
          width: `${pct}%`,
          height: "100%",
          borderRadius: 99,
          background: "linear-gradient(90deg, #FF3B5C 0%, #FFE600 55%, #00F0FF 100%)",
          boxShadow: "0 0 16px rgba(255,230,0,0.85)",
        }}
      />
    </div>
  );
};

/* ============================================================================
 * SCENE 1: FULL-WIDTH BOTH-FIGHTERS HOOK + IMPACT SLOW-MO + SHAKE + TARGETS
 * ========================================================================== */
const SceneHook: React.FC<{ durationInFrames: number; captions: CaptionChunk[] }> = ({
  captions,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const hitFrame = 30;
  const hitElapsed = Math.max(0, frame - hitFrame);
  const impactSpring = spring({
    frame: hitElapsed,
    fps,
    config: { damping: 11, stiffness: 220, mass: 0.7 },
  });

  // Subtle punch-in (keep BOTH left attacker & right victim 100% inside 1080px!)
  const zoom =
    frame < hitFrame
      ? interpolate(frame, [0, hitFrame], [1.0, 1.04], { extrapolateRight: "clamp" })
      : interpolate(impactSpring, [0, 1], [1.04, 1.1]);

  const shakeAmt = frame >= hitFrame && frame < hitFrame + 12 ? (12 - (frame - hitFrame)) * 1.5 : 0;
  const shakeX = Math.sin(frame * 2.9) * shakeAmt;
  const shakeY = Math.cos(frame * 3.7) * shakeAmt;

  const flashOpacity =
    frame >= hitFrame && frame < hitFrame + 6
      ? interpolate(frame, [hitFrame, hitFrame + 6], [0.75, 0], { extrapolateRight: "clamp" })
      : 0;

  const badgePop = spring({ frame, fps, config: { damping: 14, stiffness: 240 } });
  const calloutPop = spring({
    frame: Math.max(0, frame - hitFrame - 2),
    fps,
    config: { damping: 12, stiffness: 250 },
  });

  return (
    <AbsoluteFill style={{ backgroundColor: "#060810", overflow: "hidden" }}>
      {/* Ambient live blurred gameplay background filling top & bottom */}
      <AbsoluteFill style={{ transform: "scale(2.3)", filter: "blur(30px) brightness(0.45) saturate(1.3)" }}>
        <Loop durationInFrames={90}>
          <OffthreadVideo
            src={staticFile("media/studio_before_3s.mp4")}
            style={{ width: "100%", height: "100%", objectFit: "cover" }}
            muted
          />
        </Loop>
      </AbsoluteFill>

      {/* Top Headline Area */}
      <div
        style={{
          position: "absolute",
          top: 125,
          left: 0,
          right: 0,
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          gap: 18,
          transform: `scale(${interpolate(badgePop, [0, 1], [0.75, 1])})`,
          zIndex: 25,
        }}
      >
        <div
          style={{
            padding: "12px 30px",
            borderRadius: 999,
            background: "rgba(255, 45, 85, 0.94)",
            color: "#fff",
            fontFamily: FONT_STACK,
            fontWeight: 900,
            fontSize: 36,
            boxShadow: "0 10px 35px rgba(255,45,85,0.6)",
            border: "2px solid rgba(255,255,255,0.4)",
          }}
        >
          🚨 3D 게임 만들다 터진 버그
        </div>
        <div
          style={{
            fontFamily: FONT_STACK,
            fontWeight: 900,
            fontSize: 80,
            color: "#FFFFFF",
            letterSpacing: "-0.04em",
            textShadow: "0 6px 28px rgba(0,0,0,0.9)",
          }}
        >
          허공인데 <span style={{ color: "#FFE600" }}>왜 맞아?!</span>
        </div>
      </div>

      {/* Main 16:9 Full-Width Gameplay Stage (1080 x 660 — BOTH fighters 100% visible!) */}
      <div
        style={{
          position: "absolute",
          top: 470,
          left: 0,
          right: 0,
          height: 660,
          overflow: "hidden",
          borderTop: "4px solid #FF2D55",
          borderBottom: "4px solid #FF2D55",
          boxShadow: "0 24px 90px rgba(0,0,0,0.9), 0 0 40px rgba(255,45,85,0.35)",
          backgroundColor: "#0a0d18",
          transform: `translate(${shakeX}px, ${shakeY}px)`,
        }}
      >
        <AbsoluteFill style={{ transform: `scale(${zoom})`, transformOrigin: "54% 52%" }}>
          <Sequence from={0} durationInFrames={hitFrame}>
            <OffthreadVideo
              src={staticFile("media/studio_before_3s.mp4")}
              playbackRate={1.15}
              style={{ width: "100%", height: "100%", objectFit: "cover" }}
              muted
            />
          </Sequence>
          <Sequence from={hitFrame}>
            <OffthreadVideo
              src={staticFile("media/studio_before_3s.mp4")}
              startFrom={34}
              playbackRate={0.18}
              style={{ width: "100%", height: "100%", objectFit: "cover" }}
              muted
            />
          </Sequence>
        </AbsoluteFill>

        {/* Flush top-left corner matte completely masking burned-in clip label */}
        <div
          style={{
            position: "absolute",
            top: 0,
            left: 0,
            padding: "14px 26px 12px 20px",
            borderBottomRightRadius: 18,
            background: "#060912",
            borderRight: "2.5px solid rgba(255,45,85,0.75)",
            borderBottom: "2.5px solid rgba(255,45,85,0.75)",
            fontFamily: MONO_STACK,
            fontSize: 24,
            fontWeight: 800,
            color: "#FF5C7A",
            zIndex: 15,
          }}
        >
          ● LIVE 60FPS · REAL BUG
        </div>

        {/* Exact SVG Callout pointing right at left attacker foot (x=280) & right victim spark (x=895) */}
        {frame >= hitFrame && (
          <svg
            width="1080"
            height="660"
            viewBox="0 0 1080 660"
            style={{ position: "absolute", inset: 0, zIndex: 20, opacity: calloutPop }}
          >
            {/* Attacker foot */}
            <circle
              cx="290"
              cy="355"
              r={interpolate(calloutPop, [0, 1], [95, 54])}
              fill="rgba(0, 240, 255, 0.14)"
              stroke="#00F0FF"
              strokeWidth="7"
            />
            {/* Victim ghost hit */}
            <circle
              cx="885"
              cy="280"
              r={interpolate(calloutPop, [0, 1], [115, 72])}
              fill="rgba(255, 45, 85, 0.22)"
              stroke="#FF2D55"
              strokeWidth="8"
            />
            {/* Dashed air gap line */}
            <line
              x1="348"
              y1="348"
              x2={interpolate(calloutPop, [0, 1], [348, 810])}
              y2="290"
              stroke="#FFE600"
              strokeWidth="7"
              strokeDasharray="16 11"
            />
            {/* Floating Gap Pill */}
            <g transform={`translate(580, 240) scale(${calloutPop})`}>
              <rect
                x="-170"
                y="-44"
                width="340"
                height="82"
                rx="16"
                fill="#FF2D55"
                stroke="#FFE600"
                strokeWidth="4"
              />
              <text
                x="0"
                y="12"
                textAnchor="middle"
                fill="#FFFFFF"
                fontFamily={FONT_STACK}
                fontWeight="900"
                fontSize="40"
              >
                허공 2.24m ?!
              </text>
            </g>
          </svg>
        )}
      </div>

      {/* Bottom Telemetry Strip right below stage */}
      <div
        style={{
          position: "absolute",
          top: 1165,
          left: 48,
          right: 48,
          display: "flex",
          justifyContent: "center",
          gap: 20,
          opacity: calloutPop,
        }}
      >
        <div
          style={{
            padding: "14px 28px",
            borderRadius: 16,
            background: "rgba(12, 16, 30, 0.9)",
            border: "2px solid rgba(0,240,255,0.45)",
            fontFamily: FONT_STACK,
            fontWeight: 800,
            fontSize: 32,
            color: "#00F0FF",
          }}
        >
          발끝: 여기 (0.71m)
        </div>
        <div
          style={{
            padding: "14px 28px",
            borderRadius: 16,
            background: "rgba(12, 16, 30, 0.9)",
            border: "2px solid rgba(255,45,85,0.55)",
            fontFamily: FONT_STACK,
            fontWeight: 800,
            fontSize: 32,
            color: "#FF5C7A",
          }}
        >
          피격: 저 멀리 (3.28m)
        </div>
      </div>

      {flashOpacity > 0 && (
        <AbsoluteFill style={{ backgroundColor: "#fff", opacity: flashOpacity, zIndex: 50 }} />
      )}

      <KineticCaptions captions={captions} bottom={240} />
    </AbsoluteFill>
  );
};

/* ============================================================================
 * SCENE 2: UNCROPPED FULL-WIDTH LASER X-RAY WIPE (ZERO TEXT OVERLAP!)
 * ========================================================================== */
const SceneXRay: React.FC<{ durationInFrames: number; captions: CaptionChunk[] }> = ({
  durationInFrames,
  captions,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const cutFrame = Math.floor(durationInFrames * 0.5);
  const isBlade = frame >= cutFrame;
  const localF = isBlade ? frame - cutFrame : frame;

  const wipePct = interpolate(localF, [0, 24], [0, 100], { extrapolateRight: "clamp" });
  const zoom = interpolate(localF, [0, 80], [1.0, 1.07], { extrapolateRight: "clamp" });

  const cutFlash =
    frame >= cutFrame && frame < cutFrame + 5
      ? interpolate(frame, [cutFrame, cutFrame + 5], [0.85, 0], { extrapolateRight: "clamp" })
      : 0;

  const legendPop = spring({
    frame: Math.max(0, frame - 10),
    fps,
    config: { damping: 14, stiffness: 210 },
  });

  return (
    <AbsoluteFill style={{ backgroundColor: "#070913", overflow: "hidden" }}>
      {/* Live dark moving background */}
      <AbsoluteFill style={{ filter: "blur(22px) brightness(0.32)", transform: "scale(1.8)" }}>
        <Loop durationInFrames={90}>
          <OffthreadVideo
            src={staticFile("media/v4_hero_gameplay_3s.mp4")}
            style={{ width: "100%", height: "100%", objectFit: "cover" }}
            muted
          />
        </Loop>
      </AbsoluteFill>

      {/* Top Tag */}
      <div
        style={{
          position: "absolute",
          top: 118,
          left: 0,
          right: 0,
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          gap: 12,
          zIndex: 25,
        }}
      >
        <div
          style={{
            fontFamily: MONO_STACK,
            fontWeight: 800,
            fontSize: 28,
            color: "#00F0FF",
            letterSpacing: "0.14em",
          }}
        >
          {isBlade ? "LIVE X-RAY · SWORD HITBOX" : "LIVE X-RAY · GHOST KICK"}
        </div>
        <div
          style={{
            fontFamily: FONT_STACK,
            fontWeight: 900,
            fontSize: 70,
            color: "#FFFFFF",
            letterSpacing: "-0.03em",
            textShadow: "0 6px 28px rgba(0,0,0,0.9)",
          }}
        >
          AI 전용 <span style={{ color: "#00F0FF" }}>히트박스 투시경</span>
        </div>
      </div>

      {/* Clean Telemetry Bar ABOVE the X-Ray (zero overlap with image!) */}
      <div
        style={{
          position: "absolute",
          top: 345,
          left: 36,
          right: 36,
          display: "flex",
          justifyContent: "space-between",
          alignItems: "center",
          padding: "16px 26px",
          borderRadius: "20px 20px 0 0",
          background: "#0B1120",
          border: "2.5px solid #00F0FF",
          borderBottom: "none",
          zIndex: 20,
        }}
      >
        <span style={{ fontFamily: MONO_STACK, fontSize: 28, fontWeight: 800, color: "#00F0FF" }}>
          {isBlade ? "⚔️ 대검 1타 X-RAY" : "🦶 공중 킥 X-RAY"}
        </span>
        <span style={{ fontFamily: MONO_STACK, fontSize: 28, fontWeight: 800, color: "#FF5C7A" }}>
          {isBlade ? "칼끝 2.06m vs 판정 1.84m ❌" : "발끝 0.71m vs 판정 3.28m ❌"}
        </span>
      </div>

      {/* Full-Width 16:9 Uncropped X-Ray Stage (1080 wide x 635 tall, top/bottom tiny Godot logs masked!) */}
      <div
        style={{
          position: "absolute",
          top: 418,
          left: 36,
          right: 36,
          height: 615,
          overflow: "hidden",
          borderRadius: "0 0 22px 22px",
          border: "2.5px solid #00F0FF",
          boxShadow: "0 24px 80px rgba(0,0,0,0.9)",
          backgroundColor: "#090d1a",
        }}
      >
        {/* Underlying live video before scan */}
        <Loop durationInFrames={90}>
          <OffthreadVideo
            src={staticFile("media/studio_before_3s.mp4")}
            style={{
              position: "absolute",
              inset: 0,
              width: "100%",
              height: "100%",
              objectFit: "cover",
              filter: "grayscale(0.75) brightness(0.5)",
            }}
            muted
          />
        </Loop>

        {/* Full-Width Revealed X-Ray Image (objectFit contain + vertical scale to clip top/bottom baked debug text!) */}
        <div
          style={{
            position: "absolute",
            inset: 0,
            clipPath: `inset(0 ${100 - wipePct}% 0 0)`,
          }}
        >
          <Img
            src={staticFile(isBlade ? "media/xray_blade.png" : "media/xray_kick.png")}
            style={{
              width: "100%",
              height: "120%",
              marginTop: "-8.2%",
              objectFit: "cover",
              objectPosition: isBlade ? "40% 50%" : "45% 50%",
              transform: `scale(${zoom})`,
            }}
          />
        </div>

        {/* Clean top & bottom micro-bezels hiding sliced Godot debug text edges */}
        <div
          style={{
            position: "absolute",
            top: 0,
            left: 0,
            right: 0,
            height: 22,
            background: "linear-gradient(180deg, #0B1120 65%, rgba(11,17,32,0) 100%)",
            zIndex: 12,
          }}
        />
        <div
          style={{
            position: "absolute",
            bottom: 0,
            left: 0,
            right: 0,
            height: 22,
            background: "linear-gradient(0deg, #0B1120 65%, rgba(11,17,32,0) 100%)",
            zIndex: 12,
          }}
        />

        {/* Glowing Vertical Laser Scan Beam */}
        {wipePct > 0 && wipePct < 99 && (
          <div
            style={{
              position: "absolute",
              top: 0,
              bottom: 0,
              left: `${wipePct}%`,
              width: 10,
              background: "#00F0FF",
              boxShadow: "0 0 36px 12px rgba(0,240,255,0.95)",
              zIndex: 15,
            }}
          />
        )}
      </div>

      {/* Clean Color Key Chips right below X-Ray */}
      <div
        style={{
          position: "absolute",
          top: 1085,
          left: 36,
          right: 36,
          display: "flex",
          justifyContent: "center",
          gap: 16,
          opacity: legendPop,
          transform: `translateY(${interpolate(legendPop, [0, 1], [24, 0])}px)`,
        }}
      >
        {[
          { dot: "#FF2D55", text: "빨강 = 실제 판정" },
          { dot: "#22FF88", text: "초록 = 손발/칼끝" },
          { dot: "#FFE600", text: "노랑 = 최대 리치" },
        ].map((item, i) => (
          <div
            key={i}
            style={{
              display: "flex",
              alignItems: "center",
              gap: 10,
              padding: "14px 22px",
              borderRadius: 16,
              background: "rgba(15, 20, 36, 0.92)",
              border: "2px solid rgba(255,255,255,0.18)",
              fontFamily: FONT_STACK,
              fontWeight: 800,
              fontSize: 30,
              color: "#F8FAFC",
            }}
          >
            <span
              style={{
                width: 18,
                height: 18,
                borderRadius: 99,
                background: item.dot,
                boxShadow: `0 0 12px ${item.dot}`,
              }}
            />
            {item.text}
          </div>
        ))}
      </div>

      {cutFlash > 0 && (
        <AbsoluteFill style={{ backgroundColor: "#00F0FF", opacity: cutFlash, zIndex: 50 }} />
      )}

      <KineticCaptions captions={captions} bottom={245} />
    </AbsoluteFill>
  );
};

/* ============================================================================
 * SCENE 3: q_deep_runner STYLE LIVE MACOS TERMINAL TYPING + 99 MOVES SCAN
 * ========================================================================== */
const SceneTerminal: React.FC<{ durationInFrames: number; captions: CaptionChunk[] }> = ({
  captions,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const winPop = spring({ frame, fps, config: { damping: 14, stiffness: 200 } });
  const cmd = "godot --headless -s tools/combat_xray_audit.gd";
  const typedLen = Math.min(cmd.length, Math.floor(frame * 1.9));
  const typedCmd = cmd.slice(0, typedLen);

  const scanStart = 22;
  const scannedCount = Math.min(
    99,
    Math.max(
      0,
      Math.floor(
        interpolate(frame, [scanStart, scanStart + 40], [0, 99], {
          extrapolateLeft: "clamp",
          extrapolateRight: "clamp",
        })
      )
    )
  );
  const progressPct = (scannedCount / 99) * 100;

  const rows = [
    { at: 32, tag: "FAIL #1", move: "agile / Z+C kick", stat: "gap +2.24m (GHOST!)", bad: true },
    { at: 44, tag: "FAIL #2", move: "heavy / blade_X", stat: "miss -0.22m (SHORT)", bad: true },
    { at: 56, tag: "FAIL #3", move: "gloves / X_hold", stat: "hand vs kick MISMATCH", bad: true },
    { at: 68, tag: "X-RAY", move: "auto-capture 2 frames", stat: "LLM TOKENS: 0 (₩0)", bad: false },
  ];

  const stampPop = spring({
    frame: Math.max(0, frame - 74),
    fps,
    config: { damping: 11, stiffness: 260 },
  });

  return (
    <AbsoluteFill style={{ backgroundColor: "#060913", overflow: "hidden" }}>
      <AbsoluteFill style={{ opacity: 0.34, filter: "blur(5px) saturate(1.2)", transform: "scale(1.15)" }}>
        <Loop durationInFrames={90}>
          <OffthreadVideo
            src={staticFile("media/v4_hero_gameplay_3s.mp4")}
            style={{ width: "100%", height: "100%", objectFit: "cover" }}
            muted
          />
        </Loop>
      </AbsoluteFill>
      <AbsoluteFill
        style={{
          background: "radial-gradient(circle at 50% 40%, rgba(0,240,255,0.12), rgba(5,7,14,0.92) 72%)",
        }}
      />

      <div
        style={{
          position: "absolute",
          top: 120,
          left: 0,
          right: 0,
          textAlign: "center",
          zIndex: 20,
        }}
      >
        <div style={{ fontFamily: MONO_STACK, fontSize: 30, fontWeight: 800, color: "#22FF88" }}>
          ZERO-TOKEN AUTO PIPELINE
        </div>
        <div
          style={{
            fontFamily: FONT_STACK,
            fontSize: 68,
            fontWeight: 900,
            color: "#fff",
            letterSpacing: "-0.03em",
            marginTop: 8,
          }}
        >
          99기술 <span style={{ color: "#FFE600" }}>0원</span> 자동 스캔 ⚡
        </div>
      </div>

      <div
        style={{
          position: "absolute",
          top: 320,
          left: 52,
          right: 52,
          borderRadius: 28,
          background: "rgba(11, 16, 28, 0.94)",
          border: "2.5px solid rgba(0, 240, 255, 0.45)",
          boxShadow: "0 30px 90px rgba(0,0,0,0.85), 0 0 40px rgba(0,240,255,0.18)",
          overflow: "hidden",
          transform: `scale(${interpolate(winPop, [0, 1], [0.88, 1])}) translateY(${interpolate(winPop, [0, 1], [40, 0])}px)`,
        }}
      >
        <div
          style={{
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
            padding: "20px 28px",
            background: "rgba(255,255,255,0.06)",
            borderBottom: "1px solid rgba(255,255,255,0.1)",
          }}
        >
          <div style={{ display: "flex", gap: 12 }}>
            <span style={{ width: 18, height: 18, borderRadius: 99, background: "#FF5F56" }} />
            <span style={{ width: 18, height: 18, borderRadius: 99, background: "#FFBD2E" }} />
            <span style={{ width: 18, height: 18, borderRadius: 99, background: "#27C93F" }} />
          </div>
          <div style={{ fontFamily: MONO_STACK, fontSize: 24, color: "#94A3B8", fontWeight: 600 }}>
            bioforge — combat-xray-skill
          </div>
          <div style={{ width: 60 }} />
        </div>

        <div style={{ padding: "32px 32px 38px", display: "flex", flexDirection: "column", gap: 22 }}>
          <div style={{ fontFamily: MONO_STACK, fontSize: 28, fontWeight: 800, color: "#00F0FF", lineHeight: 1.4 }}>
            <span style={{ color: "#22FF88" }}>$ </span>
            {typedCmd}
            <span style={{ opacity: Math.floor(frame / 6) % 2 === 0 ? 1 : 0, color: "#FFE600" }}>█</span>
          </div>

          {frame >= scanStart && (
            <div style={{ display: "flex", flexDirection: "column", gap: 12 }}>
              <div
                style={{
                  display: "flex",
                  justifyContent: "space-between",
                  fontFamily: MONO_STACK,
                  fontSize: 28,
                  fontWeight: 800,
                }}
              >
                <span style={{ color: "#E2E8F0" }}>SWEEPING MOVES...</span>
                <span style={{ color: "#FFE600" }}>
                  {scannedCount} / 99 ({Math.round(progressPct)}%)
                </span>
              </div>
              <div
                style={{
                  height: 22,
                  borderRadius: 99,
                  background: "rgba(255,255,255,0.1)",
                  overflow: "hidden",
                }}
              >
                <div
                  style={{
                    width: `${progressPct}%`,
                    height: "100%",
                    borderRadius: 99,
                    background: "linear-gradient(90deg, #00F0FF, #22FF88)",
                    boxShadow: "0 0 24px rgba(34,255,136,0.8)",
                  }}
                />
              </div>
            </div>
          )}

          <div style={{ display: "flex", flexDirection: "column", gap: 16, marginTop: 8 }}>
            {rows.map((r, idx) => {
              if (frame < r.at) return null;
              const p = spring({ frame: frame - r.at, fps, config: { damping: 14, stiffness: 260 } });
              return (
                <div
                  key={idx}
                  style={{
                    display: "flex",
                    alignItems: "center",
                    justifyContent: "space-between",
                    padding: "18px 22px",
                    borderRadius: 16,
                    background: r.bad ? "rgba(255, 45, 85, 0.16)" : "rgba(34, 255, 136, 0.16)",
                    border: `2px solid ${r.bad ? "#FF2D55" : "#22FF88"}`,
                    transform: `translateX(${interpolate(p, [0, 1], [-40, 0])}px)`,
                    opacity: p,
                  }}
                >
                  <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
                    <span
                      style={{
                        padding: "6px 14px",
                        borderRadius: 8,
                        background: r.bad ? "#FF2D55" : "#22FF88",
                        color: r.bad ? "#fff" : "#051018",
                        fontFamily: MONO_STACK,
                        fontWeight: 800,
                        fontSize: 24,
                      }}
                    >
                      {r.tag}
                    </span>
                    <span style={{ fontFamily: MONO_STACK, fontSize: 28, fontWeight: 800, color: "#fff" }}>
                      {r.move}
                    </span>
                  </div>
                  <span
                    style={{
                      fontFamily: MONO_STACK,
                      fontSize: 26,
                      fontWeight: 800,
                      color: r.bad ? "#FFE600" : "#22FF88",
                    }}
                  >
                    {r.stat}
                  </span>
                </div>
              );
            })}
          </div>
        </div>
      </div>

      {frame >= 74 && (
        <div
          style={{
            position: "absolute",
            top: 1210,
            left: 0,
            right: 0,
            display: "flex",
            justifyContent: "center",
            transform: `scale(${stampPop}) rotate(-2deg)`,
          }}
        >
          <div
            style={{
              padding: "18px 42px",
              borderRadius: 20,
              background: "linear-gradient(135deg, #FFE600, #FF9500)",
              color: "#090D16",
              fontFamily: FONT_STACK,
              fontWeight: 900,
              fontSize: 44,
              boxShadow: "0 14px 45px rgba(255,230,0,0.45)",
            }}
          >
            💰 LLM 비용 0원 · 불량만 자동 촬영!
          </div>
        </div>
      )}

      <KineticCaptions captions={captions} bottom={245} />
    </AbsoluteFill>
  );
};

/* ============================================================================
 * SCENE 4: FULL-WIDTH DUAL 16:9 STACKED BEFORE vs AFTER (ZERO CROPPED FIGHTERS!)
 * ========================================================================== */
const SceneCompare: React.FC<{ durationInFrames: number; captions: CaptionChunk[] }> = ({
  durationInFrames,
  captions,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const splitSpring = spring({ frame, fps, config: { damping: 14, stiffness: 200 } });
  const gapVal = interpolate(frame, [10, 55], [2.24, 0.0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  return (
    <AbsoluteFill style={{ backgroundColor: "#05070e", overflow: "hidden" }}>
      {/* Subtle blurred ambient background */}
      <AbsoluteFill style={{ filter: "blur(26px) brightness(0.32)", transform: "scale(2.0)" }}>
        <Loop durationInFrames={90}>
          <OffthreadVideo
            src={staticFile("media/studio_after_3s.mp4")}
            style={{ width: "100%", height: "100%", objectFit: "cover" }}
            muted
          />
        </Loop>
      </AbsoluteFill>

      {/* Top Title */}
      <div
        style={{
          position: "absolute",
          top: 96,
          left: 0,
          right: 0,
          textAlign: "center",
          fontFamily: FONT_STACK,
          fontWeight: 900,
          fontSize: 56,
          color: "#fff",
          letterSpacing: "-0.03em",
          textShadow: "0 4px 20px rgba(0,0,0,0.9)",
          zIndex: 25,
        }}
      >
        실제 전투 <span style={{ color: "#FF5C7A" }}>BEFORE</span> vs{" "}
        <span style={{ color: "#22FF88" }}>AFTER</span>
      </div>

      {/* TOP 16:9 STAGE: BEFORE (1080 x 608 — BOTH fighters 100% visible!) */}
      <div
        style={{
          position: "absolute",
          top: 195,
          left: 0,
          right: 0,
          height: 608,
          overflow: "hidden",
          borderTop: "4px solid #FF2D55",
          borderBottom: "4px solid #FF2D55",
        }}
      >
        <Loop durationInFrames={90}>
          <OffthreadVideo
            src={staticFile("media/studio_before_3s.mp4")}
            playbackRate={1.0}
            style={{
              width: "100%",
              height: "100%",
              objectFit: "cover",
              filter: "saturate(0.75) contrast(1.06)",
              transform: `scale(${interpolate(frame, [0, durationInFrames], [1.0, 1.05])})`,
            }}
            muted
          />
        </Loop>
        <AbsoluteFill style={{ background: "rgba(255, 20, 60, 0.12)" }} />
        {/* Completely covers top-left burned-in clip badge */}
        <div
          style={{
            position: "absolute",
            top: 10,
            left: 10,
            padding: "12px 28px",
            borderRadius: 14,
            background: "#FF2D55",
            color: "#fff",
            fontFamily: FONT_STACK,
            fontWeight: 900,
            fontSize: 36,
            boxShadow: "0 8px 25px rgba(0,0,0,0.7)",
          }}
        >
          ❌ BEFORE · 허공 유령 타격
        </div>
      </div>

      {/* BOTTOM 16:9 STAGE: AFTER (1080 x 608 — BOTH fighters 100% visible!) */}
      <div
        style={{
          position: "absolute",
          top: 865,
          left: 0,
          right: 0,
          height: 608,
          overflow: "hidden",
          borderTop: "4px solid #22FF88",
          borderBottom: "4px solid #22FF88",
        }}
      >
        <Loop durationInFrames={90}>
          <OffthreadVideo
            src={staticFile("media/studio_after_3s.mp4")}
            playbackRate={1.0}
            style={{
              width: "100%",
              height: "100%",
              objectFit: "cover",
              filter: "saturate(1.18) contrast(1.08)",
              transform: `scale(${interpolate(frame, [0, durationInFrames], [1.0, 1.06])})`,
            }}
            muted
          />
        </Loop>
        {/* Completely covers top-left burned-in clip badge (wide enough for 'AFTER · v4 현행 (Vulkan Forward+)') */}
        <div
          style={{
            position: "absolute",
            top: 10,
            left: 10,
            padding: "12px 30px",
            borderRadius: 14,
            background: "#10B981",
            color: "#03160e",
            fontFamily: FONT_STACK,
            fontWeight: 900,
            fontSize: 36,
            boxShadow: "0 8px 25px rgba(0,0,0,0.7)",
          }}
        >
          ✅ AFTER · 0.0m 밀착 타격 · 셀 리본!
        </div>
      </div>

      {/* Center Live Rolling Meter Badge sitting cleanly in the 62px gap between stages! */}
      <div
        style={{
          position: "absolute",
          top: 794,
          left: 0,
          right: 0,
          display: "flex",
          justifyContent: "center",
          zIndex: 35,
          transform: `scale(${splitSpring})`,
        }}
      >
        <div
          style={{
            padding: "12px 42px",
            borderRadius: 999,
            background: "#090D18",
            border: "4px solid #FFE600",
            color: "#FFE600",
            fontFamily: MONO_STACK,
            fontWeight: 800,
            fontSize: 40,
            boxShadow: "0 10px 40px rgba(0,0,0,0.95)",
          }}
        >
          허공 오차: {gapVal.toFixed(2)}m ↓
        </div>
      </div>

      <KineticCaptions captions={captions} bottom={200} />
    </AbsoluteFill>
  );
};

/* ============================================================================
 * SCENE 5: FULL-BLEED V4 COMBO CLIMAX + COOL BRAND OUTRO
 * ========================================================================== */
const SceneOutro: React.FC<{ durationInFrames: number; captions: CaptionChunk[] }> = ({
  durationInFrames,
  captions,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const zoom = interpolate(frame, [0, durationInFrames], [1.14, 1.28], {
    extrapolateRight: "clamp",
  });
  const cardPop = spring({
    frame: Math.max(0, frame - 12),
    fps,
    config: { damping: 14, stiffness: 190 },
  });

  return (
    <AbsoluteFill style={{ backgroundColor: "#05070e", overflow: "hidden" }}>
      <AbsoluteFill style={{ transform: `scale(${zoom})`, transformOrigin: "50% 54%" }}>
        <Loop durationInFrames={90}>
          <OffthreadVideo
            src={staticFile("media/v4_hero_gameplay_3s.mp4")}
            style={{
              width: "100%",
              height: "100%",
              objectFit: "cover",
              objectPosition: "52% 52%",
              filter: "saturate(1.22) contrast(1.06)",
            }}
            muted
          />
        </Loop>
      </AbsoluteFill>

      {/* Stronger top & bottom cinema mask hides top Esc HUD completely */}
      <AbsoluteFill
        style={{
          background:
            "linear-gradient(180deg, rgba(5,7,14,0.98) 0%, rgba(5,7,14,0.72) 18%, rgba(5,7,14,0.06) 36%, rgba(5,7,14,0.08) 62%, rgba(5,7,14,0.96) 92%)",
        }}
      />

      <div
        style={{
          position: "absolute",
          top: 118,
          left: 0,
          right: 0,
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          gap: 14,
          transform: `scale(${interpolate(cardPop, [0, 1], [0.85, 1])})`,
          opacity: cardPop,
        }}
      >
        <div
          style={{
            padding: "10px 26px",
            borderRadius: 999,
            background: "rgba(0, 240, 255, 0.2)",
            border: "2px solid #00F0FF",
            color: "#00F0FF",
            fontFamily: MONO_STACK,
            fontWeight: 800,
            fontSize: 28,
          }}
        >
          GODOT 4.7 × AI AGENT SWARM
        </div>
        <div
          style={{
            fontFamily: FONT_STACK,
            fontWeight: 900,
            fontSize: 82,
            color: "#FFFFFF",
            letterSpacing: "-0.04em",
            textShadow: "0 8px 34px rgba(0,0,0,0.9)",
          }}
        >
          BioForge <span style={{ color: "#FFE600" }}>×</span> HeroCraft
        </div>
      </div>

      <div
        style={{
          position: "absolute",
          bottom: 112,
          left: 0,
          right: 0,
          display: "flex",
          justifyContent: "center",
          opacity: cardPop,
          zIndex: 35,
        }}
      >
        <div
          style={{
            padding: "16px 36px",
            borderRadius: 999,
            background: "linear-gradient(90deg, #FF2D55, #FF7A00)",
            color: "#fff",
            fontFamily: FONT_STACK,
            fontWeight: 900,
            fontSize: 36,
            boxShadow: "0 12px 35px rgba(255,45,85,0.55)",
          }}
        >
          ⚡ Combat X-Ray 스킬 곧 GitHub 무료 공개!
        </div>
      </div>

      <KineticCaptions captions={captions} bottom={245} />
    </AbsoluteFill>
  );
};

/* ============================================================================
 * MASTER COMPOSITION
 * ========================================================================== */
export const CombatXRayReelV2: React.FC = () => {
  const scenes = timeline.scenes as SceneData[];
  const totalFrames = timeline.totalFrames;
  const s1 = scenes[0];
  const s2 = scenes[1];
  const s3 = scenes[2];
  const s4 = scenes[3];
  const s5 = scenes[4];

  return (
    <AbsoluteFill style={{ backgroundColor: "#05070e" }}>
      <FontStyle />

      <Audio
        src={staticFile("media/bgm.mp3")}
        startFrom={120}
        volume={(f) => {
          const fadeIn = interpolate(f, [0, 15], [0, 0.16], { extrapolateRight: "clamp" });
          const fadeOut = interpolate(f, [totalFrames - 25, totalFrames], [0.22, 0], {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
          });
          if (f < 15) return fadeIn;
          if (f > totalFrames - 25) return fadeOut;
          return f >= s5.startFrame ? 0.22 : 0.14;
        }}
      />

      {scenes.map((sc) => (
        <Sequence key={`vo-${sc.id}`} from={sc.startFrame} durationInFrames={sc.durationInFrames}>
          <Audio src={staticFile(sc.audioFile)} volume={1.0} />
        </Sequence>
      ))}

      <Sequence from={30} durationInFrames={24}>
        <Audio src={staticFile("media/sfx_fist.mp3")} volume={0.85} />
      </Sequence>
      <Sequence from={s2.startFrame + 2} durationInFrames={30}>
        <Audio src={staticFile("media/sfx_alert.mp3")} volume={0.55} />
      </Sequence>
      <Sequence from={s2.startFrame + Math.floor(s2.durationInFrames * 0.5)} durationInFrames={25}>
        <Audio src={staticFile("media/sfx_blade.mp3")} volume={0.75} />
      </Sequence>
      <Sequence from={s3.startFrame + 2} durationInFrames={24}>
        <Audio src={staticFile("media/sfx_blade.mp3")} volume={0.4} />
      </Sequence>
      <Sequence from={s4.startFrame + 22} durationInFrames={28}>
        <Audio src={staticFile("media/sfx_fist.mp3")} volume={0.85} />
      </Sequence>
      <Sequence from={s5.startFrame + 12} durationInFrames={36}>
        <Audio src={staticFile("media/sfx_special.mp3")} volume={0.72} />
      </Sequence>

      <Sequence from={s1.startFrame} durationInFrames={s1.durationInFrames}>
        <SceneHook durationInFrames={s1.durationInFrames} captions={s1.captions} />
      </Sequence>
      <Sequence from={s2.startFrame} durationInFrames={s2.durationInFrames}>
        <SceneXRay durationInFrames={s2.durationInFrames} captions={s2.captions} />
      </Sequence>
      <Sequence from={s3.startFrame} durationInFrames={s3.durationInFrames}>
        <SceneTerminal durationInFrames={s3.durationInFrames} captions={s3.captions} />
      </Sequence>
      <Sequence from={s4.startFrame} durationInFrames={s4.durationInFrames}>
        <SceneCompare durationInFrames={s4.durationInFrames} captions={s4.captions} />
      </Sequence>
      <Sequence from={s5.startFrame} durationInFrames={s5.durationInFrames}>
        <SceneOutro durationInFrames={s5.durationInFrames} captions={s5.captions} />
      </Sequence>

      <TopProgressBar totalFrames={totalFrames} />
    </AbsoluteFill>
  );
};
