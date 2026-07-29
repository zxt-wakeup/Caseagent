const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { JSDOM } = require("jsdom");

const root = path.join(__dirname, "static");
const html = fs.readFileSync(path.join(root, "index.html"), "utf8");
const script = fs.readFileSync(path.join(root, "app.js"), "utf8");
const loginHtml = fs.readFileSync(path.join(root, "login.html"), "utf8");
const loginScript = fs.readFileSync(path.join(root, "login.js"), "utf8");

function session(overrides = {}) {
  const now = new Date();
  return {
    job_id: "job-1",
    submitted_at: now.toISOString(),
    updated_at: new Date(now.getTime() + 60_000).toISOString(),
    session_key: "session-1",
    app_id: "app",
    tenant_key: "tenant",
    chat_id: "chat-1",
    thread_id: "thread-1",
    operator_open_id: "user-1",
    operator_display_name: "冯毅",
    occurred_on: "2026-07-13",
    store: "001",
    material: "M1",
    anomaly: "库存异常",
    trace_target: "可用库存",
    record_type: "job",
    status: "completed",
    status_label: "已完成",
    phase: "归因完成",
    progress: 100,
    duration_seconds: 60,
    failure_reason: null,
    result: {
      reasons: "原因1：库存流水同步延迟。\n证据：目标表缺少最新批次。"
    },
    timeline_complete: true,
    events: [
      { event_id: 1, occurred_at: now.toISOString(), event_type: "submission.accepted", status: "accepted", phase: "正在启动归因任务", progress: 5, failure_reason: null },
      { event_id: 2, occurred_at: new Date(now.getTime() + 20_000).toISOString(), event_type: "codex.phase", status: "running", phase: "正在查询门店与物料对象数据", progress: 40, failure_reason: null },
      { event_id: 3, occurred_at: new Date(now.getTime() + 60_000).toISOString(), event_type: "codex.completed", status: "completed", phase: "归因完成", progress: 100, failure_reason: null }
    ],
    ...overrides
  };
}

