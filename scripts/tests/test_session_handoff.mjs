#!/usr/bin/env node
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, "..", "..");
const handoffScript = path.join(repoRoot, "configs", "hooks", "session-handoff.mjs");
const guardScript = path.join(repoRoot, "configs", "hooks", "session-health-guard.mjs");

function runNode(scriptPath, args = [], { env = {}, stdin = "" } = {}) {
  return new Promise((resolve, reject) => {
    const child = spawn(process.execPath, [scriptPath, ...args], {
      env: {
        PATH: process.env.PATH,
        SystemRoot: process.env.SystemRoot,
        TEMP: process.env.TEMP,
        TMP: process.env.TMP,
        ...env,
      },
      stdio: ["pipe", "pipe", "pipe"],
    });
    const outChunks = [];
    const errChunks = [];
    child.stdout.on("data", (d) => outChunks.push(d));
    child.stderr.on("data", (d) => errChunks.push(d));
    child.on("error", reject);
    child.on("close", (code) => {
      resolve({
        status: code,
        stdout: Buffer.concat(outChunks).toString("utf8"),
        stderr: Buffer.concat(errChunks).toString("utf8"),
      });
    });
    if (stdin) {
      child.stdin.write(stdin, "utf8");
    }
    child.stdin.end();
  });
}

