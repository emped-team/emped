// EMPED Zero-Dependency WebSocket Room-Code Relay Server (Node.js 18+)
// Run locally:  node relay_server/server.mjs
// Internet URL: Render.com Blueprint (render.yaml) or cloudflared tunnel --url http://localhost:8765

import http from "node:http";
import crypto from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const HOST = process.env.HOST || "0.0.0.0";
const PORT = Number(process.env.PORT || 8765);
const CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // no 0/O/1/I ambiguity
const MAX_ROOM_SIZE = Math.max(2, Math.min(8, Number(process.env.MAX_ROOM_SIZE || 4)));
const MAX_FRAME_BYTES = 512 * 1024; // 512 KB safety cap per WebSocket frame
const MAX_IDEAS = 200;
const MAX_IDEA_TEXT_CHARS = 2000;
const MAX_IDEA_BODY_BYTES = 32 * 1024;
const MAX_REVIEW_PICKS = 1000;
const MAX_REVIEW_PICKS_BODY_BYTES = 256 * 1024;
const IDEAS_FILE = process.env.EMPED_IDEAS_FILE || path.join(os.tmpdir(), "emped_ideas.json");
const REVIEW_PICKS_FILE =
  process.env.EMPED_REVIEW_PICKS_FILE || path.join(os.tmpdir(), "emped_review_picks.json");

const rooms = new Map(); // code -> Room

function formatKstMinute(isoOrMs = Date.now()) {
  const ms = typeof isoOrMs === "number" ? isoOrMs : Date.parse(isoOrMs) || Date.now();
  const kst = new Date(ms + 9 * 60 * 60 * 1000);
  const yyyy = kst.getUTCFullYear();
  const mm = String(kst.getUTCMonth() + 1).padStart(2, "0");
  const dd = String(kst.getUTCDate()).padStart(2, "0");
  const hh = String(kst.getUTCHours()).padStart(2, "0");
  const mi = String(kst.getUTCMinutes()).padStart(2, "0");
  return `${yyyy}-${mm}-${dd} ${hh}:${mi}`;
}

function sanitizeIdeaRecord(raw) {
  if (!raw || typeof raw !== "object") return null;
  const text = String(raw.text ?? "").trim().slice(0, MAX_IDEA_TEXT_CHARS);
  if (!text) return null;
  const id =
    String(raw.id ?? "").trim().slice(0, 64) ||
    `idea_${Date.now()}_${crypto.randomBytes(2).toString("hex")}`;
  const author = String(raw.author ?? "익명").trim().slice(0, 40) || "익명";
  const category = String(raw.category ?? "일반").trim().slice(0, 40) || "일반";
  const status = String(raw.status ?? "open").trim().toLowerCase() === "done" ? "done" : "open";
  const createdAt = String(raw.created_at ?? new Date().toISOString());
  const updatedAt = String(raw.updated_at ?? createdAt);
  const createdKst = String(raw.created_kst ?? formatKstMinute(createdAt));
  return {
    id,
    author,
    category,
    text,
    status,
    created_at: createdAt,
    created_kst: createdKst,
    updated_at: updatedAt,
  };
}

function loadIdeasFromDisk() {
  try {
    if (!fs.existsSync(IDEAS_FILE)) return [];
    const rawText = fs.readFileSync(IDEAS_FILE, "utf8");
    const parsed = JSON.parse(rawText);
    const list = Array.isArray(parsed)
      ? parsed
      : Array.isArray(parsed?.ideas)
        ? parsed.ideas
        : [];
    const cleaned = [];
    for (const item of list) {
      const rec = sanitizeIdeaRecord(item);
      if (rec) cleaned.push(rec);
      if (cleaned.length >= MAX_IDEAS) break;
    }
    return cleaned;
  } catch {
    return [];
  }
}

function saveIdeasToDisk(list) {
  const payload = JSON.stringify(list.slice(0, MAX_IDEAS), null, 2);
  try {
    const tmpFile = `${IDEAS_FILE}.${process.pid}.tmp`;
    fs.writeFileSync(tmpFile, payload, "utf8");
    fs.renameSync(tmpFile, IDEAS_FILE);
  } catch {
    try {
      fs.writeFileSync(IDEAS_FILE, payload, "utf8");
    } catch {
      // ignore disk failure on ephemeral/read-only filesystem
    }
  }
}

function sendHttpJson(res, statusCode, payload) {
  res.writeHead(statusCode, {
    "Content-Type": "application/json; charset=utf-8",
    "X-Content-Type-Options": "nosniff",
  });
  res.end(JSON.stringify(payload));
}