function fixtures() {
  return {
    "/api/auth/session": { username: "admin", csrf: "csrf-test-token" },
    "/api/overview": {
      submissions_total: 3,
      submissions_today: 2,
      unique_users_today: 2,
      active_workers: 1,
      worker_limit: 8,
      range_stats: {
        "1": { task_count: 2, feishu_tasks: 1, web_tasks: 1, rejected_count: 1, rating_count: 1, average_rating: 80, terminal_count: 2, completed_count: 2, success_rate: 100, duration_count: 2, average_duration_seconds: 90 },
        "7": { task_count: 3, feishu_tasks: 2, web_tasks: 1, rejected_count: 1, rating_count: 1, average_rating: 80, terminal_count: 3, completed_count: 3, success_rate: 100, duration_count: 3, average_duration_seconds: 90 },
        "30": { task_count: 3, feishu_tasks: 2, web_tasks: 1, rejected_count: 1, rating_count: 1, average_rating: 80, terminal_count: 3, completed_count: 3, success_rate: 100, duration_count: 3, average_duration_seconds: 90 }
      },
      submission_trends: {
        "1": [{ period: new Date().toISOString(), count: 2, feishu_count: 1, web_count: 1 }],
        "7": [{ period: new Date().toISOString(), count: 3, feishu_count: 2, web_count: 1 }],
        "30": [
          { period: new Date(Date.now() - 2 * 86400000).toISOString(), count: 0, feishu_count: 0, web_count: 0 },
          { period: new Date(Date.now() - 86400000).toISOString(), count: 1, feishu_count: 0, web_count: 1 },
          { period: new Date().toISOString(), count: 2, feishu_count: 2, web_count: 0 }
        ]
      },
      hourly: []
    },
    "/api/sessions": [
      session(),
      session({
        job_id: "job-old",
        submitted_at: new Date(Date.now() - 3 * 86400000).toISOString(),
        updated_at: new Date(Date.now() - 3 * 86400000 + 120000).toISOString(),
        operator_open_id: "user-2",
        duration_seconds: 120,
        timeline_complete: false,
        events: []
      }),
      session({
        job_id: "attempt-1",
        record_type: "failed_attempt",
        status: "validation_failed",
        status_label: "表单校验失败",
        store: null,
        material: null,
        occurred_on: null,
        result: null,
        duration_seconds: 0,
        timeline_complete: false,
        events: []
      })
    ],
    "/api/users": [
      { operator_open_id: "user-1", display_name: "冯毅", submissions: 2, chat_count: 1, last_active: new Date().toISOString() },
      { operator_open_id: "user-2", submissions: 1, chat_count: 1, last_active: new Date().toISOString() }
    ],
    "/api/health": {
      gateway: { running: false, pid: null, gateway_state: "stopped", control_available: true, operation: null, platforms: { feishu: { state: "disconnected" } } },
      gateway_alert: {
        enabled: true, status: "pending", threshold_seconds: 1800, poll_seconds: 60,
        remaining_seconds: 900, last_error: null,
        rule: { id: "hermes-gateway-non-running", name: "Hermes Gateway 非运行告警", target: "Hermes Gateway", metric: "运行状态", operator: "连续非运行", threshold_minutes: 30, channel: "飞书 Webhook", webhook_configured: true, enabled: true }
      },
      workers: [],
      history: { available: true, records: 3, size_bytes: 100 },
      logs: { available: true, size_bytes: 100 },
      codex: { available: true, model: "gpt-admin" }
    },
    "/api/logs": [
      { timestamp: "2026-07-14 12:00:00,000", level: "INFO", logger: "plugin.controller", message: "任务完成" }
    ],
    "/api/alert-rules/hermes-gateway-non-running": { id: "hermes-gateway-non-running", name: "Hermes Gateway 非运行告警", target: "Hermes Gateway", metric: "运行状态", operator: "连续非运行", threshold_minutes: 45, channel: "飞书 Webhook", webhook_configured: true, enabled: true },
    "/api/sessions/job-1/codex-events": {
      job_id: "job-1", total: 2, limited: false,
      items: [
        { sequence: 1, occurred_at: new Date().toISOString(), event_type: "thread.started", item_type: null, payload: { type: "thread.started", thread_id: "thread-1" }, redaction_count: 0, truncated: false, stored_bytes: 50 },
        { sequence: 2, occurred_at: new Date().toISOString(), event_type: "item.started", item_type: "command_execution", payload: { type: "item.started", item: { type: "command_execution", command: "query --token [REDACTED:credential]" } }, redaction_count: 1, truncated: false, stored_bytes: 120 }
      ]
    },
    "/api/hermes/overview": {
      config: { model: { default: "gpt-admin" } }, gateway: { gateway_state: "running" },
      credentials: [{ name: "FEISHU_APP_ID", label: "飞书应用 ID", category: "messaging", configured: true }],
      unknown_configured_count: 0,
      skills: { total: 1, enabled: 1, items: [{ name: "feishu-user-directory", description: "Resolve names.", category: "identity", enabled: true }] },
      execution: { caseagent: "Codex CLI" }
    },
    "/api/codex/models": {
      source: "codex-bundled",
      models: [{ slug: "gpt-5.6-sol", display_name: "GPT-5.6 Sol" }, { slug: "gpt-5.6-terra", display_name: "GPT-5.6 Terra" }]
    },
    "/api/repository": {
      available: true,
      path: "caseagent",
      source: "ssh://git@172.18.254.56:221/haidilao-algo/agent/caseagent.git",
      branch: "dev_zxt",
      commit: "dcd8c55764b9",
      has_commit: true,
      dirty: false,
      changes: { total: 0, staged: 0, modified: 0, untracked: 0 },
      workers: 0,
      remotes: ["origin"],
      upstream: "origin/dev_zxt",
      ahead: 0,
      behind: 0,
      latest: { commit: "dcd8c55", subject: "Update case engine", committed_at: new Date().toISOString() },
      branches: [{ name: "dev_zxt", commit: "dcd8c55", upstream: "origin/dev_zxt", current: true }, { name: "master", commit: "b10e123", upstream: "origin/master", current: false }],
      remote_branches: ["origin/dev", "origin/dev_zxt", "origin/master"],
      remote_valid: true,
      switch_targets: [{ ref: "refs/heads/master", name: "master", kind: "local", commit: "b10e123456789012345678901234567890123456" }, { ref: "refs/remotes/origin/dev", name: "origin/dev", kind: "remote", commit: "a95fa69d0f80473de02df28c618935a391729230" }],
      actions: { clone: { allowed: false, reason: "已安装" }, fetch: { allowed: true, reason: null }, switch: { allowed: true, reason: null }, pull: { allowed: true, reason: null } }
    },
    "/api/cron/jobs": [{
      id: "cron-1",
      name: "每日供应链摘要",
      prompt: "汇总昨日供应链异常并输出摘要。",
      schedule: "0 9 * * *",
      schedule_kind: "cron",
      enabled: true,
      state: "scheduled",
      created_at: new Date().toISOString(),
      next_run_at: new Date(Date.now() + 3600000).toISOString(),
      last_run_at: null,
      last_status: null,
      last_error: null,
      deliver: "feishu",
      repeat: { times: null, completed: 0 },
      skills: [],
      model: null,
      provider: null,
      script: null,
      no_agent: false
    }],
    "/api/cron/jobs/cron-1/runs": {
      job: { id: "cron-1", name: "每日供应链摘要" },
      runs: [{ id: "2026-07-17_08-01-34", ran_at: "2026-07-17T08:01:34+08:00", status: "completed", status_label: "执行成功", result_excerpt: "已完成供应链摘要。", error: null, delivery_error: null, has_output: true, size_bytes: 1024 }]
    },
    "/api/cron/jobs/cron-1/runs/2026-07-17_08-01-34": {
      id: "2026-07-17_08-01-34", ran_at: "2026-07-17T08:01:34+08:00", status: "completed", status_label: "执行成功", result: "已完成供应链摘要。", log: "# Cron Job\n\n## Response\n\n已完成供应链摘要。", has_output: true, size_bytes: 1024, error: null, delivery_error: null
    },
    "/api/feishu/bots": {
      active: "bot-current",
      bots: [{ id: "bot-current", name: "供应链机器人", app_id: "cli_current", secret_configured: true, active: true }]
    },
    "/api/config": {
      _revision: "revision-1",
      _restart_required: false,
      model: { default: "gpt-admin" },
      display: { busy_input_mode: "queue", tool_progress: "all", tool_progress_grouping: "accumulate" },
      platforms: { feishu: { extra: {
        caseagent_enabled: true,
        caseagent_route_all_dm_messages: true,
        caseagent_answer_card: true,
        caseagent_welcome_card: false,
        caseagent_max_concurrent: 4,
        caseagent_timeout_seconds: 900,
        caseagent_progress_update_seconds: 10
      } } }
    },
    "/api/web/cases": {
      items: [{
        id: "web-0011223344556677", owner: "new.user", owner_display_name: "新用户", status: "completed",
        phase: "归因完成", progress: 100, version: 3,
        created_at: new Date().toISOString(), updated_at: new Date().toISOString(),
        completed_at: new Date().toISOString(), model: "gpt-5.6-terra", archived: false,
        duration_seconds: 75, conversation_duration_seconds: 75,
        conclusion_score: 80, conclusion_rated_at: new Date().toISOString(),
        conclusion_feedback: "希望补充关键数据来源。",
        submission: { occurred_on: "2026-07-15", store: "北京八十八店", material: "1000538", anomaly: "可用日异常", trace_target: "可用日" }, error: null
      }],
      page: { limit: 100, offset: 0, total: 1, has_more: false },
      counts: { completed: 1 }
    },
    "/api/web/cases/web-0011223344556677": {
      id: "web-0011223344556677", owner: "new.user", owner_display_name: "新用户", status: "completed", phase: "归因完成", created_at: new Date().toISOString(), archived: false,
      conclusion_score: 80, conclusion_rated_at: new Date().toISOString(),
      conclusion_feedback: "希望补充关键数据来源。",
      submission: { occurred_on: "2026-07-15", store: "北京八十八店", material: "1000538", anomaly: "可用日异常", trace_target: "可用日" },
      turns: [{
        id: "web-0011223344556677", root_id: "web-0011223344556677", turn_number: 1,
        owner: "new.user", status: "completed", phase: "归因完成", progress: 100,
        created_at: new Date().toISOString(), updated_at: new Date().toISOString(),
        completed_at: new Date().toISOString(), model: "gpt-5.6-terra", archived: false,
        codex_started_at: new Date().toISOString(), codex_completed_at: new Date().toISOString(),
        duration_seconds: 75,
        user_message: "可用日异常", event_count: 1,
        submission: { occurred_on: "2026-07-15", store: "北京八十八店", material: "1000538", anomaly: "可用日异常", trace_target: "可用日" },
        phases: [{ label: "正在查询对象数据", occurred_at: new Date().toISOString() }],
        result: { reasons: "原因1：库存同步延迟。" }, error: null
      }]
    },
    "/api/web/cases/web-0011223344556677/events": {
      items: [{ sequence: 1, occurred_at: new Date().toISOString(), event_type: "item.started", item_type: "command_execution", stored_bytes: 88, payload: { type: "item.started", item: { type: "command_execution", command: "uv run raw-query --token original-value" } } }],
      total: 1,
      limited: false
    },
    "/api/web/cases/web-0011223344556677/export": {
      schema: "caseagent.case-export.v1",
      exported_at: new Date().toISOString(),
      conversation: {
        id: "web-0011223344556677", owner: "new.user",
        submission: { occurred_on: "2026-07-15", store: "北京八十八店", material: "1000538", anomaly: "可用日异常", trace_target: "可用日" }
      },
      turns: [{
        turn_number: 1, user_message: "可用日异常",
        result: { reasons: "原因1：库存同步延迟。" },
        phases: [{ sequence: 1, label: "正在查询对象数据", occurred_at: new Date().toISOString() }],
        codex_events: {
          complete: true,
          items: [
            { event_type: "thread.started", payload: { type: "thread.started", thread_id: "thread-id" } },
            { event_type: "item.completed", payload: { type: "item.completed", item: { type: "agent_message", text: "原因1：库存同步延迟。" } } },
            { event_type: "turn.completed", payload: { type: "turn.completed", usage: { input_tokens: 100 } } }
          ]
        }
      }]
    },
    "/api/web/users": [
      { username: "new.user", display_name: "新用户", status: "pending", applied_at: "2026-07-15T08:00:00Z", reviewed_at: null, reviewed_by: null, review_note: null, last_login_at: null, submissions: 3, turns: 5, completed: 4, failed: 1, average_score: 80, average_duration_seconds: 600, rated_count: 2, latest_question: "为什么库存同步延迟？", last_active: new Date().toISOString() },
      { username: "recent.user", display_name: "最近注册用户", status: "approved", applied_at: "2026-07-16T08:00:00Z", reviewed_at: "2026-07-16T08:05:00Z", reviewed_by: "admin", review_note: "已核验", last_login_at: null, submissions: 2, turns: 2, completed: 1, failed: 0, average_score: 60, average_duration_seconds: 120, rated_count: 1, latest_question: "最近提问", last_active: new Date().toISOString() },
      { username: "old.1", display_name: "历史用户一", status: "approved", applied_at: "2026-07-14T08:00:00Z", submissions: 1, turns: 1, completed: 0, failed: 0, latest_question: "提问一" },
      { username: "old.2", display_name: "历史用户二", status: "disabled", applied_at: "2026-07-13T08:00:00Z", submissions: 1, turns: 1, completed: 0, failed: 0, latest_question: "提问二" },
      { username: "old.3", display_name: "历史用户三", status: "rejected", applied_at: "2026-07-12T08:00:00Z", submissions: 1, turns: 1, completed: 0, failed: 0, latest_question: "提问三" },
      { username: "old.4", display_name: "历史用户四", status: "approved", applied_at: "2026-07-11T08:00:00Z", submissions: 1, turns: 1, completed: 0, failed: 0, latest_question: "提问四" },
      { username: "old.5", display_name: "历史用户五", status: "approved", applied_at: "2026-07-10T08:00:00Z", submissions: 1, turns: 1, completed: 0, failed: 0, latest_question: "提问五" }
    ],
    "/api/web/users/new.user": { source: "web", user: { username: "new.user", display_name: "新用户", status: "pending", submissions: 3, turns: 5, completed: 4, failed: 1, average_score: 80, average_duration_seconds: 600, rated_count: 2, latest_question: "为什么库存同步延迟？", last_active: new Date().toISOString() }, sessions: [{ id: "web-user-session01", status: "completed", model: "gpt-test", created_at: new Date().toISOString(), submission: { store: "001", material: "M1", anomaly: "库存异常" } }] },
    "/api/users/user-1": { source: "feishu", user: { operator_open_id: "user-1", display_name: "冯毅", submissions: 2, chat_count: 1, success_rate: 100, last_active: new Date().toISOString() }, sessions: [{ job_id: "feishu-user-session", status: "completed", status_label: "已完成", model: "gpt-test", submitted_at: new Date().toISOString(), store: "001", material: "M1", anomaly: "库存异常" }] }
  };
}

