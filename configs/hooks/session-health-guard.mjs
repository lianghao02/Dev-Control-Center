import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HOOK_DIR = path.dirname(fileURLToPath(import.meta.url));
const HANDOFF_SCRIPT = path.join(HOOK_DIR, "session-handoff.mjs");
const CHUNK_BYTES = 64 * 1024;

function parsePositiveInt(raw, fallback) {
  if (raw === undefined || raw === null || String(raw).trim() === "") return fallback;
  const n = Number(raw);
  return Number.isFinite(n) && n > 0 ? Math.floor(n) : fallback;
}

// Config-First: 集中管理對話健康度門檻（依 176 串實測校準：中位數 139 步、P75 467 步，以 Token／輪數為主、步數為輔）
const CONFIG = {
  warnTurns: parsePositiveInt(process.env.AGY_HEALTH_WARN_TURNS, 15),
  critTurns: parsePositiveInt(process.env.AGY_HEALTH_CRIT_TURNS, 25),
  warnTokens: parsePositiveInt(process.env.AGY_HEALTH_WARN_TOKENS, 150000),
  critTokens: parsePositiveInt(process.env.AGY_HEALTH_CRIT_TOKENS, 250000),
  warnSteps: parsePositiveInt(process.env.AGY_HEALTH_WARN_STEPS, 400),
  critSteps: parsePositiveInt(process.env.AGY_HEALTH_CRIT_STEPS, 750),
  reRemindDeltaTurns: parsePositiveInt(process.env.AGY_HEALTH_REMIND_DELTA, 8),
  reRemindDeltaTokens: parsePositiveInt(process.env.AGY_HEALTH_REMIND_DELTA_TOKENS, 60000),
  reRemindDeltaSteps: parsePositiveInt(process.env.AGY_HEALTH_REMIND_DELTA_STEPS, 200),
};

function readStdin() {
  try {
    return fs.readFileSync(0, "utf8");
  } catch {
    return "";
  }
}

function resolveTranscriptPath(payload) {
  const candidates = [];
  if (payload.transcriptPath) candidates.push(payload.transcriptPath);
  if (payload.artifactDirectoryPath) {
    candidates.push(
      path.join(payload.artifactDirectoryPath, ".system_generated", "logs", "transcript.jsonl")
    );
  }
  return candidates.find((p) => p && fs.existsSync(p)) || "";
}

function shouldInspectLine(line) {
  return (
    line.includes('"USER_INPUT"') ||
    line.includes('"PLANNER_RESPONSE"') ||
    line.includes('"role"')
  );
}

function inspectLine(line, acc) {
  if (!line || !shouldInspectLine(line)) return;
  try {
    const obj = JSON.parse(line);
    const type = String(obj.type || "").toUpperCase();
    const role = String(obj.role || "").toLowerCase();

    if (type === "USER_INPUT" || (!type && role === "user")) {
      acc.turns += 1;
    } else if (type === "PLANNER_RESPONSE") {
      const total = Number(obj.input_tokens || 0) + Number(obj.cache_read_tokens || 0);
      if (total > 0) acc.contextTokens = total;
    }
  } catch {
    // 略過非完整 JSON 行
  }
}

function readTailHex(fd, endOffset) {
  if (endOffset <= 0) return "";
  const len = Math.min(64, endOffset);
  const tailBuf = Buffer.allocUnsafe(len);
  const read = fs.readSync(fd, tailBuf, 0, len, endOffset - len);
  return read > 0 ? tailBuf.subarray(0, read).toString("hex") : "";
}

