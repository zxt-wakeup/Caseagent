const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const { JSDOM } = require("jsdom");

const html = fs.readFileSync(path.join(__dirname, "static", "index.html"), "utf8");
const script = fs.readFileSync(path.join(__dirname, "static", "app.js"), "utf8");

function response(payload, status = 200) {
  return { ok: status >= 200 && status < 300, status, async json() { return payload; } };
}

function completedJob(reasons = "原因1：库存同步延迟。") {
  return {
    id: "web-0011223344556677", status: "completed", phase: "归因完成",
    progress: 100, version: 3, created_at: new Date().toISOString(),
    updated_at: new Date().toISOString(), completed_at: new Date().toISOString(),
    model: "gpt-5.6-terra", reasoning_effort: "high", archived: false,
    submission: { occurred_on: "2026-07-15", store: "001", material: "M1", anomaly: "库存异常", trace_target: "可用库存" },
    phases: [{ label: "正在查询对象数据", occurred_at: new Date().toISOString() }],
    result: { reasons }, error: null
  };
}

async function flush() {
  await new Promise((resolve) => setTimeout(resolve, 0));
  await new Promise((resolve) => setTimeout(resolve, 0));
}

async function createApp(reasons, historyJobs) {
  const dom = new JSDOM(html, { runScripts: "outside-only", url: "http://127.0.0.1:43868/" });
  const requests = [];
  const job = completedJob(reasons);
  const turns = [job];
  Object.defineProperty(dom.window.document, "hidden", { value: false, configurable: true });
  dom.window.requestAnimationFrame = (callback) => callback();
  dom.window.confirm = () => true;
  dom.window.navigator.clipboard = { writeText: async (text) => { dom.window.__copiedText = text; } };
  dom.window.fetch = async (url, options = {}) => {
    const parsed = new URL(url, dom.window.location.href);
    requests.push({ endpoint: parsed.pathname, options });
    if (parsed.pathname === "/api/auth/session") return response({ username: "caseuser", csrf: "csrf-web", feishu_bound: true, feishu_name: "测试用户" });
    if (parsed.pathname === "/api/health/ready") return response({ ready: true });
    if (parsed.pathname === "/api/cases" && (options.method || "GET") === "GET") {
      const items = historyJobs || [job];
      return response({ items: items.map((item) => ({ ...item, phases: undefined, result: undefined })), page: { total: items.length }, counts: { completed: items.length } });
    }
    if (parsed.pathname === "/api/manual-review/options") return response({
      problem_types: ["数据问题", "策略问题", "系统问题"],
      historical_options: ["是", "否"],
      handlers: [{ name: "冯毅", open_id: "ou_handler" }]
    });
    if (parsed.pathname === `/api/cases/${job.id}/rating` && options.method === "POST") {
      const rating = JSON.parse(options.body);
      job.conclusion_score = rating.score;
      job.conclusion_feedback = rating.feedback || null;
      job.conclusion_rated_at = new Date().toISOString();
      return response(job);
    }
    if (parsed.pathname === `/api/cases/${job.id}/manual-review` && options.method === "POST") return response({ instance_code: "approval-1", created: true }, 201);
    if (parsed.pathname === `/api/cases/${job.id}/conversation`) return response({ id: job.id, submission: job.submission, status: turns.at(-1).status, phase: turns.at(-1).phase, conclusion_score: job.conclusion_score ?? null, conclusion_rated_at: job.conclusion_rated_at ?? null, turns });
    if (parsed.pathname === `/api/cases/${job.id}/events`) return response({ items: [{ sequence: 1, occurred_at: job.created_at, event_type: "thread.started", item_type: null, payload: { type: "thread.started", thread_id: "raw-thread" } }], total: 1, limited: false });
    if (parsed.pathname === `/api/cases/${job.id}/followups` && options.method === "POST") {
      const followup = { ...job, id: "web-aabbccddeeff0022", root_id: job.id, parent_id: job.id, turn_number: 2, user_message: JSON.parse(options.body).message, status: "waiting", phase: "追问已排队", progress: 0, event_count: 0, result: null, phases: [] };
      turns.push(followup);
      return response(followup, 201);
    }
    if (parsed.pathname === "/api/cases/web-aabbccddeeff0022/events") return response({ items: [], total: 0, limited: false });
    if (parsed.pathname === `/api/cases/${job.id}`) return response(job);
    if (parsed.pathname === "/api/cases" && options.method === "POST") {
      return response({ ...job, id: "web-aabbccddeeff0011", status: "running", phase: "正在启动归因任务", progress: 10, version: 1, result: null, phases: [] }, 201);
    }
    return response({ error: "not found" }, 404);
  };
  dom.window.eval(script);
  await flush();
  return { dom, requests };
}