async function flush() {
  await new Promise((resolve) => setTimeout(resolve, 0));
  await new Promise((resolve) => setTimeout(resolve, 0));
}

async function waitFor(check) {
  for (let attempt = 0; attempt < 20; attempt += 1) {
    if (check()) return;
    await new Promise((resolve) => setTimeout(resolve, 5));
  }
  throw new Error("condition was not met");
}

function readBlob(window, blob) {
  return new Promise((resolve, reject) => {
    const reader = new window.FileReader();
    reader.onload = () => resolve(reader.result);
    reader.onerror = reject;
    reader.readAsText(blob);
  });
}

function parseCsv(content) {
  const rows = [];
  let row = [];
  let cell = "";
  let quoted = false;
  const text = content.replace(/^\ufeff/, "");
  for (let index = 0; index < text.length; index += 1) {
    const character = text[index];
    if (character === '"') {
      if (quoted && text[index + 1] === '"') {
        cell += '"';
        index += 1;
      } else {
        quoted = !quoted;
      }
    } else if (character === "," && !quoted) {
      row.push(cell);
      cell = "";
    } else if (character === "\n" && !quoted) {
      row.push(cell);
      rows.push(row);
      row = [];
      cell = "";
    } else if (character !== "\r" || quoted) {
      cell += character;
    }
  }
  row.push(cell);
  rows.push(row);
  const headers = rows.shift();
  return rows.map((values) => Object.fromEntries(headers.map((header, index) => [header, values[index]])));
}