function measureTranscriptIncremental(filePath, prevState) {
  if (!filePath) {
    return { turns: 0, contextTokens: 0, nextByteOffset: 0, tailHex: "" };
  }
  try {
    const stat = fs.statSync(filePath);
    const fileSize = stat.size;
    const fd = fs.openSync(filePath, "r");

    try {
      let canResume =
        prevState &&
        prevState.transcriptPath === filePath &&
        typeof prevState.lastByteOffset === "number" &&
        prevState.lastByteOffset >= 0 &&
        fileSize >= prevState.lastByteOffset;

      if (canResume && prevState.lastByteOffset > 0 && typeof prevState.lastTailHex === "string") {
        const currentTailHex = readTailHex(fd, prevState.lastByteOffset);
        if (currentTailHex !== prevState.lastTailHex) {
          canResume = false;
        }
      }

      let position = canResume ? prevState.lastByteOffset : 0;
      const acc = {
        turns: canResume ? Number(prevState.cachedTurns || 0) : 0,
        contextTokens: canResume ? Number(prevState.cachedContextTokens || 0) : 0,
      };

      if (position >= fileSize) {
        return {
          turns: acc.turns,
          contextTokens: acc.contextTokens,
          nextByteOffset: position,
          tailHex: readTailHex(fd, position),
          wasReset: !canResume && Number(prevState?.lastByteOffset || 0) > 0,
        };
      }

      let nextByteOffset = position;
      let leftover = Buffer.alloc(0);
      const buf = Buffer.allocUnsafe(CHUNK_BYTES);

      while (position < fileSize) {
        const bytesRead = fs.readSync(fd, buf, 0, Math.min(CHUNK_BYTES, fileSize - position), position);
        if (bytesRead <= 0) break;
        position += bytesRead;

        const slice = buf.subarray(0, bytesRead);
        const combined = leftover.length > 0 ? Buffer.concat([leftover, slice]) : slice;

        let lineStart = 0;
        let nlIndex = combined.indexOf(0x0a, lineStart);
        while (nlIndex !== -1) {
          const lineBytes = combined.subarray(lineStart, nlIndex);
          const lineStr = lineBytes.toString("utf8").replace(/\r$/, "");
          inspectLine(lineStr, acc);
          nextByteOffset += nlIndex - lineStart + 1;
          lineStart = nlIndex + 1;
          nlIndex = combined.indexOf(0x0a, lineStart);
        }

        leftover = lineStart < combined.length ? Buffer.from(combined.subarray(lineStart)) : Buffer.alloc(0);
      }

      const tailHex = readTailHex(fd, nextByteOffset);

      // 若檔尾尚無換行符，仍納入本輪計算但不推進 nextByteOffset，確保下輪寫完後可重讀
      if (leftover.length > 0) {
        const tailAcc = { turns: acc.turns, contextTokens: acc.contextTokens };
        inspectLine(leftover.toString("utf8").replace(/\r$/, ""), tailAcc);
        return {
          turns: tailAcc.turns,
          contextTokens: tailAcc.contextTokens,
          nextByteOffset,
          tailHex,
          committedTurns: acc.turns,
          committedContextTokens: acc.contextTokens,
          wasReset: !canResume && Number(prevState?.lastByteOffset || 0) > 0,
        };
      }

      return {
        turns: acc.turns,
        contextTokens: acc.contextTokens,
        nextByteOffset,
        tailHex,
        committedTurns: acc.turns,
        committedContextTokens: acc.contextTokens,
        wasReset: !canResume && Number(prevState?.lastByteOffset || 0) > 0,
      };
    } finally {
      fs.closeSync(fd);
    }
  } catch {
    return {
      turns: Number(prevState?.cachedTurns || 0),
      contextTokens: Number(prevState?.cachedContextTokens || 0),
      nextByteOffset: Number(prevState?.lastByteOffset || 0),
      tailHex: String(prevState?.lastTailHex || ""),
    };
  }
}

function getStateFile(payload) {
  if (payload.artifactDirectoryPath) {
    return path.join(payload.artifactDirectoryPath, "scratch", ".session_health_state.json");
  }
  const convId = String(payload.conversationId || "default").replace(/[^A-Za-z0-9_-]/g, "_");
  return path.join(os.tmpdir(), `agy_session_health_${convId}.json`);
}

function loadState(stateFile) {
  try {
    if (!fs.existsSync(stateFile)) return {};
    return JSON.parse(fs.readFileSync(stateFile, "utf8")) || {};
  } catch {
    return {};
  }
}