test("workspace loads persisted history and opens completed result", async () => {
  const { dom } = await createApp();
  const document = dom.window.document;
  assert.match(document.querySelector("#caseHistory").textContent, /001 · M1/);
  assert.equal(document.querySelector("#serviceStatus").textContent, "CaseAgent 服务就绪");
  assert.equal(document.querySelector("#logoutButton"), null);
  assert.equal(document.querySelector("#accountName").textContent, "caseuser");
  assert.match(document.querySelector("#accountIdentity").textContent, /测试用户 · 飞书已绑定/);
  assert.ok(document.querySelector("#accountName").closest(".case-sidebar"));
  assert.equal(document.querySelector(".case-topbar").lastElementChild.id, "codexToggle");

  document.querySelector('[data-job-id="web-0011223344556677"]').click();
  await flush();
  assert.match(document.querySelector("#messageList").textContent, /库存同步延迟/);
  assert.match(document.querySelector("#messageList").textContent, /重新分析/);
  assert.match(document.querySelector("#messageList").textContent, /人工排查/);
  assert.doesNotMatch(document.querySelector("#messageList").textContent, /移除记录/);
  assert.match(document.querySelector("#codexSidebarBody").textContent, /raw-thread/);
  assert.equal(document.querySelectorAll("#messageList details").length, 0);
  assert.match(document.querySelector("#codexLogCount").textContent, /1 条事件/);
  assert.equal(document.querySelector("#caseForm").classList.contains("followup-mode"), true);
  dom.window.close();
});

test("history sessions can be collapsed by group or all at once", async () => {
  const { dom } = await createApp();
  const document = dom.window.document;
  const groupToggle = document.querySelector("[data-history-group]");
  const groupItemsId = groupToggle.getAttribute("aria-controls");

  assert.equal(groupToggle.getAttribute("aria-expanded"), "true");
  assert.match(groupToggle.textContent, /今天/);
  assert.equal(document.querySelector(`#${groupItemsId}`).hidden, false);

  groupToggle.click();
  assert.equal(document.querySelector("[data-history-group]").getAttribute("aria-expanded"), "false");
  assert.equal(document.querySelector(`#${groupItemsId}`).hidden, true);
  assert.equal(document.querySelector("#toggleHistory").textContent, "全部展开");

  document.querySelector("#toggleHistory").click();
  assert.equal(document.querySelector("[data-history-group]").getAttribute("aria-expanded"), "true");
  assert.equal(document.querySelector(`#${groupItemsId}`).hidden, false);
  assert.match(dom.window.localStorage.getItem("caseagent-history-groups"), /today/);
  dom.window.close();
});

test("older history groups start collapsed when there are many sessions", async () => {
  const historyJobs = Array.from({ length: 11 }, (_value, index) => ({
    ...completedJob(),
    id: `web-history-${index}`,
    created_at: new Date(Date.now() - (index < 2 ? 0 : 10 * 86400000)).toISOString()
  }));
  const { dom } = await createApp(undefined, historyJobs);
  const document = dom.window.document;
  const today = document.querySelector('[data-history-group="today"]');
  const earlier = document.querySelector('[data-history-group="earlier"]');

  assert.equal(document.querySelectorAll("[data-job-id]").length, 11);
  assert.equal(today.getAttribute("aria-expanded"), "true");
  assert.equal(earlier.getAttribute("aria-expanded"), "false");
  assert.equal(document.querySelector(`#${earlier.getAttribute("aria-controls")}`).hidden, true);
  dom.window.close();
});

