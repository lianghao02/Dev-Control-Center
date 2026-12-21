#!/usr/bin/env node
import fs from "node:fs";
import http from "node:http";
import https from "node:https";

const DEFAULT_OLD_TAG = "handed-off";
const DEFAULT_TIMEOUT_MS = 10000;
const LOOPBACK_HOSTS = new Set(["127.0.0.1", "localhost", "::1"]);

function printHelp() {
  const lines = [
    "用法：node session-handoff.mjs [選項]",
    "",
    "選項：",
    "  --old-title <標題>        舊（當前）對話的新標題",
    "  --new-title <標題>        新對話標題（未指定 --rename-only 時必填）",
    "  --rename-only             僅改名目前對話，不建立新對話",
    "  --no-rename               不改名目前對話，僅建立新對話",
    "  --prompt <文字>           新對話初始 Prompt（預設省略，建立空對話）",
    "  --prompt-file <路徑>      從 UTF-8 檔案讀取新對話初始 Prompt",
    "  --model <模型>            指定新對話模型（如 flash / pro / 模型 ID）",
    "  --old-tag <標籤>          為舊對話補上標籤（預設：handed-off，保留既有標籤）",
    "  --no-old-tag              不為舊對話加標籤",
    "  --new-tag <標籤>          為新對話加上標籤（可重複指定或以逗號分隔）",
    "  --archive-old             順便封存舊對話（預設不封存，保留側邊欄回查）",
    "  --conversation-id <ID>    指定舊對話 ID（預設讀 ANTIGRAVITY_CONVERSATION_ID）",
    "  --project-id <ID>         指定新對話專案 ID（預設讀 ANTIGRAVITY_PROJECT_ID）",
    "  --timeout <毫秒>          API 逾時時間（預設 10000ms）",
    "  --dry-run                 僅預覽請求內容，不實際呼叫 API",
    "  --json                    以純 JSON 格式輸出結果",
    "  -h, --help                顯示說明",
  ];
  process.stdout.write(lines.join("\n") + "\n");
}

function parseArgs(argv) {
  const opts = {
    oldTitle: "",
    newTitle: "",
    renameOnly: false,
    noRename: false,
    prompt: "",
    promptFile: "",
    model: "",
    oldTag: DEFAULT_OLD_TAG,
    noOldTag: false,
    newTags: [],
    archiveOld: false,
    conversationId: process.env.ANTIGRAVITY_CONVERSATION_ID || "",
    projectId: process.env.ANTIGRAVITY_PROJECT_ID || "",
    timeoutMs: DEFAULT_TIMEOUT_MS,
    dryRun: false,
    json: false,
    help: false,
  };

  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    const nextValue = () => {
      if (i + 1 >= argv.length) {
        throw new Error(`選項 ${arg} 缺少參數值`);
      }
      i += 1;
      return argv[i];
    };

    switch (arg) {
      case "-h":
      case "--help":
        opts.help = true;
        break;
      case "--old-title":
        opts.oldTitle = nextValue().trim();
        break;
      case "--new-title":
        opts.newTitle = nextValue().trim();
        break;
      case "--rename-only":
        opts.renameOnly = true;
        break;
      case "--no-rename":
        opts.noRename = true;
        break;
      case "--prompt":
        opts.prompt = nextValue();
        break;
      case "--prompt-file":
        opts.promptFile = nextValue();
        break;
      case "--model":
        opts.model = nextValue().trim();
        break;
      case "--old-tag":
        opts.oldTag = nextValue().trim();
        break;
      case "--no-old-tag":
        opts.noOldTag = true;
        break;
      case "--new-tag": {
        const raw = nextValue();
        for (const t of raw.split(",").map((s) => s.trim()).filter(Boolean)) {
          if (!opts.newTags.includes(t)) opts.newTags.push(t);
        }
        break;
      }
      case "--archive-old":
        opts.archiveOld = true;
        break;
      case "--conversation-id":
        opts.conversationId = nextValue().trim();
        break;
      case "--project-id":
        opts.projectId = nextValue().trim();
        break;
      case "--timeout": {
        const ms = Number(nextValue().trim());
        if (!Number.isFinite(ms) || ms <= 0) {
          throw new Error("--timeout 必須為正整數毫秒");
        }
        opts.timeoutMs = Math.floor(ms);
        break;
      }
      case "--dry-run":
        opts.dryRun = true;
        break;
      case "--json":
        opts.json = true;
        break;
      default:
        throw new Error(`未知選項：${arg}`);
    }
  }

  return opts;
}