async function withMockConversationServer(fn) {
  const requests = [];
  const state = {
    oldConversation: {
      id: "old-conv-123",
      metadata: {
        projectId: "proj-abc",
        environmentId: "env-xyz",
      },
      annotations: {
        title: "舊標題",
        tags: ["priority"],
        archived: false,
      },
    },
    createdCount: 0,
  };

  const server = http.createServer((req, res) => {
    const chunks = [];
    req.on("data", (c) => chunks.push(c));
    req.on("end", () => {
      const rawBody = Buffer.concat(chunks).toString("utf8");
      const body = rawBody ? JSON.parse(rawBody) : {};
      requests.push({
        url: req.url,
        method: req.method,
        csrf: req.headers["x-antigravity-csrf-token"],
        protocol: req.headers["connect-protocol-version"],
        body,
      });

      if (req.headers["x-antigravity-csrf-token"] !== "test-secret-token") {
        res.writeHead(403, { "Content-Type": "application/json" });
        res.end(JSON.stringify({ error: "invalid csrf" }));
        return;
      }

      if (req.url === "/product.v1.ConversationService/GetConversation") {
        res.writeHead(200, { "Content-Type": "application/json" });
        res.end(JSON.stringify(state.oldConversation));
        return;
      }

      if (req.url === "/product.v1.ConversationService/UpdateConversation") {
        const next = {
          ...state.oldConversation,
          annotations: {
            ...state.oldConversation.annotations,
            ...body.annotations,
          },
        };
        state.oldConversation = next;
        res.writeHead(200, { "Content-Type": "application/json" });
        res.end(JSON.stringify(next));
        return;
      }

      if (req.url === "/product.v1.ConversationService/CreateConversation") {
        state.createdCount += 1;
        const created = {
          id: `new-conv-${state.createdCount}`,
          metadata: {
            projectId: body.projectId || "",
            environmentId: body.environmentId || "",
            tags: body.tags || [],
          },
          annotations: {
            title: body.title || "",
            tags: body.tags || [],
            archived: false,
          },
        };
        res.writeHead(200, { "Content-Type": "application/json" });
        res.end(JSON.stringify({ conversation: created }));
        return;
      }

      res.writeHead(404, { "Content-Type": "application/json" });
      res.end(JSON.stringify({ error: "not found" }));
    });
  });

  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const addr = server.address();
  const baseAddress = `127.0.0.1:${addr.port}`;

  try {
    await fn({ baseAddress, requests, state });
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
}

async function testSessionHandoff() {
  // 1. 預設模式：改名舊對話（保留原標籤並補 handed-off、不封存）+ 建立同專案空新對話
  await withMockConversationServer(async ({ baseAddress, requests }) => {
    const res = await runNode(
      handoffScript,
      [
        "--old-title",
        "[00_Dev] v1.8.0｜安裝包升級與驗證",
        "--new-title",
        "[00_Dev] v1.8.0｜後續微調與比對",
      ],
      {
        env: {
          ANTIGRAVITY_LS_ADDRESS: baseAddress,
          ANTIGRAVITY_CSRF_TOKEN: "test-secret-token",
          ANTIGRAVITY_CONVERSATION_ID: "old-conv-123",
          ANTIGRAVITY_PROJECT_ID: "proj-abc",
        },
      }
    );

    assert.equal(res.status, 0, `stderr: ${res.stderr}`);
    assert.match(res.stdout, /舊對話已改名：\[00_Dev\] v1\.8\.0｜安裝包升級與驗證/);
    assert.match(res.stdout, /新對話已建立：\[00_Dev\] v1\.8\.0｜後續微調與比對（空對話待命）/);
    assert.match(res.stdout, /\[前往新對話\]\(conversation:\/\/new-conv-1\)/);

    assert.equal(requests.length, 3);
    assert.equal(requests[0].url, "/product.v1.ConversationService/GetConversation");
    assert.equal(requests[1].url, "/product.v1.ConversationService/CreateConversation");
    assert.equal(requests[1].body.projectId, "proj-abc");
    assert.equal(requests[1].body.environmentId, "env-xyz");
    assert.equal(requests[1].body.prompt, undefined);
    assert.equal(requests[2].url, "/product.v1.ConversationService/UpdateConversation");
    assert.deepEqual(requests[2].body.annotations.tags, ["priority", "handed-off"]);
    assert.equal(requests[2].body.annotations.archived, undefined);
  });

  // 1b. --no-rename 仍須呼叫 GetConversation 並繼承 environmentId
  await withMockConversationServer(async ({ baseAddress, requests }) => {
    const res = await runNode(
      handoffScript,
      ["--no-rename", "--new-title", "[00_Dev] 僅開新對話"],
      {
        env: {
          ANTIGRAVITY_LS_ADDRESS: baseAddress,
          ANTIGRAVITY_CSRF_TOKEN: "test-secret-token",
          ANTIGRAVITY_CONVERSATION_ID: "old-conv-123",
          ANTIGRAVITY_PROJECT_ID: "proj-abc",
        },
      }
    );
    assert.equal(res.status, 0, `stderr: ${res.stderr}`);
    assert.equal(requests.length, 2);
    assert.equal(requests[0].url, "/product.v1.ConversationService/GetConversation");
    assert.equal(requests[1].url, "/product.v1.ConversationService/CreateConversation");
    assert.equal(requests[1].body.environmentId, "env-xyz");
  });

  // 1c. CreateConversation 失敗時不可提前改名／封存舊對話
  {
    const calls = [];
    const failServer = http.createServer((req, res) => {
      calls.push(req.url);
      if (req.url === "/product.v1.ConversationService/GetConversation") {
        res.writeHead(200, { "Content-Type": "application/json" });
        res.end(JSON.stringify({ id: "old-conv-123", metadata: { projectId: "proj-abc" }, annotations: { tags: [] } }));
        return;
      }
      if (req.url === "/product.v1.ConversationService/CreateConversation") {
        res.writeHead(500, { "Content-Type": "application/json" });
        res.end(JSON.stringify({ error: "create failed" }));
        return;
      }
      res.writeHead(200, { "Content-Type": "application/json" });
      res.end(JSON.stringify({}));
    });
    await new Promise((resolve) => failServer.listen(0, "127.0.0.1", resolve));
    const addr = failServer.address();
    try {
      const res = await runNode(
        handoffScript,
        ["--old-title", "舊標題", "--new-title", "新標題", "--archive-old"],
        {
          env: {
            ANTIGRAVITY_LS_ADDRESS: `127.0.0.1:${addr.port}`,
            ANTIGRAVITY_CSRF_TOKEN: "test-secret-token",
            ANTIGRAVITY_CONVERSATION_ID: "old-conv-123",
            ANTIGRAVITY_PROJECT_ID: "proj-abc",
          },
        }
      );
      assert.notEqual(res.status, 0);
      assert.ok(!calls.includes("/product.v1.ConversationService/UpdateConversation"), "建立新對話失敗不應呼叫 UpdateConversation");
    } finally {
      await new Promise((resolve) => failServer.close(resolve));
    }
  }

  // 2. 熱機模式（--prompt-file + --archive-old + --json）
  await withMockConversationServer(async ({ baseAddress, requests }) => {
    const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "agy-handoff-test-"));
    const promptFile = path.join(tmpDir, "prompt.txt");
    fs.writeFileSync(promptFile, "請先讀取 AGENTS.md 與 HANDOFF.md，準備接手後續微調。", "utf8");

    try {
      const res = await runNode(
        handoffScript,
        [
          "--old-title",
          "[00_Dev] v1.8.0｜收尾",
          "--new-title",
          "[00_Dev] v1.8.0｜接手熱機",
          "--prompt-file",
          promptFile,
          "--archive-old",
          "--json",
        ],
        {
          env: {
            ANTIGRAVITY_LS_ADDRESS: baseAddress,
            ANTIGRAVITY_CSRF_TOKEN: "test-secret-token",
            ANTIGRAVITY_CONVERSATION_ID: "old-conv-123",
            ANTIGRAVITY_PROJECT_ID: "proj-abc",
          },
        }
      );

      assert.equal(res.status, 0, `stderr: ${res.stderr}`);
      const parsed = JSON.parse(res.stdout);
      assert.equal(parsed.oldConversation.archived, true);
      assert.equal(parsed.newConversation.warmStarted, true);
      assert.equal(parsed.newConversation.link, "conversation://new-conv-1");
      assert.deepEqual(requests[1].body.prompt, [
        { text: "請先讀取 AGENTS.md 與 HANDOFF.md，準備接手後續微調。" },
      ]);
    } finally {
      fs.rmSync(tmpDir, { recursive: true, force: true });
    }
  });

  // 3. 僅改名模式（--rename-only）不建立新對話
  await withMockConversationServer(async ({ baseAddress, requests }) => {
    const res = await runNode(
      handoffScript,
      ["--rename-only", "--old-title", "[00_Dev] 僅整理標題"],
      {
        env: {
          ANTIGRAVITY_LS_ADDRESS: baseAddress,
          ANTIGRAVITY_CSRF_TOKEN: "test-secret-token",
          ANTIGRAVITY_CONVERSATION_ID: "old-conv-123",
        },
      }
    );

    assert.equal(res.status, 0, `stderr: ${res.stderr}`);
    assert.equal(requests.length, 2);
    assert.equal(requests[1].url, "/product.v1.ConversationService/UpdateConversation");
  });

  // 4. Dry-run 模式零網路呼叫且不外洩 CSRF token
  await withMockConversationServer(async ({ baseAddress, requests }) => {
    const res = await runNode(
      handoffScript,
      [
        "--dry-run",
        "--old-title",
        "[00_Dev] 預覽舊標題",
        "--new-title",
        "[00_Dev] 預覽新標題",
      ],
      {
        env: {
          ANTIGRAVITY_LS_ADDRESS: baseAddress,
          ANTIGRAVITY_CSRF_TOKEN: "do-not-leak-csrf",
          ANTIGRAVITY_CONVERSATION_ID: "old-conv-123",
          ANTIGRAVITY_PROJECT_ID: "proj-abc",
        },
      }
    );

    assert.equal(res.status, 0, `stderr: ${res.stderr}`);
    assert.equal(requests.length, 0);
    assert.doesNotMatch(res.stdout, /do-not-leak-csrf/);
    const plan = JSON.parse(res.stdout);
    assert.equal(plan.dryRun, true);
    assert.equal(plan.oldConversation.request.annotations.title, "[00_Dev] 預覽舊標題");
    assert.equal(plan.newConversation.request.title, "[00_Dev] 預覽新標題");
  });

  // 5. 缺少 Antigravity 環境變數（模擬 Codex 環境）優雅報錯
  const codexRes = await runNode(handoffScript, [
    "--old-title",
    "[00_Dev] 舊標題",
    "--new-title",
    "[00_Dev] 新標題",
  ]);
  assert.notEqual(codexRes.status, 0);
  assert.match(codexRes.stderr, /ANTIGRAVITY_LS_ADDRESS/);

  // 6. 非 loopback 位址一律拒絕連線（防 CSRF Token 外洩）
  for (const badAddr of ["http://evil.example.com:8080", "127.0.0.1.evil.com:8080", "http://192.168.1.10:8080"]) {
    const ssrfRes = await runNode(
      handoffScript,
      ["--rename-only", "--old-title", "[00_Dev] 測試"],
      {
        env: {
          ANTIGRAVITY_LS_ADDRESS: badAddr,
          ANTIGRAVITY_CSRF_TOKEN: "never-leak-token",
          ANTIGRAVITY_CONVERSATION_ID: "old-conv-123",
        },
      }
    );
    assert.notEqual(ssrfRes.status, 0, `預期拒絕 ${badAddr}`);
    assert.match(ssrfRes.stderr, /loopback/);
    assert.doesNotMatch(ssrfRes.stderr, /never-leak-token/);
  }
}