async function createApp() {
  const dom = new JSDOM(html, { runScripts: "outside-only", url: "http://127.0.0.1:43867/" });
  const data = fixtures();
  const requests = [];
  const intervals = [];
  const downloads = [];
  Object.defineProperty(dom.window.document, "hidden", { value: false, configurable: true });
  dom.window.Element.prototype.scrollIntoView = () => {};
  dom.window.URL.createObjectURL = (blob) => { downloads.push(blob); return `blob:test-${downloads.length}`; };
  dom.window.URL.revokeObjectURL = () => {};
  dom.window.HTMLAnchorElement.prototype.click = () => {};
  dom.window.setInterval = (callback, delay) => {
    intervals.push({ callback, delay });
    return intervals.length;
  };
  dom.window.fetch = async (url, options = {}) => {
    const parsed = new URL(url, dom.window.location.href);
    const endpoint = parsed.pathname;
    requests.push({ endpoint, search: parsed.search, options });
    if (endpoint.startsWith("/api/cron/jobs/") && options.method === "PUT") {
      const id = endpoint.split("/").at(-1);
      const job = data["/api/cron/jobs"].find((item) => item.id === id);
      Object.assign(job, JSON.parse(options.body));
      return response(job);
    }
    if (endpoint === "/api/config" && options.method === "PUT") {
      data[endpoint] = {
        ...data[endpoint],
        _revision: "revision-2",
        model: { default: JSON.parse(options.body).model }
      };
      return response({ config: data[endpoint], restart_required: true });
    }
    if (endpoint === "/api/repository/actions" && options.method === "POST") {
      const operation = JSON.parse(options.body).action;
      const command = operation === "pull"
        ? "git fetch --prune origin && git reset --hard origin/dev_zxt && git clean -fd"
        : `git ${operation}`;
      return response({ ok: true, operation, message: "Git 操作完成", command, repository: data["/api/repository"] });
    }
    if (endpoint.startsWith("/api/web/users/") && options.method === "PATCH") {
      const username = decodeURIComponent(endpoint.split("/").at(-1));
      const user = data["/api/web/users"].find((item) => item.username === username);
      Object.assign(user, JSON.parse(options.body), { reviewed_by: "admin", reviewed_at: new Date().toISOString() });
      return response(user);
    }
    const webCaseDeleteMatch = endpoint.match(/^\/api\/web\/cases\/(web-[a-f0-9]{16})$/);
    if (webCaseDeleteMatch && options.method === "DELETE") {
      const id = webCaseDeleteMatch[1];
      data["/api/web/cases"].items = data["/api/web/cases"].items.filter((item) => item.id !== id);
      delete data[endpoint];
      return response({ ok: true, deleted: true, id });
    }
    if (endpoint === "/api/cron/jobs" && options.method === "POST") {
      const job = {
        id: "cron-new", enabled: true, state: "scheduled", created_at: new Date().toISOString(),
        next_run_at: new Date(Date.now() + 7200000).toISOString(), last_run_at: null,
        last_status: null, last_error: null, repeat: { times: null, completed: 0 },
        skills: [], model: null, provider: null, script: null, no_agent: false,
        ...JSON.parse(options.body)
      };
      data["/api/cron/jobs"].unshift(job);
      return response(job, 201);
    }
    const cronActionMatch = endpoint.match(/^\/api\/cron\/jobs\/([^/]+)\/(pause|resume|trigger)$/);
    if (cronActionMatch && options.method === "POST") {
      const job = data["/api/cron/jobs"].find((item) => item.id === cronActionMatch[1]);
      if (cronActionMatch[2] === "pause") Object.assign(job, { enabled: false, state: "paused", next_run_at: null });
      if (cronActionMatch[2] === "resume") Object.assign(job, { enabled: true, state: "scheduled", next_run_at: new Date(Date.now() + 3600000).toISOString() });
      if (cronActionMatch[2] === "trigger") Object.assign(job, { enabled: true, state: "scheduled", next_run_at: new Date().toISOString() });
      return response(job);
    }
    if (endpoint.startsWith("/api/cron/jobs/") && options.method === "DELETE") {
      const id = endpoint.split("/").at(-1);
      data["/api/cron/jobs"] = data["/api/cron/jobs"].filter((item) => item.id !== id);
      return response({ ok: true, deleted: true, id });
    }
    if (endpoint.startsWith("/api/gateway/") && options.method === "POST") {
      const action = endpoint.split("/").at(-1);
      const gateway = data["/api/health"].gateway;
      if (action === "restart") {
        Object.assign(gateway, { running: true, pid: 456, gateway_state: "running", platforms: { feishu: { state: "connected" } } });
      } else {
        Object.assign(gateway, { running: false, pid: null, gateway_state: "stopped", platforms: { feishu: { state: "disconnected" } } });
      }
      gateway.operation = { id: "operation-1", action, state: "succeeded", error: null };
      return response({ operation: gateway.operation }, 202);
    }
    if (endpoint === "/api/web/cases" && (!options.method || options.method === "GET")) {
      const payload = data[endpoint];
      const limit = Number(parsed.searchParams.get("limit") || payload.page.limit);
      const offset = Number(parsed.searchParams.get("offset") || 0);
      const owner = parsed.searchParams.get("owner");
      const rating = parsed.searchParams.get("rating");
      const ratingOperator = parsed.searchParams.get("rating_operator") || "eq";
      const archived = parsed.searchParams.get("archived") || "exclude";
      const status = parsed.searchParams.get("status");
      const search = (parsed.searchParams.get("search") || "").toLowerCase();
      let items = payload.items;
      if (archived === "exclude") items = items.filter((item) => !item.archived);
      else if (archived === "only") items = items.filter((item) => item.archived);
      if (status === "active") items = items.filter((item) => ["queued", "running", "cancelling"].includes(item.status));
      else if (status === "failure") items = items.filter((item) => ["failed", "cancelled", "interrupted"].includes(item.status));
      else if (status && status !== "all") items = items.filter((item) => item.status === status);
      if (search) items = items.filter((item) => `${item.id} ${item.owner} ${item.phase} ${JSON.stringify(item.submission)}`.toLowerCase().includes(search));
      if (owner) items = items.filter((item) => item.owner === owner);
      if (rating === "unrated") items = items.filter((item) => item.conclusion_score == null);
      else if (rating && rating !== "all") {
        const score = Number(rating);
        if (ratingOperator === "gte") items = items.filter((item) => item.conclusion_score >= score);
        else if (ratingOperator === "lte") items = items.filter((item) => item.conclusion_score <= score);
        else items = items.filter((item) => item.conclusion_score === score);
      }
      return response({
        ...payload,
        items: items.slice(offset, offset + limit),
        page: {
          limit,
          offset,
          total: items.length,
          has_more: offset + limit < items.length
        }
      });
    }
    return response(data[endpoint]);
  };
  dom.window.eval(script);
  await flush();
  return { dom, data, requests, intervals, downloads };
}

function response(payload, status = 200) {
  return {
    ok: status >= 200 && status < 300,
    status,
    async json() { return payload; }
  };
}

test("initial load renders real data and range controls change metrics", async () => {
  const { dom } = await createApp();
  const document = dom.window.document;
  assert.equal(document.querySelector('[data-page="web-cases"]').classList.contains("is-active"), true);
  assert.equal(document.querySelector("#currentPage").textContent, "会话管理");
  assert.equal(document.querySelector('[href*="9119"]'), null);
  assert.match(document.querySelector("#sessionTableBody").textContent, /冯毅/);
  assert.equal(document.querySelector("#overviewSessionCount").textContent, "80分");
  assert.equal(document.querySelector("#rangeSelect").value, "30");
  assert.equal(document.querySelector("#trafficTotal").textContent, "3");
  assert.equal(document.querySelector("#trafficPeak").textContent, "2");
  assert.equal(document.querySelector("#trafficPeakLabel").textContent, "单日峰值");
  const barHeights = [...document.querySelectorAll("#trafficChart .traffic-svg-bar")]
    .map((item) => item.getAttribute("height"));
  assert.equal(new Set(barHeights).size, 3);
  assert.deepEqual(
    [...document.querySelectorAll("#trafficChart .traffic-svg-axis text")].map((item) => item.textContent),
    ["3", "2", "0"]
  );
  assert.match(document.querySelector("#trafficRangeLabel").textContent, /按日汇总/);
  assert.match(document.querySelector("#trafficRangeLabel").textContent, /过去 30 天/);
  assert.match(document.querySelector("#trafficRangeLabel").textContent, /工作台 1 个，飞书 2 个/);
  assert.equal(document.querySelector("#workerUsage").textContent, "1");
  assert.equal(document.querySelector("#workerLimit").textContent, "8");
  assert.match(document.querySelector("#overviewSessionMeta").textContent, /1 个已评分 Case · 满分 100/);
  assert.equal(document.querySelector("#overviewStatusbar").classList.contains("is-degraded"), true);
  assert.match(document.querySelector("#overviewSystemState").textContent, /需要关注/);
  assert.equal(document.querySelectorAll("#sessionTableBody tr").length, 3);
  assert.equal(document.querySelector("#healthBanner").classList.contains("is-degraded"), true);
  assert.doesNotMatch(document.querySelector("#serviceGrid").textContent, /Gateway 飞书告警/);
  assert.equal(document.querySelector('[data-alert-field="threshold"]').value, "30");

  assert.equal(document.querySelector("[data-session-source]"), null);
  assert.equal(document.querySelector("[data-user-source]"), null);
  assert.equal(document.querySelector('[data-page="sessions"]').hidden, true);
  assert.equal(document.querySelector('[data-page="users"]').hidden, true);
  document.querySelector('[data-view="sessions"]').click();
  await flush();
  assert.equal(document.querySelector('[data-page="web-cases"]').classList.contains("is-active"), true);

  const range = document.querySelector("#rangeSelect");
  range.value = "7";
  range.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  assert.equal(document.querySelector("#overviewSessionCount").textContent, "80分");
  assert.match(document.querySelector("#trafficRangeLabel").textContent, /过去 7 天/);
  assert.equal(document.querySelector("#trafficTotal").textContent, "3");
  assert.equal(document.querySelector("#trafficPeakLabel").textContent, "单日峰值");
  assert.match(document.querySelector("#trafficChart [role='img']").getAttribute("aria-label"), /过去 7 天/);

  document.querySelector('[data-view="users"]').click();
  await flush();
  assert.equal(document.querySelector('[data-page="web-users"]').classList.contains("is-active"), true);
  dom.window.close();
});