function readJsonBody(req, maxBytes = MAX_IDEA_BODY_BYTES) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    let settled = false;

    req.on("data", (chunk) => {
      if (settled) return;
      total += chunk.length;
      if (total > maxBytes) {
        settled = true;
        const err = new Error("Request body too large");
        err.statusCode = 413;
        reject(err);
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });

    req.on("end", () => {
      if (settled) return;
      settled = true;
      const raw = Buffer.concat(chunks).toString("utf8").trim();
      if (!raw) {
        resolve({});
        return;
      }
      try {
        const parsed = JSON.parse(raw);
        if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
          const err = new Error("JSON object expected");
          err.statusCode = 400;
          reject(err);
          return;
        }
        resolve(parsed);
      } catch {
        const err = new Error("Invalid JSON");
        err.statusCode = 400;
        reject(err);
      }
    });

    req.on("error", (err) => {
      if (settled) return;
      settled = true;
      reject(err);
    });
  });
}

let ideas = loadIdeasFromDisk();

function normalizePickChoice(raw) {
  const s = String(raw ?? "").trim().toLowerCase();
  if (s === "ok" || s === "adopt") return "ok";
  if (s === "polish" || s === "fix" || s === "hold") return "polish";
  if (s === "replace" || s === "drop") return "replace";
  return null;
}

function sanitizeReviewPickRecord(raw) {
  if (!raw || typeof raw !== "object") return null;
  const founder = String(raw.founder ?? "").trim().toLowerCase();
  if (founder !== "junghyuk" && founder !== "jungwon") return null;
  const item = String(raw.item ?? "").trim().slice(0, 96);
  if (!item) return null;

  const m = normalizePickChoice(raw.m ?? raw.motion);
  const vfx = normalizePickChoice(raw.vfx);
  const s = normalizePickChoice(raw.s ?? raw.sfx);
  const verdict = normalizePickChoice(raw.verdict);
  const sfxPick = String(raw.sfx_pick ?? raw.chosen_sfx ?? "").trim().slice(0, 80);
  const note = String(raw.note ?? "").trim().slice(0, 200);
  const ts = String(raw.ts ?? "").trim() || new Date().toISOString();

  const out = { v: 2, founder, item, ts };
  if (m) out.m = m;
  if (vfx) out.vfx = vfx;
  if (s) out.s = s;
  if (verdict) out.verdict = verdict;
  if (sfxPick) out.sfx_pick = sfxPick;
  if (note) out.note = note;
  return out;
}

function loadReviewPicksFromDisk() {
  const map = new Map();
  try {
    if (!fs.existsSync(REVIEW_PICKS_FILE)) return map;
    const rawText = fs.readFileSync(REVIEW_PICKS_FILE, "utf8");
    const parsed = JSON.parse(rawText);
    const list = Array.isArray(parsed)
      ? parsed
      : Array.isArray(parsed?.picks)
        ? parsed.picks
        : [];
    for (const rawItem of list) {
      const rec = sanitizeReviewPickRecord(rawItem);
      if (!rec) continue;
      map.set(`${rec.founder}::${rec.item}`, rec);
      if (map.size >= MAX_REVIEW_PICKS) break;
    }
  } catch {
    return map;
  }
  return map;
}

function saveReviewPicksToDisk(map) {
  const list = Array.from(map.values()).slice(0, MAX_REVIEW_PICKS);
  const payload = JSON.stringify({ schema_version: 2, picks: list }, null, 2);
  try {
    const tmpFile = `${REVIEW_PICKS_FILE}.${process.pid}.tmp`;
    fs.writeFileSync(tmpFile, payload, "utf8");
    fs.renameSync(tmpFile, REVIEW_PICKS_FILE);
  } catch {
    try {
      fs.writeFileSync(REVIEW_PICKS_FILE, payload, "utf8");
    } catch {
      // ignore ephemeral/read-only filesystem errors
    }
  }
}

const reviewPicksByKey = loadReviewPicksFromDisk();

function genRoomCode() {
  for (let attempt = 0; attempt < 50; attempt++) {
    let code = "";
    for (let i = 0; i < 4; i++) {
      code += CODE_CHARS[crypto.randomInt(0, CODE_CHARS.length)];
    }
    if (!rooms.has(code)) return code;
  }
  return String(crypto.randomInt(1000, 9999));
}

function normalizeMode(raw) {
  const s = String(raw ?? "").trim().toUpperCase();
  if (s === "2V2" || s === "TEAM" || s === "TEAM_2V2" || s === "3") return "2v2";
  if (s === "FFA" || s === "FFA_4P" || s === "4P" || s === "2") return "FFA";
  if (s === "1V1" || s === "DUEL" || s === "DUEL_1V1" || s === "1") return "1v1";
  return "1v1";
}