function parseAddress(rawAddress) {
  const normalized = /^[a-zA-Z][a-zA-Z0-9+.-]*:\/\//.test(rawAddress)
    ? rawAddress
    : `http://${rawAddress}`;
  const url = new URL(normalized);
  if (url.protocol !== "http:" && url.protocol !== "https:") {
    throw new Error(`不支援的 ConversationService 協定：${url.protocol}`);
  }
  const hostname = url.hostname.replace(/^\[|\]$/g, "").toLowerCase();
  if (!LOOPBACK_HOSTS.has(hostname)) {
    throw new Error(`拒絕連線至非本機 loopback 位址：${hostname}（僅允許 127.0.0.1 / localhost / ::1）`);
  }
  const defaultPort = url.protocol === "https:" ? 443 : 80;
  return {
    protocol: url.protocol,
    hostname,
    port: url.port ? Number(url.port) : defaultPort,
  };
}

function callConversationService(address, csrfToken, method, payload, timeoutMs = DEFAULT_TIMEOUT_MS) {
  return new Promise((resolve, reject) => {
    const { protocol, hostname, port } = parseAddress(address);
    const transport = protocol === "https:" ? https : http;
    const bodyText = JSON.stringify(payload);
    const bodyBytes = Buffer.from(bodyText, "utf8");

    const req = transport.request(
      {
        hostname,
        port,
        path: `/product.v1.ConversationService/${method}`,
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Content-Length": bodyBytes.length,
          "Connect-Protocol-Version": "1",
          "x-antigravity-csrf-token": csrfToken,
        },
        timeout: timeoutMs,
      },
      (res) => {
        const chunks = [];
        res.on("data", (chunk) => chunks.push(chunk));
        res.on("end", () => {
          const text = Buffer.concat(chunks).toString("utf8");
          const status = res.statusCode || 0;
          if (status < 200 || status >= 300) {
            reject(new Error(`ConversationService/${method} 失敗（HTTP ${status}）：${text.slice(0, 300)}`));
            return;
          }
          if (!text.trim()) {
            resolve({});
            return;
          }
          try {
            resolve(JSON.parse(text));
          } catch (err) {
            reject(new Error(`ConversationService/${method} 回傳非 JSON：${err.message}`));
          }
        });
      }
    );

    req.on("timeout", () => {
      req.destroy(new Error(`ConversationService/${method} 逾時（>${timeoutMs}ms）`));
    });
    req.on("error", (err) => {
      reject(new Error(`無法連線至 Antigravity ConversationService（${method}）：${err.message}`));
    });

    req.write(bodyBytes);
    req.end();
  });
}

function mergeTags(existingTags, tagToAdd) {
  const result = Array.isArray(existingTags)
    ? existingTags.map((t) => String(t).trim()).filter(Boolean)
    : [];
  if (tagToAdd && !result.includes(tagToAdd)) {
    result.push(tagToAdd);
  }
  return result;
}