test("overview cards refresh workbench metrics on the polling interval", async () => {
  const { dom, data, intervals } = await createApp();
  const document = dom.window.document;
  data["/api/overview"].range_stats["30"] = {
    task_count: 5, feishu_tasks: 1, web_tasks: 4, rejected_count: 0,
    rating_count: 4, average_rating: 70,
    terminal_count: 4, completed_count: 3, success_rate: 75,
    duration_count: 3, average_duration_seconds: 120
  };

  intervals.find((item) => item.delay === 180000).callback();
  await flush();

  assert.equal(document.querySelector("#overviewSessionCount").textContent, "70分");
  assert.match(document.querySelector("#overviewSessionMeta").textContent, /4 个已评分 Case/);
  assert.equal(document.querySelector("#overviewSuccessRate").textContent, "75%");
  assert.equal(document.querySelector("#overviewDuration").textContent, "2m 00s");
  dom.window.close();
});

test("gateway controls require confirmation and send fixed lifecycle actions", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  dom.window.confirm = () => true;
  document.querySelector('[data-view="health"]').click();

  assert.equal(document.querySelector("#stopGateway").disabled, true);
  assert.equal(document.querySelector("#restartGateway").disabled, false);
  document.querySelector("#restartGateway").click();
  await flush();
  const restart = requests.find((item) => item.endpoint === "/api/gateway/restart");
  assert.equal(restart.options.method, "POST");
  assert.equal(restart.options.headers["X-CSRF-Token"], "csrf-test-token");
  assert.equal(restart.options.body, "{}");
  assert.match(document.querySelector("#serviceGrid").textContent, /PID 456/);
  assert.equal(document.querySelector("#stopGateway").disabled, false);

  document.querySelector("#stopGateway").click();
  await flush();
  const stop = requests.find((item) => item.endpoint === "/api/gateway/stop");
  assert.equal(stop.options.method, "POST");
  assert.equal(stop.options.headers["X-CSRF-Token"], "csrf-test-token");
  assert.match(document.querySelector("#serviceGrid").textContent, /PID 未运行/);
  dom.window.close();
});

test("gateway alert rule is maintained through the health table", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  document.querySelector('[data-view="health"]').click();
  const threshold = document.querySelector('[data-alert-field="threshold"]');
  const webhook = document.querySelector('[data-alert-field="webhook"]');
  threshold.value = "45";
  webhook.value = "https://open.feishu.cn/open-apis/bot/v2/hook/new-token";
  document.querySelector("[data-alert-rule-save]").click();
  await waitFor(() => requests.some((item) => item.endpoint === "/api/alert-rules/hermes-gateway-non-running"));

  const request = requests.find((item) => item.endpoint === "/api/alert-rules/hermes-gateway-non-running");
  assert.equal(request.options.method, "PUT");
  assert.equal(request.options.headers["X-CSRF-Token"], "csrf-test-token");
  assert.deepEqual(JSON.parse(request.options.body), {
    name: "Hermes Gateway 非运行告警",
    threshold_minutes: 45,
    enabled: true,
    webhook_url: "https://open.feishu.cn/open-apis/bot/v2/hook/new-token"
  });
  assert.doesNotMatch(document.querySelector("#alertRuleTableBody").textContent, /new-token/);
  dom.window.close();
});

test("background sessions are absent and configuration renders inside the unified shell", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  assert.equal(document.querySelector('[data-view="hermes-sessions"]'), null);
  assert.equal(document.querySelector('[data-page="hermes-sessions"]'), null);
  assert.equal(document.querySelector("#hermesDrawer"), null);
  assert.equal(requests.some((request) => request.endpoint.startsWith("/api/hermes/sessions")), false);
  assert.equal(document.querySelector('[data-view="hermes-overview"]'), null);

  document.querySelector('[data-view="config"]').click();
  await flush();
  assert.equal(document.querySelectorAll("#codexModelSelect option").length, 3);
  assert.equal(document.querySelector("#codexModelSelect").value, "gpt-admin");
  assert.match(document.querySelector("#feishuBotList").textContent, /供应链机器人/);
  assert.equal(document.querySelector("#feishuAppId").value, "cli_current");
  assert.equal(document.querySelector("#feishuAppSecret").value, "");
  assert.equal(document.querySelector("#activateFeishuBot").disabled, true);
  const modelSelect = document.querySelector("#codexModelSelect");
  modelSelect.value = "gpt-5.6-sol";
  modelSelect.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  assert.equal(document.querySelector("#saveConfig").disabled, false);
  document.querySelector("#newFeishuBot").click();
  assert.equal(document.querySelector("#feishuAppId").value, "");
  assert.equal(document.querySelector("#feishuAppSecret").type, "password");
  assert.match(document.querySelector("#feishuBotEditorTitle").textContent, /新增/);
  dom.window.close();
});

test("session drawer renders persisted Codex phases and free-text reasons", async () => {
  const { dom } = await createApp();
  const document = dom.window.document;
  document.querySelector('tr[data-session-id="job-1"]').click();

  assert.equal(document.querySelector('[data-drawer-tab="evidence"]').classList.contains("is-active"), true);
  assert.match(document.querySelector("#drawerEvidence").textContent, /库存流水同步延迟/);

  const timeline = document.querySelector("#sessionTimeline").textContent;
  assert.match(timeline, /Case 已接收/);
  assert.match(timeline, /正在查询门店与物料对象数据/);
  assert.match(timeline, /归因完成/);
  assert.ok(timeline.indexOf("Case 已接收") < timeline.indexOf("Codex 归因阶段"));

  document.querySelector('[data-drawer-tab="raw"]').click();
  await flush();
  assert.match(document.querySelector("#rawEventList").textContent, /thread.started/);
  assert.match(document.querySelector("#rawEventList").textContent, /command_execution/);
  assert.match(document.querySelector("#rawEventList").textContent, /已脱敏 1/);
  assert.equal(document.querySelectorAll("#rawEventList details").length, 0);
  assert.equal(document.querySelectorAll("#rawEventList .raw-event > pre").length, 2);
  assert.equal(document.querySelector("#copyRawEvents").disabled, false);

  const typeFilter = document.querySelector("#rawEventTypeFilter");
  typeFilter.value = "item.started";
  typeFilter.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  assert.equal(document.querySelectorAll("#rawEventList .raw-event").length, 1);
  assert.match(document.querySelector("#rawEventSummary").textContent, /1 \/ 2/);

  document.querySelector('[data-drawer-tab="evidence"]').click();
  assert.match(document.querySelector("#drawerEvidence").textContent, /库存流水同步延迟/);
  assert.match(document.querySelector("#drawerEvidence").textContent, /目标表缺少最新批次/);
  dom.window.close();
});