function normalizeTeam(raw) {
  if (raw === 0 || raw === "0") return { team: "BLUE", teamId: 0 };
  if (raw === 1 || raw === "1") return { team: "RED", teamId: 1 };
  const s = String(raw ?? "").trim().toUpperCase();
  if (s === "BLUE" || s === "B") return { team: "BLUE", teamId: 0 };
  if (s === "RED" || s === "R") return { team: "RED", teamId: 1 };
  return { team: "NONE", teamId: -1 };
}

function clampNonNegInt(raw, fallback = 0, max = 999) {
  const n = Number(raw);
  if (!Number.isFinite(n)) return fallback;
  return Math.max(0, Math.min(max, Math.trunc(n)));
}

function autoAssignTeamForRoom(room) {
  if (room.mode !== "2v2") return { team: "NONE", teamId: -1 };
  let blue = 0;
  let red = 0;
  for (const p of room.peers.values()) {
    if (p.team === "BLUE") blue++;
    else if (p.team === "RED") red++;
  }
  return blue <= red ? { team: "BLUE", teamId: 0 } : { team: "RED", teamId: 1 };
}

// Minimal RFC 6455 WebSocket frame encoders (server -> client, unmasked)
function encodeWsText(str) {
  const payload = Buffer.from(str, "utf8");
  const len = payload.length;
  let header;
  if (len < 126) {
    header = Buffer.alloc(2);
    header[0] = 0x81; // FIN + text opcode
    header[1] = len;
  } else if (len < 65536) {
    header = Buffer.alloc(4);
    header[0] = 0x81;
    header[1] = 126;
    header.writeUInt16BE(len, 2);
  } else {
    header = Buffer.alloc(10);
    header[0] = 0x81;
    header[1] = 127;
    header.writeBigUInt64BE(BigInt(len), 2);
  }
  return Buffer.concat([header, payload]);
}

function encodeWsPong(payload) {
  const len = Math.min(payload.length, 125);
  const header = Buffer.from([0x8a, len]);
  return Buffer.concat([header, payload.subarray(0, len)]);
}

function encodeWsPing() {
  return Buffer.from([0x89, 0x00]);
}

function sendJson(peer, obj) {
  if (!peer || peer.closed || peer.socket.destroyed) return;
  try {
    peer.socket.write(encodeWsText(JSON.stringify(obj)));
  } catch {
    // ignore broken pipe
  }
}

function broadcastRoom(room, obj, excludePeerId = 0) {
  const frame = encodeWsText(JSON.stringify(obj));
  for (const p of room.peers.values()) {
    if (excludePeerId && p.id === excludePeerId) continue;
    if (p.closed || p.socket.destroyed) continue;
    try {
      p.socket.write(frame);
    } catch {
      // ignore broken pipe
    }
  }
}

function peerListForRoom(room) {
  const list = [];
  for (const p of room.peers.values()) {
    list.push({
      peer_id: p.id,
      name: p.name,
      is_host: p.id === room.hostId,
      ready: p.ready,
      team: p.team,
      team_id: p.teamId,
      style: p.style,
      acc: p.acc,
    });
  }
  return list;
}

function roomSummary(room) {
  const hostPeer = room.peers.get(room.hostId);
  return {
    code: room.code,
    title: room.title,
    mode: room.mode,
    players: room.peers.size,
    max_players: room.maxPlayers,
    count_text: `${room.peers.size}/${room.maxPlayers}`,
    host_id: room.hostId,
    host_name: hostPeer ? hostPeer.name : "",
    is_public: room.isPublic,
    in_game: room.inGame,
    stage: room.stage,
    rev: room.rev || 1,
    created_at: room.createdAt,
  };
}

function listPublicRooms(modeFilter = "") {
  const cleanFilter = String(modeFilter ?? "").trim();
  const hasFilter = cleanFilter !== "" && cleanFilter.toUpperCase() !== "ALL";
  const wantMode = hasFilter ? normalizeMode(cleanFilter) : "";

  const list = [];
  for (const room of rooms.values()) {
    if (!room.isPublic || room.peers.size === 0) continue;
    if (hasFilter && room.mode !== wantMode) continue;
    list.push(roomSummary(room));
  }
  list.sort((a, b) => {
    if (a.in_game !== b.in_game) return a.in_game ? 1 : -1;
    return b.created_at - a.created_at;
  });
  return list;
}