async function testSessionHealthGuard() {
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "agy-health-test-"));
  try {
    const logsDir = path.join(tmpDir, ".system_generated", "logs");
    fs.mkdirSync(logsDir, { recursive: true });
    const transcript = path.join(logsDir, "transcript.jsonl");

    // Green: 2 輪 / 20k tokens / 150 步（校準後不應因 150 步過早誤報）
    fs.writeFileSync(
      transcript,
      [
        JSON.stringify({ type: "USER_INPUT" }),
        JSON.stringify({ type: "PLANNER_RESPONSE", input_tokens: 10000, cache_read_tokens: 10000 }),
        JSON.stringify({ type: "USER_INPUT" }),
      ].join("\n") + "\n",
      "utf8"
    );
    const greenRes = await runNode(guardScript, [], {
      stdin: JSON.stringify({
        conversationId: "test-green",
        artifactDirectoryPath: tmpDir,
        invocationNum: 0,
        initialNumSteps: 150,
      }),
    });
    assert.equal(greenRes.status, 0);
    assert.deepEqual(JSON.parse(greenRes.stdout), {});

    // Yellow: 160k tokens
    fs.writeFileSync(
      transcript,
      [
        JSON.stringify({ type: "USER_INPUT" }),
        JSON.stringify({ type: "PLANNER_RESPONSE", input_tokens: 10000, cache_read_tokens: 150000 }),
      ].join("\n") + "\n",
      "utf8"
    );
    const yellowRes = await runNode(guardScript, [], {
      stdin: JSON.stringify({
        conversationId: "test-yellow",
        artifactDirectoryPath: tmpDir,
        invocationNum: 0,
        initialNumSteps: 40,
      }),
    });
    assert.equal(yellowRes.status, 0);
    const yellowOut = JSON.parse(yellowRes.stdout);
    const yellowMsg = yellowOut.injectSteps[0].systemMessage.systemMessage;
    assert.match(yellowMsg, /\[SessionHealth:YELLOW\]/);
    assert.doesNotMatch(yellowMsg, /ask_question/);

    // Red: 260k tokens -> 應含 ask_question 與動態解析之 session-handoff.mjs 路徑
    fs.writeFileSync(
      transcript,
      [
        JSON.stringify({ type: "USER_INPUT" }),
        JSON.stringify({ type: "PLANNER_RESPONSE", input_tokens: 10000, cache_read_tokens: 250000 }),
      ].join("\n") + "\n",
      "utf8"
    );
    const redRes = await runNode(guardScript, [], {
      stdin: JSON.stringify({
        conversationId: "test-red",
        artifactDirectoryPath: tmpDir,
        invocationNum: 0,
        initialNumSteps: 90,
      }),
    });
    assert.equal(redRes.status, 0);
    const redOut = JSON.parse(redRes.stdout);
    const redMsg = redOut.injectSteps[0].systemMessage.systemMessage;
    assert.match(redMsg, /\[SessionHealth:RED\]/);
    assert.match(redMsg, /ask_question/);
    assert.match(redMsg, /對話量約/);
    assert.match(redMsg, /〔推薦〕/);
    assert.doesNotMatch(redMsg, /\(Recommended\)/);
    assert.ok(redMsg.includes(handoffScript), `預期紅燈訊息包含 ${handoffScript}`);

    // 增量讀取驗證：附加 1 筆新 USER_INPUT（不重讀舊行）+ /compact Token 回落後再增長應重提醒
    fs.appendFileSync(
      transcript,
      [
        JSON.stringify({ type: "USER_INPUT" }),
        JSON.stringify({ type: "PLANNER_RESPONSE", input_tokens: 10000, cache_read_tokens: 30000 }),
      ].join("\n") + "\n",
      "utf8"
    );
    const afterCompactRes = await runNode(guardScript, [], {
      stdin: JSON.stringify({
        conversationId: "test-red",
        artifactDirectoryPath: tmpDir,
        invocationNum: 0,
        initialNumSteps: 95,
      }),
    });
    assert.deepEqual(JSON.parse(afterCompactRes.stdout), {});

    // 狀態檔應記錄 lastByteOffset，且不因增量漏數或重複計數；再漲回 260k 應觸發紅燈重提醒
    fs.appendFileSync(
      transcript,
      [
        JSON.stringify({ type: "USER_INPUT" }),
        JSON.stringify({ type: "PLANNER_RESPONSE", input_tokens: 10000, cache_read_tokens: 250000 }),
      ].join("\n") + "\n",
      "utf8"
    );
    const regrowRes = await runNode(guardScript, [], {
      stdin: JSON.stringify({
        conversationId: "test-red",
        artifactDirectoryPath: tmpDir,
        invocationNum: 0,
        initialNumSteps: 100,
      }),
    });
    const regrowOut = JSON.parse(regrowRes.stdout);
    assert.match(regrowOut.injectSteps[0].systemMessage.systemMessage, /\[SessionHealth:RED\]/);
    assert.match(regrowOut.injectSteps[0].systemMessage.systemMessage, /turns=3/);

    // Red deltaSteps 重提醒驗證（同一對話增加 >= 200 步應再次提醒）
    const redSkipRes = await runNode(guardScript, [], {
      stdin: JSON.stringify({
        conversationId: "test-red",
        artifactDirectoryPath: tmpDir,
        invocationNum: 0,
        initialNumSteps: 140,
      }),
    });
    assert.deepEqual(JSON.parse(redSkipRes.stdout), {});

    const redReRemindRes = await runNode(guardScript, [], {
      stdin: JSON.stringify({
        conversationId: "test-red",
        artifactDirectoryPath: tmpDir,
        invocationNum: 0,
        initialNumSteps: 310,
      }),
    });
    const redReRemindOut = JSON.parse(redReRemindRes.stdout);
    assert.match(redReRemindOut.injectSteps[0].systemMessage.systemMessage, /\[SessionHealth:RED\]/);

    // 26 輪以上執行 /compact：同步重算輪數／步數基準，不鎖死紅燈
    const compactTmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "agy-health-compact-"));
    try {
      const compactLogs = path.join(compactTmpDir, ".system_generated", "logs");
      fs.mkdirSync(compactLogs, { recursive: true });
      const compactTranscript = path.join(compactLogs, "transcript.jsonl");
      const lines = [];
      for (let i = 0; i < 26; i += 1) {
        lines.push(JSON.stringify({ type: "USER_INPUT" }));
      }
      lines.push(JSON.stringify({ type: "PLANNER_RESPONSE", input_tokens: 10000, cache_read_tokens: 250000 }));
      fs.writeFileSync(compactTranscript, lines.join("\n") + "\n", "utf8");

      const hitRed = await runNode(guardScript, [], {
        stdin: JSON.stringify({ conversationId: "test-compact", artifactDirectoryPath: compactTmpDir, invocationNum: 0, initialNumSteps: 500 }),
      });
      assert.match(JSON.parse(hitRed.stdout).injectSteps[0].systemMessage.systemMessage, /\[SessionHealth:RED\]/);

      fs.appendFileSync(compactTranscript, JSON.stringify({ type: "PLANNER_RESPONSE", input_tokens: 10000, cache_read_tokens: 30000 }) + "\n", "utf8");
      const postCompact = await runNode(guardScript, [], {
        stdin: JSON.stringify({ conversationId: "test-compact", artifactDirectoryPath: compactTmpDir, invocationNum: 0, initialNumSteps: 502 }),
      });
      assert.deepEqual(JSON.parse(postCompact.stdout), {}, "執行 /compact 後不應因滿 25 輪鎖死紅燈");

      fs.appendFileSync(compactTranscript, [
        JSON.stringify({ type: "USER_INPUT" }),
        JSON.stringify({ type: "PLANNER_RESPONSE", input_tokens: 10000, cache_read_tokens: 40000 }),
      ].join("\n") + "\n", "utf8");
      const nextTurnAfterCompact = await runNode(guardScript, [], {
        stdin: JSON.stringify({ conversationId: "test-compact", artifactDirectoryPath: compactTmpDir, invocationNum: 0, initialNumSteps: 510 }),
      });
      assert.deepEqual(JSON.parse(nextTurnAfterCompact.stdout), {}, "/compact 後下一輪應維持綠燈");
      const savedState = JSON.parse(fs.readFileSync(path.join(compactTmpDir, "scratch", ".session_health_state.json"), "utf8"));
      assert.equal(savedState.compactBaseTurns, 26);
      assert.equal(savedState.compactBaseSteps, 502);
    } finally {
      fs.rmSync(compactTmpDir, { recursive: true, force: true });
    }
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
}

await testSessionHandoff();
await testSessionHealthGuard();
process.stdout.write("PASS: test_session_handoff (11/11 checks passed)\n");