function saveState(stateFile, state) {
  const tmpFile = `${stateFile}.${process.pid}.${Date.now()}.tmp`;
  try {
    fs.mkdirSync(path.dirname(stateFile), { recursive: true });
    fs.writeFileSync(tmpFile, JSON.stringify(state), "utf8");
    fs.renameSync(tmpFile, stateFile);
  } catch {
    try {
      if (fs.existsSync(tmpFile)) fs.unlinkSync(tmpFile);
    } catch {
      // 略過暫存清理錯誤
    }
  }
}

function evaluateLevel(turns, contextTokens, steps) {
  if (turns >= CONFIG.critTurns || contextTokens >= CONFIG.critTokens || steps >= CONFIG.critSteps) {
    return "red";
  }
  if (turns >= CONFIG.warnTurns || contextTokens >= CONFIG.warnTokens || steps >= CONFIG.warnSteps) {
    return "yellow";
  }
  return "green";
}

function formatStats(turns, contextTokens, steps) {
  const parts = [`第 ${turns} 輪`];
  if (contextTokens > 0) {
    parts.push(`對話量約 ${Math.round(contextTokens / 1000)}k tokens`);
  }
  if (steps > 0) {
    parts.push(`${steps} 步`);
  }
  return parts.join("｜");
}

function main() {
  const raw = readStdin().trim();
  if (!raw) {
    process.stdout.write("{}\n");
    return;
  }

  const payload = JSON.parse(raw);

  // 僅在每輪首次模型呼叫檢查，避免工具呼叫迴圈重複觸發
  if (typeof payload.invocationNum === "number" && payload.invocationNum > 0) {
    process.stdout.write("{}\n");
    return;
  }

  const stateFile = getStateFile(payload);
  const prev = loadState(stateFile);
  const transcriptFile = resolveTranscriptPath(payload);
  const measured = measureTranscriptIncremental(transcriptFile, prev);
  const turns = payload.lastUserInput && measured.turns === 0 ? 1 : measured.turns;
  const contextTokens = measured.contextTokens;
  const steps = Number(payload.initialNumSteps || 0);

  const cacheFields = {
    transcriptPath: transcriptFile,
    lastByteOffset: measured.nextByteOffset,
    lastTailHex: measured.tailHex || "",
    cachedTurns: measured.committedTurns ?? measured.turns,
    cachedContextTokens: measured.committedContextTokens ?? measured.contextTokens,
  };

  let compactBaseTurns = measured.wasReset ? 0 : Number(prev.compactBaseTurns || 0);
  let compactBaseSteps = measured.wasReset ? 0 : Number(prev.compactBaseSteps || 0);
  if (turns < compactBaseTurns || steps < compactBaseSteps) {
    compactBaseTurns = 0;
    compactBaseSteps = 0;
  }

  // 若使用者執行 /compact 讓 Token 大幅回落（小於前次基準的一半），同步重算輪數／步數／Token 基準避免鎖死紅燈
  const prevRefTokens = Math.max(Number(prev.lastNotifiedTokens || 0), Number(prev.lastSeenContextTokens || 0));
  const compactDetected =
    !measured.wasReset &&
    (prev.lastLevel === "red" || prev.lastLevel === "yellow") &&
    contextTokens > 0 &&
    prevRefTokens > 0 &&
    contextTokens < prevRefTokens * 0.5;

  let baseNotifiedTokens = Number(prev.lastNotifiedTokens || 0);
  let baseNotifiedTurns = Number(prev.lastNotifiedTurns || 0);
  let baseNotifiedSteps = Number(prev.lastNotifiedSteps || 0);
  if (compactDetected) {
    compactBaseTurns = turns;
    compactBaseSteps = steps;
    baseNotifiedTokens = contextTokens;
    baseNotifiedTurns = turns;
    baseNotifiedSteps = steps;
  }

  const effectiveTurns = Math.max(0, turns - compactBaseTurns);
  const effectiveSteps = Math.max(0, steps - compactBaseSteps);
  const level = evaluateLevel(effectiveTurns, contextTokens, effectiveSteps);
  const lastSeenContextTokens = contextTokens > 0 ? contextTokens : Number(prev.lastSeenContextTokens || 0);
  const baseState = {
    ...cacheFields,
    compactBaseTurns,
    compactBaseSteps,
    lastSeenContextTokens,
  };

  if (level === "green") {
    saveState(stateFile, {
      ...baseState,
      lastLevel: "green",
      lastNotifiedTurns: 0,
      lastNotifiedTokens: 0,
      lastNotifiedSteps: 0,
    });
    process.stdout.write("{}\n");
    return;
  }

  let shouldNotify = false;
  if (level === "yellow") {
    shouldNotify = prev.lastLevel !== "yellow" && prev.lastLevel !== "red";
  } else if (level === "red") {
    const deltaTurns = turns - baseNotifiedTurns;
    const deltaTokens = contextTokens - baseNotifiedTokens;
    const deltaSteps = steps - baseNotifiedSteps;
    shouldNotify =
      prev.lastLevel !== "red" ||
      deltaTurns >= CONFIG.reRemindDeltaTurns ||
      deltaTokens >= CONFIG.reRemindDeltaTokens ||
      deltaSteps >= CONFIG.reRemindDeltaSteps;
  }

  if (!shouldNotify) {
    saveState(stateFile, {
      ...prev,
      ...baseState,
      lastLevel: compactDetected ? level : prev.lastLevel,
      lastNotifiedTurns: baseNotifiedTurns,
      lastNotifiedTokens: baseNotifiedTokens,
      lastNotifiedSteps: baseNotifiedSteps,
    });
    process.stdout.write("{}\n");
    return;
  }

  saveState(stateFile, {
    ...baseState,
    lastLevel: level,
    lastNotifiedTurns: turns,
    lastNotifiedTokens: contextTokens,
    lastNotifiedSteps: steps,
    lastNotifiedAt: new Date().toISOString(),
  });

  const statsLabel = formatStats(turns, contextTokens, steps);
  const tokenK = Math.round(contextTokens / 1000);
  let systemText = "";

  if (level === "yellow") {
    systemText = `[SessionHealth:YELLOW] (${statsLabel}) turns=${turns}, contextTokens=${tokenK}k, steps=${steps}. 請在回覆最後加 1 句白話提醒：🟡 這串對話有點長了（${statsLabel}），同一個任務可以先輸入 /compact 壓縮一下；如果要做別的事，建議收尾後另開新對話。`;
  } else {
    systemText = `[SessionHealth:RED] (${statsLabel}) turns=${turns}, contextTokens=${tokenK}k, steps=${steps}. 白話分級處理：(1) 如果這階段已經告一段落或剛交付完，請在回覆後依這次的版本與修改重點擬好新、舊標題（格式：[專案名] <版本或主題>｜<重點>），用 ask_question 跳出白話選項卡片（1. 〔推薦〕更新交接檔、把這串改名，再開一個空白新對話；2. 更新交接檔、把這串改名，並開新對話自動先讀交接檔準備好；3. 只把這串對話改名，先不開新的；4. 先留這串繼續聊，不用動）。使用者選好後，在 Antigravity 環境務必透過內建終端機（如 run_command，勿用 MCP 殼層工具）執行 node "${HANDOFF_SCRIPT}"（① --old-title "..." --new-title "..."；② 再加 --prompt "..."；③ --old-title "..." --rename-only；④ 不執行），並附上 [前往新對話](conversation://<new-id>) 連結。(2) 如果手邊這步還在做、還沒告一段落，不要跳出選項卡片打斷，只在回覆最後補 1 句白話提醒：🔴 這串對話已經太長、容易變鈍（${statsLabel}），這一步做完後跟我說一聲「換新對話」，我會幫你改好標題並開一個新的接手。`;
  }

  // 嚴格對齊 Antigravity protojson schema（不使用未支援的 metadata 欄位，避免 fail-open 丟棄）
  const output = {
    injectSteps: [
      {
        systemMessage: {
          systemMessage: systemText,
        },
      },
    ],
  };

  process.stdout.write(JSON.stringify(output) + "\n");
}

try {
  main();
} catch {
  // Fail-open：任何非預期錯誤皆靜默放行，不阻斷對話
  process.stdout.write("{}\n");
}