function leaveRoom(peer) {
  if (!peer.roomCode) return;
  const code = peer.roomCode;
  peer.roomCode = null;
  const room = rooms.get(code);
  if (!room) return;

  room.peers.delete(peer.id);
  room.rev = (room.rev || 1) + 1;

  if (room.peers.size === 0) {
    rooms.delete(code);
    console.log(`[ROOM ${code}] closed (empty)`);
    return;
  }

  const wasHost = peer.id === room.hostId;
  if (wasHost) {
    // Automatic Host Migration to the earliest remaining peer in the room
    const nextHost = room.peers.values().next().value;
    room.hostId = nextHost.id;
    const peers = peerListForRoom(room);
    const summary = roomSummary(room);

    broadcastRoom(room, {
      t: "peer_left",
      peer_id: peer.id,
      host_closed: false,
      host_migrated: true,
      old_host_id: peer.id,
      new_host_id: nextHost.id,
      new_host_name: nextHost.name,
      host_id: room.hostId,
      room: summary,
      peers,
    });
    broadcastRoom(room, {
      t: "host_migrated",
      old_host_id: peer.id,
      new_host_id: nextHost.id,
      new_host_name: nextHost.name,
      host_id: room.hostId,
      room: summary,
      peers,
    });
    console.log(
      `[ROOM ${code}] host ${peer.id} left -> migrated host to peer ${nextHost.id} (${nextHost.name}), ${room.peers.size} remaining`
    );
  } else {
    const peers = peerListForRoom(room);
    const summary = roomSummary(room);
    broadcastRoom(room, {
      t: "peer_left",
      peer_id: peer.id,
      host_closed: false,
      host_migrated: false,
      host_id: room.hostId,
      room: summary,
      peers,
    });
    console.log(`[ROOM ${code}] peer ${peer.id} left (${room.peers.size} remaining)`);
  }
}