test("copy conclusion uses the loaded conversation result", async () => {
  const reasons = "原因1：库存同步延迟。";
  const { dom } = await createApp(reasons);
  const document = dom.window.document;

  document.querySelector('[data-job-id="web-0011223344556677"]').click();
  await flush();
  document.querySelector('[data-copy-result="web-0011223344556677"]').click();
  await flush();

  assert.equal(dom.window.__copiedText, reasons);
  assert.match(document.querySelector("#toast").textContent, /归因结论已复制/);
  dom.window.close();
});

test("copy conclusion falls back when clipboard permission is denied", async () => {
  const reasons = "原因1：库存同步延迟。";
  const { dom } = await createApp(reasons);
  const document = dom.window.document;
  dom.window.navigator.clipboard.writeText = async () => { throw new Error("NotAllowedError"); };
  let fallbackCopy = null;
  document.execCommand = (command) => {
    const textarea = [...document.querySelectorAll("textarea")].find((item) => item.readOnly && item.style.position === "fixed");
    fallbackCopy = command === "copy" ? textarea?.value : null;
    return command === "copy";
  };

  document.querySelector('[data-job-id="web-0011223344556677"]').click();
  await flush();
  document.querySelector('[data-copy-result="web-0011223344556677"]').click();
  await flush();

  assert.equal(fallbackCopy, reasons);
  assert.match(document.querySelector("#toast").textContent, /归因结论已复制/);
  dom.window.close();
});

test("attribution log is collapsed by default and can be toggled", async () => {
  const { dom } = await createApp();
  const document = dom.window.document;
  const sidebar = document.querySelector("#codexSidebar");
  const toggle = document.querySelector("#codexToggle");

  assert.equal(sidebar.hidden, true);
  assert.equal(sidebar.hasAttribute("inert"), true);
  assert.equal(toggle.getAttribute("aria-expanded"), "false");

  toggle.click();
  assert.equal(sidebar.hidden, false);
  assert.equal(sidebar.hasAttribute("inert"), false);
  assert.equal(toggle.getAttribute("aria-expanded"), "true");
  assert.equal(document.querySelector(".workspace-shell").classList.contains("logs-open"), true);

  document.querySelector("#codexClose").click();
  assert.equal(sidebar.hidden, true);
  assert.equal(toggle.getAttribute("aria-expanded"), "false");
  dom.window.close();
});

test("completed conclusions render markdown without executing raw html", async () => {
  const markdown = [
    "## 归因结论",
    "",
    "**主因**：库存同步延迟。",
    "",
    "- 已核验对象库存",
    "- 查看 [证据](https://example.com/evidence)",
    "- [危险链接](javascript:alert(1))",
    "",
    "| 状态 | 说明 |",
    "| --- | --- |",
    "| 已确认 | 同步批次滞后 |",
    "",
    "<img src=x onerror=alert(1)>"
  ].join("\n");
  const { dom } = await createApp(markdown);
  const document = dom.window.document;
  document.querySelector('[data-job-id="web-0011223344556677"]').click();
  await flush();

  const result = document.querySelector(".result-copy");
  assert.equal(result.querySelector("h2").textContent, "归因结论");
  assert.equal(result.querySelector("strong").textContent, "主因");
  assert.equal(result.querySelectorAll("li").length, 3);
  assert.equal(result.querySelector("table td").textContent, "已确认");
  assert.equal(result.querySelector("a").getAttribute("rel"), "noopener noreferrer");
  assert.equal(result.querySelectorAll("a").length, 1);
  assert.equal(result.querySelector("img"), null);
  assert.match(result.textContent, /<img src=x onerror=alert\(1\)>/);
  dom.window.close();
});