async function main() {
  const opts = parseArgs(process.argv.slice(2));
  if (opts.help) {
    printHelp();
    return;
  }

  if (opts.renameOnly && opts.noRename) {
    throw new Error("--rename-only 與 --no-rename 不可同時指定");
  }

  const shouldRename = !opts.noRename;
  const shouldCreate = !opts.renameOnly;

  if (shouldRename && !opts.oldTitle) {
    throw new Error("改名舊對話時必須指定 --old-title");
  }
  if (shouldCreate && !opts.newTitle) {
    throw new Error("建立新對話時必須指定 --new-title（若只需改名請加 --rename-only）");
  }

  let initialPrompt = opts.prompt;
  if (opts.promptFile) {
    initialPrompt = fs.readFileSync(opts.promptFile, "utf8").trim();
  }

  const address = process.env.ANTIGRAVITY_LS_ADDRESS || "";
  const csrfToken = process.env.ANTIGRAVITY_CSRF_TOKEN || "";

  if (!opts.dryRun && (!address || !csrfToken)) {
    throw new Error(
      "目前環境未提供 Antigravity 對話管理 API（缺少 ANTIGRAVITY_LS_ADDRESS 或 ANTIGRAVITY_CSRF_TOKEN）；若在 Codex 環境請維持 HANDOFF.md 手動交接。"
    );
  }

  if (shouldRename && !opts.conversationId) {
    throw new Error("缺少舊對話 ID（ANTIGRAVITY_CONVERSATION_ID 未設定且未傳入 --conversation-id）");
  }

  const plan = {
    dryRun: opts.dryRun,
    oldConversation: null,
    newConversation: null,
  };

  let existingOldConv = null;
  if (!opts.dryRun && opts.conversationId && (shouldRename || shouldCreate)) {
    try {
      const resp = await callConversationService(
        address,
        csrfToken,
        "GetConversation",
        { conversationId: opts.conversationId },
        opts.timeoutMs
      );
      existingOldConv = resp?.conversation || resp || null;
    } catch (err) {
      // 讀取失敗時明確警告並降級：不覆寫既有 tags，不阻斷主流程
      process.stderr.write(
        `[session-handoff] 警告：無法讀取舊對話資訊（${err.message}），將略過舊標籤合併與 environmentId 自動繼承。\n`
      );
      existingOldConv = null;
    }
  }

  // 先建立新對話並驗證取得有效 ID，成功後再改名／封存舊對話，避免半殘狀態
  if (shouldCreate) {
    const resolvedProjectId = opts.projectId || existingOldConv?.metadata?.projectId || "";
    const resolvedEnvId =
      resolvedProjectId &&
      existingOldConv?.metadata?.projectId === resolvedProjectId &&
      existingOldConv?.metadata?.environmentId
        ? existingOldConv.metadata.environmentId
        : "";

    const createPayload = {
      title: opts.newTitle,
    };
    if (resolvedProjectId) {
      createPayload.projectId = resolvedProjectId;
      if (resolvedEnvId) {
        createPayload.environmentId = resolvedEnvId;
      }
    }
    if (opts.model) {
      createPayload.model = opts.model;
    }
    if (opts.newTags.length > 0) {
      createPayload.tags = opts.newTags;
    }
    if (initialPrompt && initialPrompt.trim()) {
      createPayload.prompt = [{ text: initialPrompt.trim() }];
    }

    if (opts.dryRun) {
      plan.newConversation = {
        request: createPayload,
      };
    } else {
      const created = await callConversationService(
        address,
        csrfToken,
        "CreateConversation",
        createPayload,
        opts.timeoutMs
      );
      const conv = created?.conversation || created || {};
      const newId = String(conv.id || "").trim();
      if (!newId) {
        throw new Error("CreateConversation 回傳缺少新對話 ID，已中止後續改名以免狀態不一致");
      }
      plan.newConversation = {
        id: newId,
        title: conv.annotations?.title || opts.newTitle,
        projectId: conv.metadata?.projectId || resolvedProjectId || "",
        warmStarted: Boolean(createPayload.prompt),
        link: `conversation://${newId}`,
      };
    }
  }

  if (shouldRename) {
    const annotations = { title: opts.oldTitle };
    if (!opts.noOldTag && opts.oldTag) {
      if (opts.dryRun) {
        annotations.tags = [opts.oldTag];
      } else if (existingOldConv) {
        annotations.tags = mergeTags(existingOldConv.annotations?.tags, opts.oldTag);
      }
    }
    if (opts.archiveOld) {
      annotations.archived = true;
    }

    const updatePayload = {
      conversationId: opts.conversationId,
      annotations,
    };

    if (opts.dryRun) {
      plan.oldConversation = {
        id: opts.conversationId,
        request: updatePayload,
      };
    } else {
      try {
        const updated = await callConversationService(
          address,
          csrfToken,
          "UpdateConversation",
          updatePayload,
          opts.timeoutMs
        );
        const conv = updated?.conversation || updated || {};
        plan.oldConversation = {
          id: conv.id || opts.conversationId,
          title: conv.annotations?.title || opts.oldTitle,
          tags: conv.annotations?.tags || annotations.tags || [],
          archived: Boolean(conv.annotations?.archived ?? opts.archiveOld),
        };
      } catch (err) {
        if (plan.newConversation?.id) {
          throw new Error(
            `新對話已建立（${plan.newConversation.link}），但舊對話改名失敗（${err.message}）；請勿重試開新對話，改用 --rename-only 補改舊標題`
          );
        }
        throw err;
      }
    }
  }

  if (opts.json || opts.dryRun) {
    process.stdout.write(JSON.stringify(plan, null, 2) + "\n");
    return;
  }

  const output = [];
  if (plan.oldConversation) {
    const tagNote =
      plan.oldConversation.tags && plan.oldConversation.tags.length > 0
        ? `（標籤：${plan.oldConversation.tags.join(", ")}）`
        : "";
    output.push(`舊對話已改名：${plan.oldConversation.title}${tagNote}`);
  }
  if (plan.newConversation) {
    const modeLabel = plan.newConversation.warmStarted ? "已預送接手 Prompt" : "空對話待命";
    output.push(`新對話已建立：${plan.newConversation.title}（${modeLabel}）`);
    if (plan.newConversation.link) {
      output.push(`新對話連結：[前往新對話](${plan.newConversation.link})`);
    }
  }
  process.stdout.write(output.join("\n") + "\n");
}

main().catch((err) => {
  process.stderr.write(`[session-handoff] 錯誤：${err.message}\n`);
  process.exit(1);
});