function handleMessage(peer, rawText) {
  let msg;
  try {
    msg = JSON.parse(rawText);
  } catch {
    return;
  }
  if (!msg || typeof msg !== "object") return;

  const t = msg.t;

  // 1) Real-time RTT Ping/Pong timestamp echo (works both in-lobby and in-room)
  if (t === "ping") {
    sendJson(peer, {
      t: "pong",
      ts: msg.ts ?? 0,
      seq: Number(msg.seq || 0),
      server_ts: Date.now(),
    });
    return;
  }

  // 2) Public Room List query (works without being in a room)
  if (t === "list_rooms") {
    const list = listPublicRooms(msg.mode || "");
    sendJson(peer, {
      t: "room_list",
      rooms: list,
      total: list.length,
      ts: Date.now(),
    });
    return;
  }

  // 3) Create Room
  if (t === "create") {
    leaveRoom(peer);
    const code = genRoomCode();
    const hostName = String(msg.name || "방장").trim().slice(0, 20) || "방장";
    const mode = normalizeMode(msg.mode || "1v1");
    const defaultMax = mode === "1v1" && msg.max_players !== undefined ? 2 : MAX_ROOM_SIZE;
    const requestedMax = Number(msg.max_players ?? defaultMax);
    const maxPlayers = Number.isFinite(requestedMax)
      ? Math.max(2, Math.min(MAX_ROOM_SIZE, Math.trunc(requestedMax)))
      : MAX_ROOM_SIZE;
    const rawTitle = String(msg.title || "").trim().slice(0, 40);
    const title = rawTitle || `${hostName}의 대전방`;
    const isPublic = msg.is_public === undefined ? true : Boolean(msg.is_public);
    const stage = clampNonNegInt(msg.stage, 0, 99);

    const teamInfo =
      msg.team !== undefined
        ? normalizeTeam(msg.team)
        : mode === "2v2"
          ? { team: "BLUE", teamId: 0 }
          : { team: "NONE", teamId: -1 };

    const room = {
      code,
      title,
      mode,
      maxPlayers,
      isPublic,
      inGame: false,
      stage,
      hostId: 1,
      nextPeerId: 2,
      rev: 1,
      createdAt: Date.now(),
      peers: new Map(),
    };

    peer.id = 1;
    peer.name = hostName;
    peer.roomCode = code;
    peer.ready = false;
    peer.team = teamInfo.team;
    peer.teamId = teamInfo.teamId;
    peer.style = clampNonNegInt(msg.style, 0);
    peer.acc = clampNonNegInt(msg.acc, 0);

    room.peers.set(1, peer);
    rooms.set(code, room);

    const peers = peerListForRoom(room);
    const summary = roomSummary(room);
    console.log(`[ROOM ${code}] created by ${peer.name} (${mode}, max ${maxPlayers}, title="${title}")`);
    sendJson(peer, {
      t: "created",
      code,
      peer_id: 1,
      host_id: 1,
      room: summary,
      peers,
    });
    return;
  }

  // 4) Join Room
  if (t === "join") {
    leaveRoom(peer);
    const code = String(msg.code || "").trim().toUpperCase();
    const room = rooms.get(code);
    if (!room) {
      sendJson(peer, { t: "error", message: `방 코드 '${code}' 를 찾을 수 없습니다.` });
      return;
    }
    if (room.peers.size >= room.maxPlayers) {
      sendJson(peer, {
        t: "error",
        message: `방 '${code}' 인원이 가득 찼습니다 (최대 ${room.maxPlayers}명).`,
      });
      return;
    }
    const assignedId = room.nextPeerId++;
    peer.id = assignedId;
    peer.name = String(msg.name || `플레이어${assignedId}`).trim().slice(0, 20) || `플레이어${assignedId}`;
    peer.roomCode = code;
    peer.ready = false;
    const teamInfo = msg.team !== undefined ? normalizeTeam(msg.team) : autoAssignTeamForRoom(room);
    peer.team = teamInfo.team;
    peer.teamId = teamInfo.teamId;
    peer.style = clampNonNegInt(msg.style, 0);
    peer.acc = clampNonNegInt(msg.acc, 0);

    room.peers.set(assignedId, peer);
    room.rev = (room.rev || 1) + 1;
    const peers = peerListForRoom(room);
    const summary = roomSummary(room);

    console.log(
      `[ROOM ${code}] peer ${assignedId} (${peer.name}) joined (${room.peers.size}/${room.maxPlayers})`
    );
    sendJson(peer, {
      t: "joined",
      code,
      peer_id: assignedId,
      host_id: room.hostId,
      room: summary,
      peers,
    });
    broadcastRoom(
      room,
      {
        t: "peer_joined",
        peer_id: assignedId,
        name: peer.name,
        host_id: room.hostId,
        room: summary,
        peers,
      },
      assignedId
    );
    return;
  }

  // Room-scoped commands below require an active room
  if (!peer.roomCode) {
    if (t === "leave") return;
    return;
  }
  const room = rooms.get(peer.roomCode);
  if (!room) return;

  // 5) Waiting-room Real-Time Chat
  if (t === "chat") {
    const text = String(msg.text ?? "").trim().slice(0, 200);
    if (!text) return;
    broadcastRoom(room, {
      t: "chat",
      peer_id: peer.id,
      name: peer.name,
      team: peer.team,
      text,
      ts: Date.now(),
    });
    return;
  }

  // 6) READY toggle / set
  if (t === "ready") {
    peer.ready = msg.ready === undefined ? !peer.ready : Boolean(msg.ready);
    room.rev = (room.rev || 1) + 1;
    const peers = peerListForRoom(room);
    broadcastRoom(room, {
      t: "peer_state",
      peer_id: peer.id,
      change: "ready",
      ready: peer.ready,
      room: roomSummary(room),
      peers,
    });
    return;
  }

  // 7) Team selection (RED / BLUE / NONE)
  if (t === "team") {
    const teamInfo = normalizeTeam(msg.team);
    peer.team = teamInfo.team;
    peer.teamId = teamInfo.teamId;
    room.rev = (room.rev || 1) + 1;
    const peers = peerListForRoom(room);
    broadcastRoom(room, {
      t: "peer_state",
      peer_id: peer.id,
      change: "team",
      team: peer.team,
      team_id: peer.teamId,
      room: roomSummary(room),
      peers,
    });
    return;
  }

  // 8) Loadout (style & accessory) broadcast
  if (t === "loadout") {
    if (msg.style !== undefined) peer.style = clampNonNegInt(msg.style, peer.style);
    if (msg.acc !== undefined) peer.acc = clampNonNegInt(msg.acc, peer.acc);
    room.rev = (room.rev || 1) + 1;
    const peers = peerListForRoom(room);
    broadcastRoom(room, {
      t: "peer_state",
      peer_id: peer.id,
      change: "loadout",
      style: peer.style,
      acc: peer.acc,
      room: roomSummary(room),
      peers,
    });
    return;
  }

  // 9) Combined lobby state update (optional convenience)
  if (t === "lobby_state") {
    if (msg.ready !== undefined) peer.ready = Boolean(msg.ready);
    if (msg.team !== undefined) {
      const ti = normalizeTeam(msg.team);
      peer.team = ti.team;
      peer.teamId = ti.teamId;
    }
    if (msg.style !== undefined) peer.style = clampNonNegInt(msg.style, peer.style);
    if (msg.acc !== undefined) peer.acc = clampNonNegInt(msg.acc, peer.acc);
    if (msg.name !== undefined) {
      const nextName = String(msg.name).trim().slice(0, 20);
      if (nextName) peer.name = nextName;
    }
    const peers = peerListForRoom(room);
    broadcastRoom(room, {
      t: "peer_state",
      peer_id: peer.id,
      change: "lobby_state",
      room: roomSummary(room),
      peers,
    });
    return;
  }

  // 10) Host room settings update (title / mode / max_players / stage / in_game / is_public)
  if (t === "room_update") {
    if (peer.id !== room.hostId) {
      sendJson(peer, { t: "error", message: "방 설정은 방장만 변경할 수 있습니다." });
      return;
    }
    if (msg.title !== undefined) {
      const nextTitle = String(msg.title).trim().slice(0, 40);
      if (nextTitle) room.title = nextTitle;
    }
    if (msg.mode !== undefined) {
      room.mode = normalizeMode(msg.mode);
    }
    if (msg.max_players !== undefined) {
      const mp = Number(msg.max_players);
      if (Number.isFinite(mp)) {
        room.maxPlayers = Math.max(room.peers.size, Math.min(MAX_ROOM_SIZE, Math.max(2, Math.trunc(mp))));
      }
    }
    if (msg.is_public !== undefined) room.isPublic = Boolean(msg.is_public);
    if (msg.in_game !== undefined) room.inGame = Boolean(msg.in_game);
    if (msg.stage !== undefined) room.stage = clampNonNegInt(msg.stage, room.stage, 99);
    room.rev = (room.rev || 1) + 1;

    broadcastRoom(room, {
      t: "room_updated",
      code: room.code,
      room: roomSummary(room),
      peers: peerListForRoom(room),
    });
    return;
  }

  // 11) Game packet relay (supports to=0 broadcast, to="host", or to=<peer_id>)
  if (t === "relay") {
    const envelope = { t: "msg", from: peer.id, data: msg.data };
    if (msg.to === "host") {
      const hostTarget = room.peers.get(room.hostId);
      if (hostTarget && hostTarget.id !== peer.id) sendJson(hostTarget, envelope);
      return;
    }
    const to = Number(msg.to || 0);
    if (to === 0) {
      broadcastRoom(room, envelope, peer.id);
    } else {
      let target = room.peers.get(to);
      // Graceful fallback for legacy clients sending to=1 after host migration
      if (!target && to === 1 && room.hostId !== peer.id) {
        target = room.peers.get(room.hostId);
      }
      if (target) sendJson(target, envelope);
    }
    return;
  }

  // 12) Leave Room
  if (t === "leave") {
    leaveRoom(peer);
  }
}