test("web workspace sessions are managed in a dedicated admin view", async () => {
  const { dom, data, requests } = await createApp();
  const document = dom.window.document;
  await flush();

  assert.equal(document.querySelector("#currentPage").textContent, "会话管理");
  assert.match(document.querySelector("#webCaseTableBody").textContent, /北京八十八店/);
  assert.match(document.querySelector("#webCaseTableBody").textContent, /新用户/);
  assert.match(document.querySelector("#webCaseTableBody").textContent, /80 分/);
  assert.match(document.querySelector("#webCaseTableBody").textContent, /1m 15s/);
  assert.doesNotMatch(document.querySelector("#webCaseTableBody").textContent, /new\.user/);
  assert.equal(document.querySelector("#webCompletedStat").textContent, "1");
  assert.ok(requests.some((request) => request.endpoint === "/api/web/cases"));
  assert.match(document.querySelector("#webCaseUserFilter").textContent, /新用户 \(new\.user\)/);

  const userFilter = document.querySelector("#webCaseUserFilter");
  userFilter.value = "recent.user";
  userFilter.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  await flush();
  assert.equal(document.querySelectorAll("#webCaseTableBody tr").length, 0);
  assert.ok(requests.some((request) => request.endpoint === "/api/web/cases" && request.search.includes("owner=recent.user")));

  userFilter.value = "new.user";
  userFilter.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  const ratingMode = document.querySelector("#webCaseRatingMode");
  const ratingFilter = document.querySelector("#webCaseRatingFilter");
  assert.equal(ratingFilter.hidden, true);
  ratingMode.value = "eq";
  ratingMode.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  ratingFilter.value = "80";
  ratingFilter.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  await flush();
  assert.equal(document.querySelectorAll("#webCaseTableBody tr").length, 1);
  assert.ok(requests.some((request) => request.endpoint === "/api/web/cases" && request.search.includes("owner=new.user") && request.search.includes("rating=80")));

  assert.equal(ratingFilter.hidden, false);
  ratingMode.value = "gte";
  ratingMode.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  await flush();
  assert.equal(document.querySelectorAll("#webCaseTableBody tr").length, 1);
  assert.ok(requests.some((request) => request.endpoint === "/api/web/cases" && request.search.includes("rating=80") && request.search.includes("rating_operator=gte")));

  ratingFilter.value = "60";
  ratingFilter.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  await flush();
  assert.equal(document.querySelectorAll("#webCaseTableBody tr").length, 1);

  ratingFilter.value = "100";
  ratingFilter.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  await flush();
  assert.equal(document.querySelectorAll("#webCaseTableBody tr").length, 0);

  ratingMode.value = "lte";
  ratingMode.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  ratingFilter.value = "80";
  ratingFilter.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  await flush();
  assert.equal(document.querySelectorAll("#webCaseTableBody tr").length, 1);
  assert.ok(requests.some((request) => request.endpoint === "/api/web/cases" && request.search.includes("rating=80") && request.search.includes("rating_operator=lte")));

  userFilter.value = "";
  userFilter.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  ratingMode.value = "all";
  ratingMode.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  await flush();
  assert.equal(ratingFilter.hidden, true);

  const template = data["/api/web/cases"].items[0];
  data["/api/web/cases"].items = Array.from({ length: 12 }, (_, index) => ({
    ...template,
    id: index === 0 ? template.id : `web-${String(index).padStart(16, "0")}`
  }));
  document.querySelector("#refreshWebCases").click();
  await flush();
  assert.equal(document.querySelectorAll("#webCaseTableBody tr").length, 10);
  assert.match(document.querySelector("#webCasePagination").textContent, /显示 1-10，共 12 条/);
  assert.equal(document.querySelector('#webCasePageControls [aria-current="page"]').textContent, "1");

  document.querySelector('#webCasePageControls [data-web-case-page="2"]').click();
  await flush();
  assert.equal(document.querySelectorAll("#webCaseTableBody tr").length, 2);
  assert.match(document.querySelector("#webCasePagination").textContent, /显示 11-12，共 12 条/);
  assert.equal(document.querySelector('#webCasePageControls [aria-current="page"]').textContent, "2");
  assert.ok(requests.some((request) => request.endpoint === "/api/web/cases" && request.search.includes("offset=10")));

  document.querySelector('#webCasePageControls [data-web-case-page="1"]').click();
  await flush();

  document.querySelector('[data-web-case-id="web-0011223344556677"]').click();
  await flush();
  assert.equal(document.querySelector("#webCaseDrawer").classList.contains("is-open"), true);
  assert.match(document.querySelector("#webDrawerMeta").textContent, /新用户/);
  assert.match(document.querySelector("#webDrawerMeta").textContent, /80 分 · 大幅提效/);
  assert.match(document.querySelector("#webDrawerResult").textContent, /库存同步延迟/);
  assert.match(document.querySelector("#webDrawerResult").textContent, /日期：2026-07-15/);
  assert.match(document.querySelector("#webDrawerResult").textContent, /门店：北京八十八店/);
  assert.match(document.querySelector("#webDrawerResult").textContent, /物料：1000538/);
  assert.match(document.querySelector("#webDrawerResult").textContent, /用户问题：可用日异常/);
  assert.match(document.querySelector("#webDrawerResult").textContent, /USER CASE RATING/);
  assert.match(document.querySelector("#webDrawerResult").textContent, /80 分 · 大幅提效/);
  assert.match(document.querySelector("#webDrawerTimeline").textContent, /1m 15s/);
  assert.doesNotMatch(document.querySelector("#webDrawerResult").textContent, /希望补充关键数据来源/);
  document.querySelector('[data-web-drawer-tab="feedback"]').click();
  assert.match(document.querySelector("#webDrawerFeedback").textContent, /用户对本次归因的建议/);
  assert.match(document.querySelector("#webDrawerFeedback").textContent, /希望补充关键数据来源/);
  assert.equal(document.querySelector("#archiveWebCase").hidden, false);
  document.querySelector('[data-web-drawer-tab="logs"]').click();
  await flush();
  assert.match(document.querySelector("#webLogList").textContent, /original-value/);
  assert.match(document.querySelector("#webLogSummary").textContent, /有限凭据脱敏/);
  dom.window.close();
});

test("terminal web sessions can be deleted from their table row", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  let confirmation = "";
  dom.window.confirm = (message) => { confirmation = message; return true; };

  const button = document.querySelector('[data-delete-web-case="web-0011223344556677"]');
  assert.ok(button);
  assert.equal(button.disabled, false);
  button.click();
  await waitFor(() => document.querySelectorAll("#webCaseTableBody tr").length === 0);

  const request = requests.find((item) => item.endpoint === "/api/web/cases/web-0011223344556677" && item.options.method === "DELETE");
  assert.deepEqual(JSON.parse(request.options.body), { confirm_id: "web-0011223344556677" });
  assert.match(confirmation, /全部追问轮次、阶段和原始事件/);
  assert.equal(document.querySelector("#webCaseDrawer").classList.contains("is-open"), false);
  dom.window.close();
});