test("a completed conversation can be rated once from the case footer", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  document.querySelector('[data-job-id="web-0011223344556677"]').click();
  await flush();

  assert.equal(document.querySelectorAll(".conversation-rating").length, 1);
  assert.equal(document.querySelectorAll(".analysis-card .conversation-rating").length, 0);
  assert.match(document.querySelector(".conversation-rating-intro").textContent, /本次归因是否已经解决问题/);
  assert.doesNotMatch(document.querySelector(".conversation-rating-intro").textContent, /继续追问/);
  document.querySelector("[data-open-conversation-rating]").click();
  const form = document.querySelector(".conversation-rating-form");
  assert.equal(form.hidden, false);
  assert.equal(form.querySelectorAll('.rating-choice input[name="score"]').length, 6);
  assert.equal(form.querySelector('.rating-choice input[name="score"]').required, true);
  assert.equal(form.querySelector('[type="submit"]').disabled, true);
  assert.match(form.textContent, /100完全正确结论准确、证据充分，可以直接采用/);
  assert.match(form.textContent, /0完全无关答非所问，与当前问题无关/);
  form.dispatchEvent(new dom.window.Event("submit", { bubbles: true, cancelable: true }));
  await flush();
  assert.equal(requests.some((item) => item.endpoint.endsWith("/rating")), false);
  assert.match(document.querySelector("#toast").textContent, /请先选择评分/);
  const feedback = form.querySelector('textarea[name="feedback"]');
  assert.equal(feedback.maxLength, 2000);
  assert.match(form.textContent, /你的吐槽，就是优化清单/);
  assert.doesNotMatch(form.textContent, /选填/);
  assert.match(feedback.placeholder, /尽管吐槽，也欢迎支招/);
  feedback.value = "希望补充关键数据来源和计算口径。";
  const input = form.querySelector('input[value="80"]');
  input.checked = true;
  input.dispatchEvent(new dom.window.Event("change", { bubbles: true }));
  form.dispatchEvent(new dom.window.Event("submit", { bubbles: true, cancelable: true }));
  await flush();

  const request = requests.find((item) => item.endpoint.endsWith("/rating"));
  assert.deepEqual(JSON.parse(request.options.body), {
    score: 80,
    feedback: "希望补充关键数据来源和计算口径。"
  });
  assert.equal(request.options.headers["X-CSRF-Token"], "csrf-web");
  assert.equal(document.querySelectorAll(".conversation-rating").length, 1);
  assert.match(document.querySelector(".conversation-rating-intro").textContent, /本次 Case 已评价 · 大幅提效/);
  assert.match(document.querySelector(".rating-feedback-summary").textContent, /关键数据来源和计算口径/);
  assert.match(document.querySelector("#toast").textContent, /Case 已评价为 80 分/);
  assert.equal(document.querySelector("#caseForm").classList.contains("closed-mode"), true);
  assert.equal(document.querySelector("#anomaly").disabled, true);
  assert.equal(document.querySelector("[data-retry-job]"), null);
  assert.match(document.querySelector("#messageList").textContent, /人工排查/);
  assert.match(document.querySelector("#caseClosed").textContent, /本次 Case 已结束/);
  assert.match(document.querySelector("#composerNote").textContent, /已完成评价并关闭/);
  document.querySelector("#caseForm").dispatchEvent(new dom.window.Event("submit", { bubbles: true, cancelable: true }));
  await flush();
  assert.equal(requests.some((item) => item.endpoint.endsWith("/followups")), false);
  dom.window.close();
});

test("followup clears input and reuses locked case context", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  document.querySelector('[data-job-id="web-0011223344556677"]').click();
  await flush();
  assert.equal(document.querySelector("#analysisModeTag").textContent, "快速模式");
  assert.equal(document.querySelector("#executionMode").textContent, "快速模式");
  document.querySelector("#anomaly").value = "为什么只有这家门店受影响？";
  document.querySelector("#caseForm").dispatchEvent(new dom.window.Event("submit", { bubbles: true, cancelable: true }));
  await flush();

  const request = requests.find((item) => item.endpoint.endsWith("/followups"));
  assert.deepEqual(JSON.parse(request.options.body), {
    message: "为什么只有这家门店受影响？",
    model: "gpt-5.6-terra",
    reasoning_effort: "high"
  });
  assert.equal(document.querySelector("#anomaly").value, "");
  assert.equal(document.querySelector("#analysisModeTag").textContent, "核验模式");
  assert.match(document.querySelector("#activeContext").textContent, /001 · M1/);
  assert.equal(document.querySelector("#caseForm").classList.contains("followup-mode"), true);
  assert.equal(document.querySelector("#codexLogTurn").value, "web-aabbccddeeff0022");
  assert.match(document.querySelector("#codexSidebarBody").textContent, /追问正在排队/);
  assert.equal(document.querySelector(".conversation-rating"), null);
  dom.window.close();
});