const server = http.createServer(async (req, res) => {
  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Methods", "GET, POST, PATCH, DELETE, OPTIONS");
  res.setHeader("Access-Control-Allow-Headers", "Content-Type");
  res.setHeader("Cache-Control", "no-store");

  if (req.method === "OPTIONS") {
    res.writeHead(204);
    res.end();
    return;
  }

  const parsedUrl = new URL(req.url || "/", "http://localhost");
  const pathname = parsedUrl.pathname.replace(/\/+$/, "") || "/";

  if (pathname === "/health" || pathname === "/") {
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
    res.end(
      JSON.stringify({
        status: "ok",
        service: "emped-relay",
        rooms: rooms.size,
        peers: allPeers.size,
        uptime_sec: Math.floor(process.uptime()),
      })
    );
    return;
  }

  if (pathname === "/rooms") {
    const modeFilter = parsedUrl.searchParams.get("mode") || "";
    const list = listPublicRooms(modeFilter);
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
    res.end(
      JSON.stringify({
        rooms: list,
        total: list.length,
        timestamp: Date.now(),
      })
    );
    return;
  }

  if (pathname === "/api/ideas") {
    if (req.method === "GET") {
      const statusFilter = String(parsedUrl.searchParams.get("status") || "").trim().toLowerCase();
      const filtered =
        statusFilter === "open" || statusFilter === "done"
          ? ideas.filter((item) => item.status === statusFilter)
          : ideas;
      sendHttpJson(res, 200, {
        ok: true,
        ideas: filtered,
        total: ideas.length,
      });
      return;
    }

    if (req.method === "POST") {
      try {
        const body = await readJsonBody(req);
        const text = String(body.text ?? "").trim().slice(0, MAX_IDEA_TEXT_CHARS);
        if (!text) {
          sendHttpJson(res, 400, { ok: false, error: "내용을 입력해주세요." });
          return;
        }
        const author = String(body.author ?? "익명").trim().slice(0, 40) || "익명";
        const category = String(body.category ?? "일반").trim().slice(0, 40) || "일반";
        const nowIso = new Date().toISOString();
        const idea = {
          id: `idea_${Date.now()}_${crypto.randomBytes(2).toString("hex")}`,
          author,
          category,
          text,
          status: "open",
          created_at: nowIso,
          created_kst: formatKstMinute(nowIso),
          updated_at: nowIso,
        };
        ideas.unshift(idea);
        if (ideas.length > MAX_IDEAS) ideas.length = MAX_IDEAS;
        saveIdeasToDisk(ideas);
        sendHttpJson(res, 200, { ok: true, idea });
      } catch (err) {
        sendHttpJson(res, err?.statusCode || 400, {
          ok: false,
          error: err?.message || "Invalid request",
        });
      }
      return;
    }

    sendHttpJson(res, 405, { ok: false, error: "Method Not Allowed" });
    return;
  }

  if (pathname.startsWith("/api/ideas/")) {
    const rawId = pathname.slice("/api/ideas/".length);
    let targetId = "";
    try {
      targetId = decodeURIComponent(rawId).trim();
    } catch {
      targetId = rawId.trim();
    }
    if (!targetId || targetId.includes("/")) {
      sendHttpJson(res, 400, { ok: false, error: "Invalid idea id" });
      return;
    }

    const idx = ideas.findIndex((item) => item.id === targetId);
    if (idx < 0) {
      sendHttpJson(res, 404, { ok: false, error: "Not found" });
      return;
    }

    if (req.method === "PATCH") {
      try {
        const body = await readJsonBody(req);
        const current = ideas[idx];
        let nextStatus = current.status === "done" ? "open" : "done";
        if (body.status !== undefined) {
          const reqStatus = String(body.status).trim().toLowerCase();
          if (reqStatus !== "open" && reqStatus !== "done") {
            sendHttpJson(res, 400, { ok: false, error: "status must be 'open' or 'done'" });
            return;
          }
          nextStatus = reqStatus;
        }
        current.status = nextStatus;
        current.updated_at = new Date().toISOString();
        saveIdeasToDisk(ideas);
        sendHttpJson(res, 200, { ok: true, idea: current });
      } catch (err) {
        sendHttpJson(res, err?.statusCode || 400, {
          ok: false,
          error: err?.message || "Invalid request",
        });
      }
      return;
    }

    if (req.method === "DELETE") {
      ideas.splice(idx, 1);
      saveIdeasToDisk(ideas);
      sendHttpJson(res, 200, { ok: true, id: targetId, deleted: true });
      return;
    }

    sendHttpJson(res, 405, { ok: false, error: "Method Not Allowed" });
    return;
  }

  if (pathname === "/api/review-picks") {
    if (req.method === "GET") {
      const founderFilter = String(parsedUrl.searchParams.get("founder") || "").trim().toLowerCase();
      const itemFilter = String(parsedUrl.searchParams.get("item") || "").trim();
      const list = [];
      for (const rec of reviewPicksByKey.values()) {
        if (founderFilter && rec.founder !== founderFilter) continue;
        if (itemFilter && rec.item !== itemFilter) continue;
        list.push(rec);
      }
      list.sort((a, b) => String(b.ts || "").localeCompare(String(a.ts || "")));
      sendHttpJson(res, 200, {
        ok: true,
        schema_version: 2,
        total: list.length,
        updated_at: new Date().toISOString(),
        picks: list,
      });
      return;
    }

    if (req.method === "POST") {
      try {
        const body = await readJsonBody(req, MAX_REVIEW_PICKS_BODY_BYTES);
        const candidates = Array.isArray(body.picks)
          ? body.picks
          : Array.isArray(body.items)
            ? body.items
            : [body];
        const saved = [];
        for (const rawRec of candidates) {
          const clean = sanitizeReviewPickRecord(rawRec);
          if (!clean) continue;
          const key = `${clean.founder}::${clean.item}`;
          const prev = reviewPicksByKey.get(key);
          const prevMs = prev ? Date.parse(prev.ts || "") || 0 : 0;
          const nextMs = Date.parse(clean.ts || "") || Date.now();
          if (!prev || nextMs >= prevMs) {
            reviewPicksByKey.set(key, clean);
            saved.push(clean);
          } else {
            saved.push(prev);
          }
        }
        if (saved.length === 0) {
          sendHttpJson(res, 400, { ok: false, error: "Valid founder and item are required" });
          return;
        }
        saveReviewPicksToDisk(reviewPicksByKey);
        sendHttpJson(res, 200, {
          ok: true,
          schema_version: 2,
          saved_count: saved.length,
          total: reviewPicksByKey.size,
          picks: saved,
        });
      } catch (err) {
        sendHttpJson(res, err?.statusCode || 400, {
          ok: false,
          error: err?.message || "Invalid review picks payload",
        });
      }
      return;
    }

    sendHttpJson(res, 405, { ok: false, error: "Method Not Allowed" });
    return;
  }

  res.writeHead(404, { "Content-Type": "application/json; charset=utf-8" });
  res.end(JSON.stringify({ error: "Not Found" }));
});