test("workbench session exports include complete case content and raw logs", async () => {
  const { dom, data, downloads, requests } = await createApp();
  const document = dom.window.document;

  const lowScoreId = "web-8899aabbccddeeff";
  const summary = data["/api/web/cases"].items[0];
  data["/api/web/cases"].items.push({
    ...summary,
    id: lowScoreId,
    conclusion_score: 40
  });
  data[`/api/web/cases/${lowScoreId}/export`] = {
    ...data["/api/web/cases/web-0011223344556677/export"]
  };

  document.querySelector('[data-web-status="completed"]').click();
  const userFilter = document.querySelector("#webCaseUserFilter");
  userFilter.value = "new.user";
  userFilter.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  const search = document.querySelector("#webCaseSearch");
  search.value = "北京八十八店";
  search.dispatchEvent(new dom.window.Event("input", { bubbles: true }));
  const ratingFilter = document.querySelector("#webCaseRatingFilter");
  ratingFilter.value = "60";
  ratingFilter.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  const ratingMode = document.querySelector("#webCaseRatingMode");
  ratingMode.value = "gte";
  ratingMode.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  await flush();

  document.querySelector("#exportWebSessions").click();
  await waitFor(() => downloads.length === 1);
  assert.equal(downloads[0].type, "text/csv;charset=utf-8");
  const webExport = parseCsv(await readBlob(dom.window, downloads[0]));
  assert.equal(webExport.length, 1);
  assert.equal(webExport[0].anomaly, "可用日异常");
  assert.deepEqual(Object.keys(webExport[0]), ["occurred_on", "store", "material", "anomaly", "trace_target", "attribution_chain"]);
  const attributionChain = JSON.parse(webExport[0].attribution_chain);
  assert.equal(attributionChain[0].result.reasons, "原因1：库存同步延迟。");
  assert.equal(attributionChain[0].completion_chain.phases[0], "正在查询对象数据");
  assert.equal(attributionChain[0].completion_chain.events[0].item.type, "agent_message");
  assert.equal(webExport[0].owner, undefined);
  assert.equal(webExport[0].exported_at, undefined);
  assert.ok(requests.some((request) => request.endpoint === "/api/web/cases"
    && request.search.includes("limit=100")
    && request.search.includes("status=completed")
    && request.search.includes("owner=new.user")
    && request.search.includes(`search=${encodeURIComponent("北京八十八店")}`)
    && request.search.includes("rating=60")
    && request.search.includes("rating_operator=gte")));

  document.querySelector('[data-web-case-id="web-0011223344556677"]').click();
  await flush();
  document.querySelector("#exportWebCase").click();
  await waitFor(() => downloads.length === 2);
  assert.equal(downloads[1].type, "text/csv;charset=utf-8");
  const [singleCase] = parseCsv(await readBlob(dom.window, downloads[1]));
  const singleCaseChain = JSON.parse(singleCase.attribution_chain);
  assert.equal(singleCase.store, "北京八十八店");
  assert.equal(singleCaseChain[0].question, "可用日异常");
  assert.equal(singleCaseChain[0].completion_chain.complete, true);
  dom.window.close();
});

test("user management handles workbench approvals", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  document.querySelector('[data-view="users"]').click();
  await flush();

  assert.equal(document.querySelector("#currentPage").textContent, "用户管理");
  assert.match(document.querySelector("#webUserTableBody").textContent, /新用户/);
  assert.equal(document.querySelector("#pendingWebUsers").textContent, "1");
  assert.equal(document.querySelectorAll("#webUserTableBody tr").length, 4);
  assert.equal(document.querySelector("#webUserPageNumber").textContent, "1 / 2");
  assert.match(document.querySelector("#webUserTableBody tr:first-child").textContent, /最近注册用户/);
  assert.match(document.querySelector("#webUserStatsTableBody tr:first-child").textContent, /新用户/);
  assert.equal(document.querySelectorAll("#webUserStatsTableBody tr").length, 6);
  assert.match(document.querySelector("#webUserStatsTableBody tr:first-child").textContent, /80 分/);
  assert.match(document.querySelector("#webUserStatsTableBody tr:first-child").textContent, /10m 00s/);
  assert.doesNotMatch(document.querySelector("#webUserStatsTableBody tr:first-child").textContent, /为什么库存同步延迟/);
  assert.equal(document.querySelector("#webUserStatsPageNumber").textContent, "1 / 2");
  document.querySelector("#webUserStatsNextPage").click();
  assert.equal(document.querySelectorAll("#webUserStatsTableBody tr").length, 1);
  assert.equal(document.querySelector("#webUserStatsPageNumber").textContent, "2 / 2");
  document.querySelector("#webUserStatsPrevPage").click();
  document.querySelector("#webUserNextPage").click();
  assert.equal(document.querySelectorAll("#webUserTableBody tr").length, 3);
  assert.equal(document.querySelector("#webUserPageNumber").textContent, "2 / 2");
  document.querySelector("#webUserPrevPage").click();
  assert.match(document.querySelector("#webUserStatsTableBody").textContent, /5/);
  document.querySelector('[data-user-detail-source="web"][data-user-detail-id="new.user"]').click();
  await flush();
  assert.equal(document.querySelector("#userDetailDrawer").classList.contains("is-open"), true);
  assert.match(document.querySelector("#userDetailMeta").textContent, /Case 数量3/);
  assert.match(document.querySelector("#userDetailMeta").textContent, /平均分80 分/);
  document.querySelector("#closeUserDetail").click();
  document.querySelector('[data-review-user="new.user"][data-review-status="approved"]').click();
  await flush();
  assert.ok(requests.some((request) => request.endpoint === "/api/web/users/new.user" && request.options.method === "PATCH"));
  assert.match(document.querySelector("#webUserTableBody").textContent, /已通过/);
  dom.window.close();
});

test("cron view manages Hermes jobs with authenticated mutations", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  dom.window.confirm = () => true;
  document.querySelector('[data-view="cron"]').click();
  await flush();

  assert.equal(document.querySelector("#currentPage").textContent, "定时任务");
  assert.match(document.querySelector("#cronJobList").textContent, /每日供应链摘要/);
  assert.match(document.querySelector("#cronJobList").textContent, /0 9 \* \* \*/);
  assert.equal(document.querySelector("#cronActiveMetric").textContent, "1");
  assert.match(document.querySelector("#cronRuntimeNotice").textContent, /Gateway 未运行/);

  document.querySelector('[data-cron-history="cron-1"]').click();
  await waitFor(() => /执行成功/.test(document.querySelector("#cronRunList").textContent));
  await waitFor(() => /已完成供应链摘要/.test(document.querySelector("#cronRunDetail").textContent));
  assert.equal(document.querySelector("#cronHistoryPanel").hidden, false);
  assert.match(document.querySelector("#cronRunDetail").textContent, /查看完整执行日志/);

  document.querySelector("#cronName").value = "每小时状态";
  document.querySelector("#cronSchedule").value = "every 1h";
  document.querySelector("#cronPrompt").value = "输出当前系统状态。";
  document.querySelector("#cronDeliver").value = "local";
  document.querySelector("#cronForm").dispatchEvent(new dom.window.Event("submit", { bubbles: true, cancelable: true }));
  await waitFor(() => requests.some((item) => item.endpoint === "/api/cron/jobs" && item.options.method === "POST"));
  await flush();

  const createRequest = requests.find((item) => item.endpoint === "/api/cron/jobs" && item.options.method === "POST");
  assert.equal(createRequest.options.headers["X-CSRF-Token"], "csrf-test-token");
  assert.deepEqual(JSON.parse(createRequest.options.body), {
    name: "每小时状态", schedule: "every 1h", prompt: "输出当前系统状态。", deliver: "local"
  });
  assert.match(document.querySelector("#cronJobList").textContent, /每小时状态/);

  document.querySelector('[data-cron-action="pause"][data-cron-id="cron-new"]').click();
  await flush();
  const pauseRequest = requests.find((item) => item.endpoint === "/api/cron/jobs/cron-new/pause");
  assert.equal(pauseRequest.options.method, "POST");
  assert.equal(pauseRequest.options.headers["X-CSRF-Token"], "csrf-test-token");
  assert.match(document.querySelector('[data-cron-job-id="cron-new"]').textContent, /已暂停/);

  document.querySelector('[data-cron-action="trigger"][data-cron-id="cron-new"]').click();
  await flush();
  const triggerRequest = requests.find((item) => item.endpoint === "/api/cron/jobs/cron-new/trigger");
  assert.equal(triggerRequest.options.headers["X-CSRF-Token"], "csrf-test-token");
  dom.window.close();
});