test("explicit deep followup opts into Sol exploration", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  document.querySelector('[data-job-id="web-0011223344556677"]').click();
  await flush();
  document.querySelector("#anomaly").value = "请全面核验所有可能的业务链路";
  document.querySelector("#caseForm").dispatchEvent(new dom.window.Event("submit", { bubbles: true, cancelable: true }));
  await flush();

  const request = requests.find((item) => item.endpoint.endsWith("/followups"));
  assert.deepEqual(JSON.parse(request.options.body), {
    message: "请全面核验所有可能的业务链路",
    model: "gpt-5.6-sol",
    reasoning_effort: "high"
  });
  dom.window.close();
});

test("retry submits immediately and switches raw log turn", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  document.querySelector('[data-job-id="web-0011223344556677"]').click();
  await flush();
  document.querySelector('[data-retry-job="web-0011223344556677"]').click();
  await flush();

  const retryRequest = requests.find((item) => item.endpoint.endsWith("/followups") && item.options.method === "POST");
  assert.ok(retryRequest);
  assert.deepEqual(JSON.parse(retryRequest.options.body), {
    message: "库存异常",
    model: "gpt-5.6-terra",
    reasoning_effort: "high"
  });
  assert.equal(document.querySelector("#anomaly").value, "");
  assert.equal(document.querySelector("#codexLogTurn").value, "web-aabbccddeeff0022");
  dom.window.close();
});

test("manual review reuses the Feishu approval fields", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  document.querySelector('[data-job-id="web-0011223344556677"]').click();
  await flush();
  document.querySelector('[data-manual-review-job="web-0011223344556677"]').click();
  await flush();

  assert.equal(document.querySelector("#manualReviewDialog").hasAttribute("open"), true);
  assert.match(document.querySelector("#reviewCaseContent").value, /门店：001/);
  assert.match(document.querySelector("#reviewAiAnswer").value, /库存同步延迟/);
  assert.equal(document.querySelector("#reviewHandler").value, "ou_handler");
  document.querySelector("#manualReviewForm").dispatchEvent(new dom.window.Event("submit", { bubbles: true, cancelable: true }));
  await flush();

  const request = requests.find((item) => item.endpoint.endsWith("/manual-review") && item.options.method === "POST");
  assert.deepEqual(JSON.parse(request.options.body), {
    problem_type: "数据问题",
    is_historical_similar: "否",
    case_handler_open_id: "ou_handler",
    case_content: "发生日期：2026-07-15\n门店：001\n物料：M1\nCase 内容：库存异常\n追溯字段/指标：可用库存",
    ai_answer: "原因1：库存同步延迟。"
  });
  assert.equal(document.querySelector("#manualReviewDialog").hasAttribute("open"), false);
  assert.match(document.querySelector("#toast").textContent, /人工排查审批已创建/);
  dom.window.close();
});

test("workspace submits with csrf and idempotency protection", async () => {
  const { dom, requests } = await createApp();
  const document = dom.window.document;
  document.querySelector("#occurredOn").value = "2026-07-15";
  document.querySelector("#store").value = "002";
  document.querySelector("#material").value = "M2";
  document.querySelector("#anomaly").value = "建议量异常";
  document.querySelector("#caseForm").dispatchEvent(new dom.window.Event("submit", { bubbles: true, cancelable: true }));
  await flush();

  const request = requests.find((item) => item.endpoint === "/api/cases" && item.options.method === "POST");
  assert.equal(request.options.headers["X-CSRF-Token"], "csrf-web");
  assert.ok(request.options.headers["Idempotency-Key"].length >= 8);
  assert.equal(JSON.parse(request.options.body).store, "002");
  assert.equal(JSON.parse(request.options.body).model, "gpt-5.6-terra");
  assert.equal(JSON.parse(request.options.body).reasoning_effort, "medium");
  assert.equal(document.querySelector("#analysisModeTag").textContent, "快速模式");
  assert.match(document.querySelector("#messageList").textContent, /归因分析中/);
  dom.window.close();
});

test("example cards do not prefill trace target", async () => {
  const { dom } = await createApp();
  const document = dom.window.document;

  document.querySelector('[data-example="库存"]').click();

  assert.equal(document.querySelector("#traceTarget").value, "");
  assert.equal(document.querySelector("#traceTarget").getAttribute("placeholder"), null);
  assert.match(document.querySelector("#anomaly").value, /可用库存显示/);
  dom.window.close();
});