const allPeers = new Set();
setInterval(() => {
  const ping = encodeWsPing();
  for (const p of allPeers) {
    if (p.closed || p.socket.destroyed) {
      allPeers.delete(p);
      continue;
    }
    try {
      p.socket.write(ping);
    } catch {
      allPeers.delete(p);
    }
  }
}, 25000).unref();

server.on("upgrade", (req, socket) => {
  const key = req.headers["sec-websocket-key"];
  if (!key) {
    socket.destroy();
    return;
  }
  const accept = crypto
    .createHash("sha1")
    .update(key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11")
    .digest("base64");

  socket.write(
    "HTTP/1.1 101 Switching Protocols\r\n" +
      "Upgrade: websocket\r\n" +
      "Connection: Upgrade\r\n" +
      `Sec-WebSocket-Accept: ${accept}\r\n\r\n`
  );
  socket.setNoDelay(true);

  const peer = {
    id: 0,
    name: "",
    roomCode: null,
    ready: false,
    team: "NONE",
    teamId: -1,
    style: 0,
    acc: 0,
    socket,
    closed: false,
    buf: Buffer.alloc(0),
    fragChunks: null,
  };
  allPeers.add(peer);

  socket.on("data", (chunk) => {
    peer.buf = Buffer.concat([peer.buf, chunk]);
    while (peer.buf.length >= 2) {
      const b0 = peer.buf[0];
      const b1 = peer.buf[1];
      const fin = (b0 & 0x80) !== 0;
      const opcode = b0 & 0x0f;
      const masked = (b1 & 0x80) !== 0;
      let payloadLen = b1 & 0x7f;
      let offset = 2;

      if (payloadLen === 126) {
        if (peer.buf.length < 4) return;
        payloadLen = peer.buf.readUInt16BE(2);
        offset = 4;
      } else if (payloadLen === 127) {
        if (peer.buf.length < 10) return;
        payloadLen = Number(peer.buf.readBigUInt64BE(2));
        offset = 10;
      }

      if (payloadLen > MAX_FRAME_BYTES) {
        peer.closed = true;
        leaveRoom(peer);
        socket.destroy();
        return;
      }

      const maskLen = masked ? 4 : 0;
      if (peer.buf.length < offset + maskLen + payloadLen) return;

      let payload = peer.buf.subarray(offset + maskLen, offset + maskLen + payloadLen);
      if (masked) {
        const mask = peer.buf.subarray(offset, offset + 4);
        const unmasked = Buffer.alloc(payloadLen);
        for (let i = 0; i < payloadLen; i++) {
          unmasked[i] = payload[i] ^ mask[i & 3];
        }
        payload = unmasked;
      }
      peer.buf = peer.buf.subarray(offset + maskLen + payloadLen);

      if (opcode === 0x08) {
        // Close
        peer.closed = true;
        leaveRoom(peer);
        socket.end();
        return;
      } else if (opcode === 0x09) {
        // Control Ping -> Pong
        socket.write(encodeWsPong(payload));
      } else if (opcode === 0x0a) {
        // Control Pong (keepalive ack)
      } else if (opcode === 0x01) {
        // Text frame (supports fragmented frames)
        if (fin) {
          peer.fragChunks = null;
          handleMessage(peer, payload.toString("utf8"));
        } else {
          peer.fragChunks = [payload];
        }
      } else if (opcode === 0x00 && peer.fragChunks) {
        // Continuation frame
        peer.fragChunks.push(payload);
        if (fin) {
          const full = Buffer.concat(peer.fragChunks);
          peer.fragChunks = null;
          handleMessage(peer, full.toString("utf8"));
        }
      }
    }
  });

  socket.on("close", () => {
    peer.closed = true;
    allPeers.delete(peer);
    leaveRoom(peer);
  });
  socket.on("error", () => {
    peer.closed = true;
    allPeers.delete(peer);
    leaveRoom(peer);
  });
});

server.listen(PORT, HOST, () => {
  console.log(`EMPED Room-Code Relay listening on ws://${HOST}:${PORT}`);
});