test("repository view updates the current branch and sends controlled Git actions", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  dom.window.confirm = () => true;
  document.querySelector('[data-view="repository"]').click();
  await flush();

  assert.equal(document.querySelector("#repositoryBranch").textContent, "dev_zxt");
  assert.equal(document.querySelector("#currentPage").textContent, "版本管理");
  assert.match(document.querySelector("#repositoryUpstream").textContent, /origin\/dev_zxt/);
  assert.equal(document.querySelector("#repositoryBranchSelect").disabled, false);
  assert.match(document.querySelector("#repositoryBranchSelect").textContent, /origin\/dev/);
  assert.equal(document.querySelector("#pullRepository").textContent, "更新当前分支");
  assert.equal(document.querySelector("#repositoryRemoteBadge").textContent, "可更新");

  document.querySelector("#pullRepository").click();
  await flush();
  const request = requests.find((item) => item.endpoint === "/api/repository/actions");
  assert.equal(request.options.method, "POST");
  assert.equal(request.options.headers["X-CSRF-Token"], "csrf-test-token");
  assert.deepEqual(JSON.parse(request.options.body), { action: "pull" });
  assert.match(document.querySelector("#repositoryActivity").textContent, /Git 操作完成 · git fetch --prune origin/);

  const branchSelect = document.querySelector("#repositoryBranchSelect");
  branchSelect.value = "refs/remotes/origin/dev";
  branchSelect.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  document.querySelector("#switchRepositoryBranch").click();
  await flush();
  const switchRequest = requests.filter((item) => item.endpoint === "/api/repository/actions")[1];
  assert.deepEqual(JSON.parse(switchRequest.options.body), {
    action: "switch",
    ref: "refs/remotes/origin/dev",
    commit: "a95fa69d0f80473de02df28c618935a391729230"
  });
  dom.window.close();
});

test("repository view does not offer installation for a missing repository", async () => {
  const { dom, data } = await createApp();
  const document = dom.window.document;
  dom.window.confirm = () => true;
  data["/api/repository"] = {
    available: false,
    installable: true,
    path: "caseagent",
    source: "ssh://git@172.18.254.56:221/haidilao-algo/agent/caseagent.git",
    workers: 0,
    message: "CaseAgent 尚未安装",
    actions: { clone: { allowed: true, reason: null }, fetch: { allowed: false, reason: "请先克隆" }, switch: { allowed: false, reason: "请先克隆" }, pull: { allowed: false, reason: "请先克隆" } }
  };
  document.querySelector('[data-view="repository"]').click();
  await flush();

  assert.equal(document.querySelector("#pullRepository").hidden, true);
  assert.equal(document.querySelector("#cloneRepository"), null);
  assert.equal(document.querySelector("#fetchRepository"), null);
  dom.window.close();
});

test("repository view allows remote updates to overwrite local changes", async () => {
  const { dom, data } = await createApp();
  const document = dom.window.document;
  let confirmation = "";
  dom.window.confirm = (message) => { confirmation = message; return true; };
  data["/api/repository"].dirty = true;
  data["/api/repository"].changes = { total: 3, staged: 0, modified: 2, untracked: 1 };
  document.querySelector('[data-view="repository"]').click();
  await flush();

  assert.equal(document.querySelector("#repositoryBranchSelect").disabled, false);
  assert.equal(document.querySelector("#pullRepository").disabled, false);
  assert.match(document.querySelector("#repositorySwitchReason").textContent, /3 项本地修改会保留/);
  assert.match(document.querySelector("#repositoryGuard strong").textContent, /远端版本覆盖/);
  assert.match(document.querySelector("#repositoryPullReason").textContent, /删除未跟踪文件/);
  document.querySelector("#pullRepository").click();
  await flush();
  assert.match(confirmation, /本地提交、已跟踪修改和未跟踪文件都会被永久覆盖/);
  dom.window.close();
});

test("config save sends a revision and preserves edits made while saving", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  const input = document.querySelector('[name="concurrency"]');
  input.value = "5";
  input.dispatchEvent(new dom.window.Event("input", { bubbles: true }));
  assert.equal(document.querySelector("#saveConfig").disabled, false);

  document.querySelector("#saveConfig").click();
  await flush();
  const request = requests.find((item) => item.options.method === "PUT");
  assert.equal(request.options.headers["If-Match"], '"revision-1"');
  assert.equal(request.options.headers["X-CSRF-Token"], "csrf-test-token");
  assert.equal(JSON.parse(request.options.body).model, "gpt-admin");
  assert.equal(JSON.parse(request.options.body).caseagent_max_concurrent, 5);
  assert.equal(JSON.parse(request.options.body).caseagent_timeout_seconds, 900);
  assert.equal(JSON.parse(request.options.body).busy_input_mode, "queue");
  assert.equal(document.querySelector("#saveConfig").disabled, true);
  assert.match(document.querySelector("#saveState").textContent, /当前有效配置已加载/);
  assert.equal(document.querySelector("#configRestartNotice").hidden, false);
  assert.equal(document.querySelector("#restartConfigGateway").disabled, false);
  dom.window.close();
});

test("dirty config is not overwritten by background refresh", async () => {
  const { dom, data, intervals, requests } = await createApp();
  const document = dom.window.document;
  document.querySelector('[data-view="config"]').click();
  await flush();
  const input = document.querySelector('[name="concurrency"]');
  input.value = "5";
  input.dispatchEvent(new dom.window.Event("input", { bubbles: true }));
  data["/api/config"] = { ...data["/api/config"], _revision: "external", model: { default: "external-edit" } };

  intervals.find((item) => item.delay === 5000).callback();
  await waitFor(() => requests.filter((item) => item.endpoint === "/api/config").length >= 3);
  await flush();
  assert.equal(input.value, "5");

  document.querySelector("#resetConfig").click();
  assert.equal(document.querySelector('[name="model"]').value, "external-edit");
  assert.equal(input.value, "4");
  dom.window.close();
});

test("login form submits credentials and displays authentication errors", async () => {
  const dom = new JSDOM(loginHtml, { runScripts: "outside-only", url: "http://127.0.0.1:43867/login.html" });
  let submitted = null;
  dom.window.fetch = async (url, options) => {
    submitted = JSON.parse(options.body);
    return response({ error: "用户名或密码错误" }, 401);
  };
  dom.window.eval(loginScript);
  dom.window.document.querySelector("#loginPassword").value = "wrong";
  dom.window.document.querySelector("#loginForm").dispatchEvent(new dom.window.Event("submit", { bubbles: true, cancelable: true }));
  await flush();

  assert.deepEqual(submitted, { username: "admin", password: "wrong" });
  assert.equal(dom.window.document.querySelector("#loginError").hidden, false);
  assert.match(dom.window.document.querySelector("#loginError").textContent, /用户名或密码错误/);
  assert.equal(dom.window.document.querySelector("#loginSubmit").disabled, false);
  dom.window.close();
});
