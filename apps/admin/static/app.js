let sessions = [];
let users = [];
let overview = null;
let health = null;
let currentConfig = null;
let logEvents = [];
let hermesOverview = null;
let repository = null;
let repositoryLoadSequence = 0;
let repositoryActionInFlight = false;
let feishuBots = { active: null, bots: [] };
let codexModels = [];
let currentRawEvents = [];
let rawEventLoadSequence = 0;
let configRefreshSequence = 0;
let dataLoadSequence = 0;
let configEditVersion = 0;
let configSaving = false;
let drawerTrigger = null;
let commandTrigger = null;
let navigationPrefixAt = 0;
let authSession = null;
let authSessionPromise = null;
let gatewayActionInFlight = false;
let cronJobs = [];
let cronLoadSequence = 0;
let cronActionInFlight = false;
let cronHistory = { job: null, runs: [] };
let cronHistoryLoadSequence = 0;
let selectedCronRunId = null;
let webCases = [];
let webCasePage = null;
let webCaseCurrentPage = 1;
let selectedWebCase = null;
let webCaseLoadSequence = 0;
let webUsers = [];
let webUserFilter = "all";
let webUserLoadSequence = 0;
let webUserPage = 1;
let webUserStatsPage = 1;
const WEB_USER_PAGE_SIZE = 4;
const WEB_USER_STATS_PAGE_SIZE = 6;
const WEB_CASE_DISPLAY_LIMIT = 10;

const pageNames = {
  overview: "运行总览",
  "web-cases": "会话管理",
  "web-users": "用户管理",
  "hermes-overview": "凭据与技能",
  config: "配置管理",
  cron: "定时任务",
  repository: "版本管理",
  health: "系统健康"
};

const state = {
  view: "web-cases",
  sessionFilter: "all",
  search: "",
  dateFilter: "all",
  overviewRange: 30,
  userRange: 7,
  selectedSession: null,
  webCaseFilter: "all",
  webCaseSearch: "",
  webCaseUser: "",
  webCaseRatingMode: "all",
  webCaseRating: "80",
  configDirty: false
};

const failureStatuses = new Set([
  "failed", "cancelled", "card_send_failed", "validation_failed",
  "nonce_failed", "session_busy", "capacity_busy"
]);

const eventTypeLabels = {
  "submission.accepted": "Case 已接收",
  "job.running": "Codex 任务已启动",
  "codex.phase": "Codex 归因阶段",
  "codex.completed": "归因完成",
  "codex.cancelled": "归因已取消",
  "codex.failed": "归因执行失败",
  "delivery.progress_card_failed": "进度卡发送失败",
  "job.updated": "任务状态更新"
};

const rawEventTypeLabels = {
  "thread.started": "线程已建立",
  "turn.started": "本轮执行开始",
  "turn.completed": "本轮执行完成",
  "item.started": "执行项开始",
  "item.updated": "执行项更新",
  "item.completed": "执行项完成",
  "error": "执行错误"
};

const webCaseRatingLabels = {
  100: "完全正确",
  80: "大幅提效",
  60: "有效线索",
  40: "仅命中现象",
  20: "方向错误",
  0: "完全无关"
};

const $ = (selector, root = document) => root.querySelector(selector);
const $$ = (selector, root = document) => Array.from(root.querySelectorAll(selector));
const defaultManagementView = (view) => ({ sessions: "web-cases", users: "web-users" })[view] || view;

function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}

async function ensureAuthSession() {
  if (authSession) return authSession;
  if (!authSessionPromise) {
    authSessionPromise = fetch("/api/auth/session", { cache: "no-store" })
      .then(async (response) => {
        if (!response.ok) {
          window.location.replace("/login.html");
          throw new Error("请先登录");
        }
        authSession = await response.json();
        return authSession;
      })
      .finally(() => { authSessionPromise = null; });
  }
  return authSessionPromise;
}

async function api(path, options = {}) {
  const session = await ensureAuthSession();
  const method = String(options.method || "GET").toUpperCase();
  const csrfHeaders = ["GET", "HEAD", "OPTIONS"].includes(method)
    ? {}
    : { "X-CSRF-Token": session.csrf };
  const response = await fetch(path, {
    cache: "no-store",
    ...options,
    headers: { "Content-Type": "application/json", ...csrfHeaders, ...(options.headers || {}) }
  });
  let payload;
  try {
    payload = await response.json();
  } catch {
    throw new Error(`接口返回无效：${response.status}`);
  }
  if (response.status === 401) {
    authSession = null;
    window.location.replace("/login.html");
  }
  if (!response.ok) {
    const error = new Error(payload.error || `请求失败：${response.status}`);
    error.status = response.status;
    throw error;
  }
  return payload;
}

function switchView(view) {
  if (!pageNames[view]) return;
  state.view = view;
  $$(".view").forEach((page) => page.classList.toggle("is-active", page.dataset.page === view));
  const navView = view === "web-cases" ? "sessions" : view === "web-users" ? "users" : view;
  $$(".nav-item").forEach((item) => item.classList.toggle("is-active", item.dataset.view === navView));
  $$(".nav-item").forEach((item) => item.setAttribute("aria-current", item.dataset.view === navView ? "page" : "false"));
  $("#currentPage").textContent = pageNames[view];
  document.title = `${pageNames[view]} · CaseAgent Control`;
  document.documentElement.scrollTop = 0;
  closeSidebar();
  if (view === "config") {
    void refreshConfig().catch((error) => showToast(`配置刷新失败：${error.message}`, "error"));
    void loadCodexModels();
    void loadFeishuBots();
  }
  if (view === "hermes-overview" && !hermesOverview) void loadHermesOverview();
  if (view === "cron") void loadCronJobs({ quiet: cronJobs.length > 0 });
  if (view === "repository") void loadRepository();
  if (view === "web-cases") void loadWebCases({ quiet: webCases.length > 0 });
  if (view === "web-users") void loadWebUsers();
}

function normalizeSession(row) {
  return {
    ...row,
    id: row.job_id,
    user: row.operator_open_id,
    userName: row.operator_display_name || null,
    title: row.record_type === "failed_attempt"
      ? `${row.store || "提交失败"} · ${row.material || "字段未通过校验"}`
      : `${row.store} · ${row.material}`,
    statusLabel: row.status_label,
    occurredOn: row.occurred_on,
    traceTarget: row.trace_target,
    submittedAt: row.submitted_at,
    duration: row.duration_seconds == null ? null : formatDuration(row.duration_seconds)
  };
}

function formatDuration(seconds) {
  if (seconds == null) return "未记录";
  const minutes = Math.floor(seconds / 60);
  const remainder = Math.floor(seconds % 60);
  return `${minutes}m ${String(remainder).padStart(2, "0")}s`;
}

function formatDate(value, includeDate = true) {
  if (!value) return "未记录";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return String(value);
  return new Intl.DateTimeFormat("zh-CN", {
    month: includeDate ? "2-digit" : undefined,
    day: includeDate ? "2-digit" : undefined,
    hour: "2-digit",
    minute: "2-digit",
    second: includeDate ? undefined : "2-digit",
    hour12: false
  }).format(date);
}

function formatBytes(bytes) {
  if (bytes == null) return "不可用";
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  return `${(bytes / 1024 / 1024).toFixed(1)} MB`;
}

function shortId(value, length = 12) {
  const text = String(value || "");
  return text.length <= length ? text : `${text.slice(0, length)}…`;
}

function userInitial(value) {
  const text = String(value || "ID").trim();
  return text.slice(0, 1).toUpperCase();
}

function statusClass(status) {
  if (status === "completed") return "completed";
  if (status === "running") return "running";
  if (failureStatuses.has(status)) return "failed";
  if (status === "accepted") return "pending";
  return "recorded";
}

function webStatusLabel(status) {
  return {
    queued: "等待执行", running: "执行中", cancelling: "正在取消",
    completed: "已完成", failed: "执行失败", cancelled: "已取消",
    interrupted: "服务中断"
  }[status] || status;
}

function webStatusClass(status) {
  if (status === "completed") return "completed";
  if (["queued", "running", "cancelling"].includes(status)) return "running";
  return "failed";
}

function isWithinDays(value, days) {
  if (days === "all") return true;
  const timestamp = new Date(value).getTime();
  const difference = Date.now() - timestamp;
  return Number.isFinite(timestamp) && difference >= 0 && difference <= Number(days) * 86400000;
}

function isTodayUtc(value) {
  const date = new Date(value);
  const now = new Date();
  return date.getUTCFullYear() === now.getUTCFullYear()
    && date.getUTCMonth() === now.getUTCMonth()
    && date.getUTCDate() === now.getUTCDate();
}

function rangeSessions(days) {
  return sessions.filter((session) => isWithinDays(session.submittedAt, days));
}

function trafficPoints(rows, days) {
  return rows.map((row) => {
    const date = new Date(row.period);
    return {
      ...row,
      count: Number(row.count) || 0,
      label: days === 1
        ? "近 24 小时"
        : `${String(date.getUTCMonth() + 1).padStart(2, "0")}-${String(date.getUTCDate()).padStart(2, "0")}`
    };
  });
}

function renderOverview() {
  if (!overview) return;
  const ranged = rangeSessions(state.overviewRange);
  const jobs = ranged.filter((item) => item.record_type === "job");
  const terminal = jobs.filter((item) => !["recorded", "accepted", "running"].includes(item.status));
  const completed = terminal.filter((item) => item.status === "completed");
  const durations = completed.map((item) => item.duration_seconds).filter((value) => value != null);
  const successRate = terminal.length ? Math.round(completed.length / terminal.length * 1000) / 10 : null;
  const averageDuration = durations.length ? Math.round(durations.reduce((sum, value) => sum + value, 0) / durations.length) : null;
  const rangeStats = overview.range_stats?.[String(state.overviewRange)];
  const taskCount = rangeStats?.task_count ?? jobs.length;
  const averageRating = rangeStats?.average_rating ?? null;
  const ratingCount = rangeStats?.rating_count ?? 0;
  const displayedSuccessRate = rangeStats ? rangeStats.success_rate : successRate;
  const displayedAverageDuration = rangeStats ? rangeStats.average_duration_seconds : averageDuration;
  const terminalCount = rangeStats?.terminal_count ?? terminal.length;
  const completedCount = rangeStats?.completed_count ?? completed.length;
  const durationCount = rangeStats?.duration_count ?? durations.length;
  const workerLimit = Math.max(1, overview.worker_limit || 1);
  const rangeText = state.overviewRange === 1 ? "过去 24 小时" : `过去 ${state.overviewRange} 天`;
  $("#overviewSessionCount").textContent = averageRating == null ? "--" : `${averageRating}分`;
  $("#overviewSessionMeta").textContent = ratingCount ? `${ratingCount} 个已评分 Case · 满分 100` : "范围内暂无用户评分";
  $("#overviewSuccessRate").textContent = displayedSuccessRate == null ? "--" : `${displayedSuccessRate}%`;
  $("#overviewSuccessMeta").textContent = displayedSuccessRate == null ? "范围内暂无终态任务" : `${terminalCount} 条终态任务`;
  $("#overviewDuration").textContent = displayedAverageDuration == null ? "--" : formatDuration(displayedAverageDuration);
  $("#overviewDurationMeta").textContent = displayedAverageDuration == null ? "范围内暂无已完成任务" : `${durationCount} 条已完成任务`;
  $("#overviewWorkerCount").textContent = overview.active_workers;
  $("#overviewWorkerMeta").textContent = `当前项目 codex exec · 上限 ${overview.worker_limit}`;
  $("#overviewSessionGauge").style.width = `${averageRating || 0}%`;
  $("#overviewSuccessGauge").style.width = `${displayedSuccessRate || 0}%`;
  $("#overviewDurationGauge").style.width = `${taskCount ? completedCount / taskCount * 100 : 0}%`;
  $("#overviewWorkerGauge").style.width = `${Math.min(100, overview.active_workers / workerLimit * 100)}%`;
  $("#trafficRangeLabel").textContent = rangeStats
    ? `${rangeText} · 按日汇总 · 工作台 ${rangeStats.web_tasks} 个，飞书 ${rangeStats.feishu_tasks} 个`
    : `${rangeText} · 工作台与飞书归因会话按日汇总`;
  $("#trafficPeakLabel").textContent = "单日峰值";
  $("#userRangeLabel").textContent = `${rangeText} · 按真实 operator_open_id 聚合`;
  $("#runningNavCount").textContent = overview.active_workers;
  $("#runningStat").textContent = overview.active_workers;
  $("#todaySubmissionStat").textContent = sessions.filter((item) => item.record_type === "job" && isTodayUtc(item.submittedAt)).length;
  $("#historyRecordStat").textContent = sessions.length;
  $("#resultRecordStat").textContent = sessions.filter((item) => item.result != null).length;
  $("#workerUsage").textContent = overview.active_workers;
  $("#workerLimit").textContent = workerLimit;
  $("#workerBar").style.width = `${Math.min(100, overview.active_workers / workerLimit * 100)}%`;
  $("#allSessionCount").textContent = sessions.length;
  $("#failedSessionCount").textContent = sessions.filter((item) => failureStatuses.has(item.status)).length;
  renderOverviewStatus();
  renderTrafficChart(trafficPoints(
    overview.submission_trends?.[String(state.overviewRange)] || [],
    state.overviewRange
  ));
  renderRecentSubmissions();
  renderSourceSummary();
}

function renderOverviewStatus() {
  const gateway = health?.gateway || {};
  const gatewayOk = gateway.running === true && gateway.gateway_state === "running";
  const feishuOk = gatewayOk && gateway.platforms?.feishu?.state === "connected";
  const historyOk = health?.history?.available === true;
  const codexOk = health?.codex?.available === true;
  const healthKnown = health != null;
  const allCoreOk = healthKnown && gatewayOk && feishuOk && historyOk && codexOk;
  const statusbar = $("#overviewStatusbar");
  statusbar.classList.toggle("is-degraded", healthKnown && !allCoreOk);
  $("#overviewSystemState").textContent = !healthKnown
    ? "核心服务状态尚未就绪"
    : allCoreOk
      ? "核心归因链路运行正常"
      : "核心归因链路需要关注";
  $("#overviewSystemDetail").textContent = healthKnown
    ? `最近检查 ${new Date().toLocaleTimeString("zh-CN", { hour12: false })} · ${overview.active_workers}/${overview.worker_limit} 个归因进程在运行`
    : "状态将根据 Gateway、飞书连接与本地数据源实时更新";

  const updateService = (selector, ok, label) => {
    const item = $(selector);
    item.classList.toggle("is-ok", healthKnown && ok);
    item.classList.toggle("is-degraded", healthKnown && !ok);
    item.querySelector("strong").textContent = healthKnown ? label : "检查中";
  };
  updateService("#overviewGatewayState", gatewayOk, gatewayOk ? "运行中" : "未运行");
  updateService("#overviewFeishuState", feishuOk, feishuOk ? "已连接" : "未连接");
  updateService("#overviewHistoryState", historyOk, historyOk ? "可读取" : "不可用");
}

function renderTrafficChart(points) {
  const total = points.reduce((sum, point) => sum + point.count, 0);
  const peak = Math.max(0, ...points.map((point) => point.count));
  const scaleMax = Math.max(2, Math.ceil(peak * 1.2));
  const rangeText = state.overviewRange === 1 ? "过去 24 小时" : `过去 ${state.overviewRange} 天`;
  const peakLabel = "单日峰值";
  const labelInterval = points.length <= 7 ? 1 : points.length <= 24 ? 4 : 5;
  const plotLeft = 5;
  const plotWidth = 94;
  const slotWidth = points.length ? plotWidth / points.length : plotWidth;
  const barWidth = Math.min(points.length <= 7 ? 4 : 2, slotWidth * 0.58);
  const plotTop = 15;
  const baseline = 178;
  const plotHeight = baseline - plotTop;
  const chart = $("#trafficChart");
  $("#trafficTotal").textContent = String(total);
  $("#trafficPeak").textContent = String(peak);
  chart.innerHTML = `
    <svg class="traffic-svg" width="100%" height="215" role="img" aria-label="${rangeText}共 ${total} 个归因会话，${peakLabel} ${peak} 个">
      <g class="traffic-svg-grid" aria-hidden="true">
        <line x1="${plotLeft}%" x2="99%" y1="${plotTop}" y2="${plotTop}"></line>
        <line x1="${plotLeft}%" x2="99%" y1="${plotTop + plotHeight / 2}" y2="${plotTop + plotHeight / 2}"></line>
        <line x1="${plotLeft}%" x2="99%" y1="${baseline}" y2="${baseline}"></line>
      </g>
      <g class="traffic-svg-axis" aria-hidden="true">
        <text x="1%" y="${plotTop + 3}">${scaleMax}</text>
        <text x="1%" y="${plotTop + plotHeight / 2 + 3}">${Math.ceil(scaleMax / 2)}</text>
        <text x="1%" y="${baseline + 3}">0</text>
      </g>
      ${points.map((point, index) => {
        const label = point.label;
        const height = point.count === 0 ? 2 : Math.max(4, point.count / scaleMax * plotHeight);
        const center = plotLeft + slotWidth * index + slotWidth / 2;
        const x = center - barWidth / 2;
        const y = baseline - height;
        const sourceDetail = point.web_count == null || point.feishu_count == null
          ? ""
          : ` · 工作台 ${point.web_count} 个 · 飞书 ${point.feishu_count} 个`;
        return `<g class="traffic-svg-column"><title>${escapeHtml(label)} · ${point.count} 个归因会话${sourceDetail}</title><rect class="traffic-svg-bar" data-count="${point.count}" x="${x}%" y="${y}" width="${barWidth}%" height="${height}" rx="3"></rect>${point.count ? `<text class="traffic-svg-count" x="${center}%" y="${Math.max(10, y - 5)}">${point.count}</text>` : ""}${index % labelInterval === 0 || index === points.length - 1 ? `<text class="traffic-svg-label" x="${center}%" y="202">${escapeHtml(label)}</text>` : ""}</g>`;
      }).join("")}
    </svg>
    ${total === 0 ? `<div class="chart-empty-note">${rangeText}暂无归因会话</div>` : ""}`;
}

function renderRecentSubmissions() {
  const container = $("#recentSubmissionList");
  if (!sessions.length) {
    container.innerHTML = '<div class="data-empty"><strong>历史库暂无提交</strong><span>用户通过飞书提交后会出现在这里</span></div>';
    return;
  }
  container.innerHTML = sessions.slice(0, 5).map((session) => `
    <button class="issue-row" data-session-id="${escapeHtml(session.id)}" type="button">
      <span class="severity-mark ${failureStatuses.has(session.status) ? "critical" : "info"}"></span>
      <span class="issue-copy"><strong>${escapeHtml(session.store || session.statusLabel)} · ${escapeHtml(session.material || "字段未记录")}</strong><small>${escapeHtml(session.statusLabel)} · ${escapeHtml(shortId(session.user, 18))}</small></span>
      <span class="issue-time">${escapeHtml(formatDate(session.submittedAt))}</span>
      <svg viewBox="0 0 16 16"><path d="m6 3 5 5-5 5" /></svg>
    </button>`).join("");
}

function renderWorkers() {
  const container = $("#activeSessionList");
  const workers = health?.workers || [];
  if (!workers.length) {
    container.innerHTML = '<div class="data-empty"><strong>当前没有项目 Codex worker</strong><span>这里只统计命令路径位于本项目且参数包含 exec 的进程</span></div>';
    return;
  }
  container.innerHTML = workers.map((worker) => `
    <div class="active-session process-row">
      <div class="active-title"><span>PID</span><div><strong>${worker.pid}</strong><small>${escapeHtml(worker.model || "模型参数未记录")}</small></div></div>
      <div class="session-progress"><p><span>${escapeHtml(worker.cwd || "工作目录未知")}</span><span>运行中</span></p><span><i style="width:${Math.min(100, worker.age_seconds / 900 * 100)}%"></i></span></div>
      <span class="session-duration">${escapeHtml(formatDuration(worker.age_seconds))}</span>
      <span class="health-indicator"></span>
    </div>`).join("");
}

function renderSourceSummary() {
  const scopedUsers = aggregateUsers(rangeSessions(state.overviewRange));
  const count = scopedUsers.length;
  const submissionCount = scopedUsers.reduce((sum, user) => sum + user.submissions, 0);
  const topSubmissionCount = scopedUsers[0]?.submissions || 0;
  $("#sourceSummary").innerHTML = `
    <div class="user-overview-total"><small>活跃用户</small><strong>${count}</strong><span>唯一身份数</span></div>
    <div class="user-overview-facts"><div><span>任务提交</span><strong>${submissionCount}</strong></div><div><span>最高单人提交</span><strong>${topSubmissionCount}</strong></div><div><span>身份来源</span><strong>operator ID</strong></div></div>`;
  const top = $("#topUsers");
  if (!scopedUsers.length) {
    top.innerHTML = "";
    return;
  }
  const max = Math.max(...scopedUsers.map((user) => user.submissions), 1);
  top.innerHTML = '<div class="top-user-heading"><span>活跃用户</span><span>提交数</span></div>' + scopedUsers.slice(0, 3).map((user) => `
    <div><span class="user-avatar purple">${escapeHtml(userInitial(user.display_name || "未知"))}</span><span class="user-name">${escapeHtml(user.display_name || "未知用户")}<small>${escapeHtml(shortId(user.operator_open_id, 18))}</small></span><strong>${user.submissions}</strong><i style="--bar:${user.submissions / max * 100}%"></i></div>`).join("");
}

function filteredSessions() {
  const query = state.search.trim().toLowerCase();
  const now = new Date();
  return sessions.filter((session) => {
    const matchesStatus = state.sessionFilter === "all"
      || (state.sessionFilter === "failure" ? failureStatuses.has(session.status) : session.status === state.sessionFilter);
    const haystack = `${session.id} ${session.user} ${session.userName || ""} ${session.store} ${session.material} ${session.anomaly}`.toLowerCase();
    const submitted = new Date(session.submittedAt);
    let matchesDate = true;
    if (state.dateFilter === "today") matchesDate = isTodayUtc(session.submittedAt);
    if (state.dateFilter === "week") matchesDate = isWithinDays(session.submittedAt, 7);
    return matchesStatus && matchesDate && (!query || haystack.includes(query));
  });
}

function aggregateUsers(rows) {
  const grouped = new Map();
  rows.forEach((session) => {
    const record = grouped.get(session.user) || {
      operator_open_id: session.user,
      display_name: session.userName,
      submissions: 0,
      chats: new Set(),
      last_active: session.submittedAt,
      terminal: 0,
      completed: 0,
      durations: []
    };
    record.submissions += 1;
    if (!record.display_name && session.userName) record.display_name = session.userName;
    record.chats.add(session.chat_id);
    if (session.submittedAt > record.last_active) record.last_active = session.submittedAt;
    if (session.record_type === "job" && !["recorded", "accepted", "running"].includes(session.status)) {
      record.terminal += 1;
      if (session.status === "completed") record.completed += 1;
    }
    if (session.duration_seconds != null && session.status === "completed") record.durations.push(session.duration_seconds);
    grouped.set(session.user, record);
  });
  return Array.from(grouped.values()).map((record) => ({
    ...record,
    chat_count: record.chats.size,
    success_rate: record.terminal ? Math.round(record.completed / record.terminal * 1000) / 10 : null,
    average_duration_seconds: record.durations.length
      ? Math.round(record.durations.reduce((sum, value) => sum + value, 0) / record.durations.length)
      : null
  })).sort((left, right) => right.submissions - left.submissions || left.operator_open_id.localeCompare(right.operator_open_id));
}

function renderSessionTable() {
  const rows = filteredSessions();
  const tbody = $("#sessionTableBody");
  tbody.innerHTML = rows.map((session) => {
    const badgeClass = statusClass(session.status);
    const progress = session.progress == null ? 0 : session.progress;
    return `
    <tr data-session-id="${escapeHtml(session.id)}" tabindex="0">
      <td><div class="case-cell"><strong>${escapeHtml(shortId(session.id, 16))}</strong><small>${escapeHtml(session.model || "历史任务未记录模型")} · ${escapeHtml(formatDate(session.submittedAt))}</small></div></td>
      <td><div class="table-user"><span class="user-avatar purple">${escapeHtml(userInitial(session.userName || "未知"))}</span><p><strong>${escapeHtml(session.userName || "未知用户")}</strong><small title="${escapeHtml(session.user)}">${escapeHtml(shortId(session.user, 16))}</small></p></div></td>
      <td><div class="object-cell"><strong>${escapeHtml(session.store || "未通过校验")}</strong><small>${escapeHtml(session.material || "字段未记录")}</small></div></td>
      <td><div class="phase-cell ${badgeClass === "completed" ? "is-complete" : badgeClass === "failed" ? "is-failed" : ""}"><p><span>${escapeHtml(session.phase)}</span><span>${session.progress == null ? "--" : `${progress}%`}</span></p><span><i style="width:${progress}%"></i></span></div></td>
      <td><span class="duration-cell">${escapeHtml(session.duration || "未记录")}</span></td>
      <td><span class="status-badge ${badgeClass}">${escapeHtml(session.statusLabel)}</span></td>
      <td><button class="row-action" type="button" aria-label="查看 ${escapeHtml(session.id)}"><svg viewBox="0 0 24 24"><circle cx="5" cy="12" r="1" /><circle cx="12" cy="12" r="1" /><circle cx="19" cy="12" r="1" /></svg></button></td>
    </tr>`;
  }).join("");
  $("#sessionEmpty").hidden = rows.length > 0;
  const sessionPanel = $("[data-page='sessions'] .table-panel");
  $(".table-scroll", sessionPanel).hidden = rows.length === 0;
  $("#sessionPagination").textContent = `显示 ${rows.length} 条，共 ${sessions.length} 条真实记录`;
}

function renderUsers() {
  const ranged = rangeSessions(state.userRange);
  const rangedUsers = aggregateUsers(ranged);
  const jobs = ranged.filter((session) => session.record_type === "job");
  const count = rangedUsers.length;
  $("#userCountMetric").textContent = count;
  $("#perUserMetric").textContent = count ? (ranged.length / count).toFixed(1) : "0";
  $("#todayUserMetric").textContent = new Set(sessions.filter((session) => isTodayUtc(session.submittedAt)).map((session) => session.user)).size;
  const covered = jobs.filter((session) => session.status !== "recorded").length;
  $("#statusCoverageMetric").textContent = jobs.length ? `${Math.round(covered / jobs.length * 100)}%` : "0%";
  const inputComplete = ranged.filter((session) => session.occurredOn && session.store && session.material && session.anomaly).length;
  const inputPercent = ranged.length ? Math.round(inputComplete / ranged.length * 100) : 0;
  const coveragePercent = jobs.length ? Math.round(covered / jobs.length * 100) : 0;
  const resultPercent = jobs.length ? Math.round(jobs.filter((session) => session.result).length / jobs.length * 100) : 0;
  $("#dataCoverage").innerHTML = `<div><p><span>Case 输入完整</span><strong>${inputPercent}%</strong></p><i><b style="width:${inputPercent}%"></b></i></div><div><p><span>生命周期状态</span><strong>${coveragePercent}%</strong></p><i><b style="width:${coveragePercent}%"></b></i></div><div><p><span>结构化归因结果</span><strong>${resultPercent}%</strong></p><i><b style="width:${resultPercent}%"></b></i></div>`;
  $("#userTableBody").innerHTML = rangedUsers.map((user) => `
    <tr data-user-detail-source="feishu" data-user-detail-id="${escapeHtml(user.operator_open_id)}" tabindex="0">
      <td><div class="table-user"><span class="user-avatar purple">${escapeHtml(userInitial(user.display_name || "未知"))}</span><p><strong>${escapeHtml(user.display_name || "未知用户")}</strong><small title="${escapeHtml(user.operator_open_id)}">${escapeHtml(user.operator_open_id)}</small></p></div></td>
      <td><strong>${user.submissions}</strong></td>
      <td>${user.chat_count}</td>
      <td>${user.success_rate == null ? "暂无终态" : `<span class="success-rate"><i style="width:${user.success_rate}%"></i></span>${user.success_rate}%`}</td>
      <td>${user.average_duration_seconds == null ? "未记录" : escapeHtml(formatDuration(user.average_duration_seconds))}</td>
      <td>${escapeHtml(formatDate(user.last_active))}</td>
      <td><span class="status-badge ${user.terminal ? "completed" : "recorded"}">${user.terminal ? `${user.terminal} 条终态` : "仅提交"}</span></td>
    </tr>`).join("");
  renderHeatmap(ranged);
}

function renderHeatmap(rows = sessions) {
  const hours = ["", "00", "02", "04", "06", "08", "10", "12", "14", "16", "18", "20", "22"];
  const days = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"];
  const counts = new Map();
  rows.forEach((session) => {
    const date = new Date(session.submittedAt);
    const day = (date.getDay() + 6) % 7;
    const slot = Math.floor(date.getHours() / 2);
    counts.set(`${day}-${slot}`, (counts.get(`${day}-${slot}`) || 0) + 1);
  });
  const max = Math.max(1, ...counts.values());
  let html = hours.map((hour) => `<span class="heat-label">${hour}</span>`).join("");
  days.forEach((day, dayIndex) => {
    html += `<span class="heat-label heat-day">${day}</span>`;
    for (let slot = 0; slot < 12; slot += 1) {
      const value = counts.get(`${dayIndex}-${slot}`) || 0;
      const level = value ? Math.max(1, Math.ceil(value / max * 4)) : 0;
      html += `<i class="heat-cell level-${level}" title="${day} ${String(slot * 2).padStart(2, "0")}:00 · ${value} 次"></i>`;
    }
  });
  $("#usageHeatmap").innerHTML = html;
}

function renderHermesOverview() {
  if (!hermesOverview) return;
  $("#hermesCredentials").innerHTML = hermesOverview.credentials.map((item) => `<article class="panel service-card"><div><span class="service-icon">${escapeHtml(item.category.slice(0, 1).toUpperCase())}</span><span class="status-badge ${item.configured ? "completed" : "recorded"}">${item.configured ? "已配置" : "未配置"}</span></div><h2>${escapeHtml(item.label)}</h2><p>${escapeHtml(item.name)}</p></article>`).join("");
  renderHermesSkills();
}

function renderHermesSkills() {
  if (!hermesOverview) return;
  const query = $("#hermesSkillSearch").value.trim().toLowerCase();
  const skills = (hermesOverview.skills?.items || []).filter((item) => !query || `${item.name} ${item.description} ${item.category}`.toLowerCase().includes(query));
  $("#hermesSkillSummary").textContent = `${skills.length} / ${hermesOverview.skills?.total || 0} 个技能`;
  $("#hermesSkillGrid").innerHTML = skills.map((item) => `<article><div><strong>${escapeHtml(item.name)}</strong><span class="status-badge completed">已启用</span></div><p>${escapeHtml(item.description || "无描述")}</p><small>${escapeHtml(item.category)}</small></article>`).join("");
}

async function loadHermesOverview() {
  try {
    hermesOverview = await api("/api/hermes/overview");
    renderHermesOverview();
  } catch (error) {
    showToast(`Hermes 管理数据读取失败：${error.message}`, "error");
  }
}

function renderSessionTimeline(session) {
  if (session.record_type === "failed_attempt") {
    return `<div class="timeline-item current"><span class="timeline-icon"><svg viewBox="0 0 10 10"><circle cx="5" cy="5" r="2" /></svg></span><div class="timeline-copy"><strong>${escapeHtml(session.statusLabel)}</strong><p>${escapeHtml(session.failure_reason || session.phase)}</p></div><time>${escapeHtml(formatDate(session.submittedAt, false))}</time></div>`;
  }
  const events = Array.isArray(session.events) ? session.events : [];
  if (!events.length) {
    return `<div class="timeline-legacy"><strong>此记录尚无过程时间线</strong><p>该任务创建时未启用事件持久化，以下状态仅代表最后一次快照：${escapeHtml(session.phase)}${session.progress == null ? "" : ` · ${session.progress}%`}</p></div>`;
  }
  const lastIndex = events.length - 1;
  return `${session.timeline_complete ? "" : '<div class="timeline-legacy"><strong>过程记录不完整</strong><p>时间线从持久化启用后的首个事件开始。</p></div>'}${events.map((event, index) => {
    const terminal = ["completed", "failed", "cancelled", "card_send_failed"].includes(event.status);
    const itemClass = terminal || index < lastIndex ? "done" : "current";
    const icon = terminal || index < lastIndex
      ? '<path d="m2 5 2 2 4-4" />'
      : '<circle cx="5" cy="5" r="2" />';
    const detail = [event.phase, event.progress == null ? null : `${event.progress}%`, event.failure_reason]
      .filter(Boolean).join(" · ");
    return `<div class="timeline-item ${itemClass}"><span class="timeline-icon"><svg viewBox="0 0 10 10">${icon}</svg></span><div class="timeline-copy"><strong>${escapeHtml(eventTypeLabels[event.event_type] || event.event_type)}</strong><p>${escapeHtml(detail || event.status)}</p></div><time>${escapeHtml(formatDate(event.occurred_at, false))}</time></div>`;
  }).join("")}`;
}

function renderResultEvidence(session) {
  if (!session.result) {
    if (failureStatuses.has(session.status)) {
      return `<div class="evidence-state failed"><strong>${escapeHtml(session.statusLabel)}</strong><p>${escapeHtml(session.failure_reason || session.phase)}</p></div>`;
    }
    return '<div class="evidence-state pending"><strong>暂无归因结果</strong><p>任务尚未完成，或该旧记录创建时还未启用结果持久化。</p></div>';
  }
  const reasons = session.result.reasons;
  if (typeof reasons === "string") {
    return `
      <div class="evidence-state completed"><strong>归因结果已持久化</strong><p>已保存 Codex 原始归因原因</p></div>
      <div class="reason-card"><span>归因原因</span><p>${escapeHtml(reasons)}</p></div>`;
  }
  const legacyReasons = Array.isArray(reasons) ? reasons : [];
  return `
    <div class="evidence-state completed"><strong>归因结果已持久化</strong><p>${escapeHtml(session.result.case_summary || "已保存结构化结果")}</p></div>
    ${legacyReasons.map((reason, index) => `<div class="reason-card"><span>原因 ${index + 1}</span><strong>${escapeHtml(reason.title || "未命名原因")}</strong><p>${escapeHtml(reason.description || "未记录说明")}</p>${(reason.evidence || []).map((item) => `<p>证据：${escapeHtml(item)}</p>`).join("")}</div>`).join("")}
    ${session.result.impact ? `<div class="context-block"><span>影响范围</span><p>${escapeHtml(session.result.impact)}</p></div>` : ""}
    ${session.result.failure_boundary ? `<div class="context-block"><span>当前失败边界</span><p>${escapeHtml(session.result.failure_boundary)}</p></div>` : ""}
    ${session.result.next_verification ? `<div class="context-block"><span>下一步验证</span><p>${escapeHtml(session.result.next_verification)}</p></div>` : ""}`;
}

function filteredRawEvents() {
  const query = $("#rawEventSearch").value.trim().toLowerCase();
  const type = $("#rawEventTypeFilter").value;
  return currentRawEvents.filter((event) => {
    const matchesType = type === "all" || event.event_type === type;
    const matchesQuery = !query || `${event.event_type} ${event.item_type || ""} ${JSON.stringify(event.payload)}`.toLowerCase().includes(query);
    return matchesType && matchesQuery;
  });
}

function renderRawEventTypeFilter() {
  const select = $("#rawEventTypeFilter");
  const selected = select.value;
  const types = [...new Set(currentRawEvents.map((event) => event.event_type).filter(Boolean))].sort();
  select.innerHTML = '<option value="all">全部事件类型</option>' + types.map((type) => `<option value="${escapeHtml(type)}">${escapeHtml(rawEventTypeLabels[type] || type)}</option>`).join("");
  select.value = types.includes(selected) ? selected : "all";
}

function renderRawEvents() {
  const items = filteredRawEvents();
  $("#rawEventSummary").textContent = `${items.length} / ${currentRawEvents.length} 个事件`;
  $("#copyRawEvents").disabled = items.length === 0;
  $("#exportRawEvents").disabled = items.length === 0;
  $("#rawEventList").innerHTML = items.length ? items.map((event) => {
    const badges = [
      event.redaction_count ? `<span class="raw-badge redacted">已脱敏 ${event.redaction_count}</span>` : "",
      event.truncated ? '<span class="raw-badge truncated">已截断</span>' : ""
    ].join("");
    return `<article class="raw-event"><header><span class="raw-sequence">#${event.sequence}</span><span class="raw-event-name"><strong>${escapeHtml(rawEventTypeLabels[event.event_type] || "原始事件")}</strong><code>${escapeHtml(event.event_type)}</code><small>${escapeHtml(event.item_type || "顶层事件")}</small></span><span class="raw-event-meta">${badges}<time>${escapeHtml(formatDate(event.occurred_at, false))}</time><em>${Number(event.stored_bytes || 0).toLocaleString()} B</em></span></header><pre aria-label="事件 #${event.sequence} 完整内容">${escapeHtml(JSON.stringify(event.payload, null, 2))}</pre></article>`;
  }).join("") : '<div class="data-empty"><strong>没有匹配的原始事件</strong><span>旧任务或筛选条件可能没有可展示事件。</span></div>';
}

async function loadRawEvents(jobId, { quiet = false } = {}) {
  const sequence = ++rawEventLoadSequence;
  if (!quiet) $("#rawEventList").innerHTML = '<div class="data-loading">正在读取 Codex 原始事件…</div>';
  $("#refreshRawEvents").disabled = true;
  try {
    const payload = await api(`/api/sessions/${encodeURIComponent(jobId)}/codex-events?limit=2000`);
    if (sequence !== rawEventLoadSequence || state.selectedSession?.id !== jobId) return;
    currentRawEvents = payload.items || [];
    renderRawEventTypeFilter();
    renderRawEvents();
    if (payload.limited) $("#rawEventSummary").textContent += ` · 共 ${payload.total} 个，已限制读取`;
  } catch (error) {
    if (sequence !== rawEventLoadSequence) return;
    currentRawEvents = [];
    $("#rawEventList").innerHTML = `<div class="data-empty"><strong>原始链路读取失败</strong><span>${escapeHtml(error.message)}</span></div>`;
    $("#copyRawEvents").disabled = true;
    $("#exportRawEvents").disabled = true;
  } finally {
    if (sequence === rawEventLoadSequence) $("#refreshRawEvents").disabled = false;
  }
}

function openSessionDrawer(sessionId, { resetTab = true, focus = true } = {}) {
  const session = sessions.find((item) => item.id === sessionId);
  if (!session) return;
  const sessionChanged = state.selectedSession?.id !== sessionId;
  if (focus) drawerTrigger = document.activeElement;
  state.selectedSession = session;
  if (sessionChanged) {
    rawEventLoadSequence += 1;
    currentRawEvents = [];
    $("#rawEventSearch").value = "";
    $("#rawEventTypeFilter").innerHTML = '<option value="all">全部事件类型</option>';
    $("#rawEventSummary").textContent = "按需读取";
    $("#rawEventList").innerHTML = '<div class="data-empty"><strong>尚未读取原始链路</strong><span>打开此标签后按需加载。</span></div>';
    $("#copyRawEvents").disabled = true;
    $("#exportRawEvents").disabled = true;
  }
  $("[data-drawer-tab='raw']").disabled = session.record_type !== "job";
  const drawerStatus = $("#drawerStatus");
  drawerStatus.className = `status-badge ${statusClass(session.status)}`;
  drawerStatus.textContent = session.statusLabel;
  $("#drawerId").textContent = session.id;
  $("#drawerTitle").textContent = session.title;
  $("#drawerSubtitle").textContent = session.occurredOn ? `发生日期 ${session.occurredOn}` : "发生日期未通过校验";
  $("#drawerMeta").innerHTML = `
    <div><small>提交用户</small><strong title="${escapeHtml(session.user)}">${escapeHtml(shortId(session.user, 14))}</strong></div>
    <div><small>使用模型</small><strong>${escapeHtml(session.model || "历史任务未记录")}</strong></div>
    <div><small>运行耗时</small><strong>${escapeHtml(session.duration || "未记录")}</strong></div>
    <div><small>提交时间</small><strong>${escapeHtml(formatDate(session.submittedAt))}</strong></div>`;
  const eventCount = Array.isArray(session.events) ? session.events.length : 0;
  $("#traceSummary").innerHTML = `<p>Codex 过程事件</p><strong>${eventCount} 个 · ${escapeHtml(session.statusLabel)}</strong>`;
  $("#sessionTimeline").innerHTML = renderSessionTimeline(session);
  $("#drawerContext").innerHTML = `
    <div class="context-block"><span>发生日期</span><code>${escapeHtml(session.occurredOn || "未记录")}</code></div>
    <div class="context-block"><span>门店 / 物料</span><p>${escapeHtml(session.store || "未记录")} / ${escapeHtml(session.material || "未记录")}</p></div>
    <div class="context-block"><span>异常说明</span><p>${escapeHtml(session.anomaly || "未记录")}</p></div>
    <div class="context-block"><span>追溯字段 / 指标</span><code>${escapeHtml(session.traceTarget || "未填写")}</code></div>
    <div class="context-block"><span>完整用户 ID</span><code>${escapeHtml(session.user)}</code></div>
    <div class="context-block"><span>Chat / Thread</span><code>${escapeHtml(session.chat_id)} / ${escapeHtml(session.thread_id || "未记录")}</code></div>`;
  $("#drawerEvidence").innerHTML = renderResultEvidence(session);
  $("#sessionDrawer").classList.add("is-open");
  $("#sessionDrawer").setAttribute("aria-hidden", "false");
  $("#drawerScrim").classList.add("is-open");
  document.body.style.overflow = "hidden";
  if (resetTab) {
    const initialTab = session.status === "completed" && session.result
      ? "evidence"
      : "trace";
    $$("[data-drawer-tab]").forEach((button) => button.classList.toggle("is-active", button.dataset.drawerTab === initialTab));
    $$("[data-drawer-pane]").forEach((pane) => pane.classList.toggle("is-active", pane.dataset.drawerPane === initialTab));
  }
  if (focus) $("#closeDrawer").focus();
}

function closeSessionDrawer() {
  $("#sessionDrawer").classList.remove("is-open");
  $("#sessionDrawer").setAttribute("aria-hidden", "true");
  $("#drawerScrim").classList.remove("is-open");
  document.body.style.overflow = "";
  if (drawerTrigger instanceof HTMLElement) drawerTrigger.focus();
  drawerTrigger = null;
}

function renderHealth() {
  if (!health) return;
  const gateway = health.gateway || {};
  const gatewayAlert = health.gateway_alert || {};
  const feishu = gateway.platforms?.feishu || {};
  const gatewayRunning = gateway.running === true;
  const gatewayOk = gatewayRunning && gateway.gateway_state === "running";
  const feishuState = gatewayRunning ? feishu.state : "disconnected";
  const feishuOk = feishuState === "connected";
  const operation = gateway.operation || null;
  const operationActive = operation?.state === "running" || gatewayActionInFlight;
  const alertOk = gatewayAlert.enabled === true && gatewayAlert.status !== "error";
  const allCoreOk = gatewayOk && feishuOk && alertOk && health.codex.available && health.history.available;
  const banner = $("#healthBanner");
  banner.classList.toggle("is-degraded", !allCoreOk);
  banner.querySelector("strong").textContent = allCoreOk ? "核心服务可读取" : "存在不可用的核心服务";
  const operationText = operationActive
    ? `，Gateway 正在${operation?.action === "stop" ? "停止" : "重启"}`
    : operation?.state === "failed"
      ? `，最近操作失败：${escapeHtml(operation.error || "未知错误")}`
      : "";
  const livenessText = gateway.liveness_error ? `，${escapeHtml(gateway.liveness_error)}` : "";
  banner.querySelector("p").innerHTML = `最近检查于 <span id="healthCheckedAt">${new Date().toLocaleTimeString("zh-CN", { hour12: false })}</span>，状态来自 PID、运行锁和进程${livenessText}${operationText}。`;
  banner.lastElementChild.textContent = allCoreOk ? "OPERATIONAL" : "DEGRADED";
  const navIndicator = $("[data-view='health'] .health-indicator");
  navIndicator.classList.toggle("is-degraded", !allCoreOk);
  navIndicator.setAttribute("aria-label", allCoreOk ? "系统正常" : "系统存在异常");
  const stopButton = $("#stopGateway");
  const restartButton = $("#restartGateway");
  stopButton.disabled = !gatewayRunning || !gateway.control_available || operationActive;
  restartButton.disabled = !gateway.control_available || operationActive;
  stopButton.textContent = operationActive && operation?.action === "stop" ? "停止中..." : "停止 Gateway";
  restartButton.textContent = operationActive && operation?.action === "restart" ? "重启中..." : "重启 Gateway";
  const cards = [
    { title: "Hermes Gateway", detail: `PID ${gateway.pid || "未运行"}`, ok: gatewayOk, leftLabel: "运行状态", left: gateway.gateway_state || "未知", rightLabel: "飞书连接", right: feishuState || "未知" },
    { title: "Codex CLI", detail: `${health.codex.model || "模型未配置"}`, ok: health.codex.available, leftLabel: "活动进程", left: String(health.workers.length), rightLabel: "CLI 文件", right: health.codex.available ? "存在" : "缺失" },
    { title: "提交历史", detail: "submissions.sqlite3", ok: health.history.available, leftLabel: "记录总数", left: String(health.history.records), rightLabel: "文件大小", right: formatBytes(health.history.size_bytes) },
    { title: "Gateway 日志", detail: "gateway.log", ok: health.logs.available, leftLabel: "文件状态", left: health.logs.available ? "可读取" : "不可用", rightLabel: "文件大小", right: formatBytes(health.logs.size_bytes) }
  ];
  $("#serviceGrid").innerHTML = cards.map((card) => `
    <article class="panel service-card"><div><span class="service-icon"><svg viewBox="0 0 24 24"><path d="M4 5h16v14H4zM8 9h8M8 13h5" /></svg></span><span class="status-badge ${card.ok ? "completed" : "failed"}">${card.ok ? "可用" : "不可用"}</span></div><h2>${escapeHtml(card.title)}</h2><p>${escapeHtml(card.detail)}</p><dl><div><dt>${escapeHtml(card.leftLabel)}</dt><dd>${escapeHtml(card.left)}</dd></div><div><dt>${escapeHtml(card.rightLabel)}</dt><dd>${escapeHtml(card.right)}</dd></div></dl></article>`).join("");
  renderAlertRules(gatewayAlert);
  renderWorkers();
  if (overview) renderOverviewStatus();
  if (currentConfig) renderConfigRestartNotice(currentConfig._restart_required === true);
  if (state.view === "cron") renderCronJobs();
}

function renderAlertRules(alert) {
  const container = $("#alertRuleTableBody");
  if (!container) return;
  const rule = alert?.rule;
  if (!rule) {
    container.innerHTML = '<tr><td colspan="6"><div class="data-empty"><strong>告警规则不可用</strong><span>请检查后台管理服务状态。</span></div></td></tr>';
    return;
  }
  const statusLabels = {
    starting: "启动中",
    monitoring: "监控中",
    pending: "计时中",
    alerted: "已告警",
    error: "异常",
    disabled: "已停用"
  };
  const statusClass = ["error", "alerted"].includes(alert.status) ? "failed" : rule.enabled ? "completed" : "recorded";
  container.innerHTML = `
    <tr data-alert-rule-id="${escapeHtml(rule.id)}">
      <td><input class="alert-rule-input" data-alert-field="name" maxlength="80" value="${escapeHtml(rule.name)}" aria-label="规则名称" /></td>
      <td><div class="alert-rule-target"><strong>${escapeHtml(rule.target)}</strong><small>${escapeHtml(rule.metric)}</small></div></td>
      <td><label class="alert-rule-condition"><span>${escapeHtml(rule.operator)}</span><input class="alert-rule-input" data-alert-field="threshold" type="number" min="1" max="1440" step="1" value="${Number(rule.threshold_minutes)}" aria-label="持续分钟数" /><span>分钟</span></label></td>
      <td><input class="alert-rule-input" data-alert-field="webhook" type="password" autocomplete="off" placeholder="${rule.webhook_configured ? "Webhook 已配置，留空保持不变" : "请输入飞书 Webhook"}" aria-label="飞书 Webhook" /></td>
      <td><div class="alert-rule-status"><label class="switch" title="启用告警规则"><input data-alert-field="enabled" type="checkbox" ${rule.enabled ? "checked" : ""} /><i></i></label><span class="status-badge ${statusClass}">${escapeHtml(statusLabels[alert.status] || "未知")}</span></div></td>
      <td><button class="primary-button alert-rule-save" data-alert-rule-save type="button">保存规则</button></td>
    </tr>`;
}

async function saveAlertRule(button) {
  const row = button.closest("[data-alert-rule-id]");
  if (!row) return;
  const threshold = Number(row.querySelector('[data-alert-field="threshold"]').value);
  const payload = {
    name: row.querySelector('[data-alert-field="name"]').value.trim(),
    threshold_minutes: threshold,
    enabled: row.querySelector('[data-alert-field="enabled"]').checked
  };
  const webhook = row.querySelector('[data-alert-field="webhook"]').value.trim();
  if (webhook) payload.webhook_url = webhook;
  button.disabled = true;
  button.textContent = "保存中...";
  try {
    await api(`/api/alert-rules/${encodeURIComponent(row.dataset.alertRuleId)}`, {
      method: "PUT",
      body: JSON.stringify(payload)
    });
    await refreshHealthData();
    showToast("告警规则已保存");
  } catch (error) {
    button.disabled = false;
    button.textContent = "保存规则";
    showToast(`告警规则保存失败：${error.message}`, "error");
  }
}

function cronState(job) {
  if (!job.enabled || job.state === "paused") return { label: "已暂停", className: "recorded", cardClass: "is-paused" };
  if (job.state === "error" || job.last_status === "error") return { label: "最近失败", className: "failed", cardClass: "is-failed" };
  if (job.state === "completed") return { label: "已完成", className: "completed", cardClass: "" };
  return { label: "已调度", className: "running", cardClass: "" };
}

function cronExecutionLabel(job) {
  if (job.no_agent) return `脚本直出 · ${job.script || "未配置脚本"}`;
  if (job.script) return `脚本采集 + Agent · ${job.script}`;
  if (job.skills?.length) return `Agent + ${job.skills.length} 个技能`;
  return "Hermes Agent";
}

function renderCronJobs() {
  const active = cronJobs.filter((job) => job.enabled && job.state !== "paused");
  const paused = cronJobs.filter((job) => !job.enabled || job.state === "paused");
  const nextJob = active
    .filter((job) => job.next_run_at && Number.isFinite(new Date(job.next_run_at).getTime()))
    .sort((left, right) => new Date(left.next_run_at) - new Date(right.next_run_at))[0];
  $("#cronTotalMetric").textContent = String(cronJobs.length);
  $("#cronActiveMetric").textContent = String(active.length);
  $("#cronPausedMetric").textContent = String(paused.length);
  $("#cronNextMetric").textContent = nextJob ? formatDate(nextJob.next_run_at) : "--";
  $("#cronNextName").textContent = nextJob?.name || "暂无待执行任务";
  $("#cronNavCount").textContent = String(active.length);

  const gatewayRunning = health?.gateway?.running === true && health?.gateway?.gateway_state === "running";
  const notice = $("#cronRuntimeNotice");
  notice.classList.toggle("is-stopped", !gatewayRunning);
  notice.querySelector("strong").textContent = gatewayRunning ? "Hermes 调度器随 Gateway 运行中" : "Gateway 未运行，定时任务不会自动执行";
  notice.querySelector("p").textContent = gatewayRunning
    ? "Gateway 每分钟检查到期任务；“安排执行”会将任务放入下一次调度周期。"
    : "可以继续创建和编辑任务；启动 Gateway 后会恢复 Hermes 原生调度。";

  const container = $("#cronJobList");
  if (!cronJobs.length) {
    container.innerHTML = '<div class="data-empty"><strong>还没有定时任务</strong><span>使用右侧编辑器创建第一个 Hermes 自动化。</span></div>';
    return;
  }
  container.innerHTML = cronJobs.map((job) => {
    const status = cronState(job);
    const prompt = job.prompt || (job.no_agent ? "该任务直接执行脚本，不调用 Agent。" : "该任务通过技能或脚本提供执行内容。");
    const tags = [
      cronExecutionLabel(job),
      job.model ? `model:${job.model}` : null,
      job.provider ? `provider:${job.provider}` : null,
      job.deliver ? `deliver:${job.deliver}` : null,
      job.repeat?.times ? `${job.repeat.completed || 0}/${job.repeat.times} 次` : "持续运行"
    ].filter(Boolean);
    const editable = Boolean(job.prompt) && !job.no_agent;
    return `<article class="cron-job-card ${status.cardClass}" data-cron-job-id="${escapeHtml(job.id)}">
      <div class="cron-job-main">
        <div class="cron-job-title"><strong>${escapeHtml(job.name || "未命名任务")}</strong><code>${escapeHtml(job.id)}</code><span class="status-badge ${status.className}">${status.label}</span></div>
        <p class="cron-job-prompt" title="${escapeHtml(prompt)}">${escapeHtml(prompt)}</p>
        <div class="cron-job-meta"><span>计划 <code>${escapeHtml(job.schedule || "未配置")}</code></span><span>上次 ${escapeHtml(formatDate(job.last_run_at))}</span>${job.last_error ? `<span class="negative" title="${escapeHtml(job.last_error)}">执行失败：${escapeHtml(shortId(job.last_error, 42))}</span>` : ""}</div>
        <div class="cron-job-tags">${tags.map((tag) => `<span>${escapeHtml(tag)}</span>`).join("")}</div>
      </div>
      <div class="cron-job-side">
        <div class="cron-job-next"><span>下次运行</span><strong>${escapeHtml(job.next_run_at ? formatDate(job.next_run_at) : "未安排")}</strong></div>
        <div class="cron-job-actions">
          <button class="secondary-button" data-cron-history="${escapeHtml(job.id)}" type="button">执行历史</button>
          ${editable ? `<button class="secondary-button" data-cron-edit="${escapeHtml(job.id)}" type="button" ${cronActionInFlight ? "disabled" : ""}>编辑</button>` : ""}
          <button class="secondary-button" data-cron-action="${job.enabled && job.state !== "paused" ? "pause" : "resume"}" data-cron-id="${escapeHtml(job.id)}" type="button" ${cronActionInFlight ? "disabled" : ""}>${job.enabled && job.state !== "paused" ? "暂停" : "恢复"}</button>
          <button class="secondary-button" data-cron-action="trigger" data-cron-id="${escapeHtml(job.id)}" type="button" ${cronActionInFlight ? "disabled" : ""}>安排执行</button>
          <button class="plain-button danger-text" data-cron-action="delete" data-cron-id="${escapeHtml(job.id)}" type="button" ${cronActionInFlight ? "disabled" : ""}>删除</button>
        </div>
      </div>
    </article>`;
  }).join("");
}

function renderCronRunList() {
  const container = $("#cronRunList");
  if (!cronHistory.runs.length) {
    container.innerHTML = '<div class="data-empty"><strong>暂无执行历史</strong><span>任务完成首次调度后，Hermes 保存的运行档案会显示在这里。</span></div>';
    return;
  }
  container.innerHTML = cronHistory.runs.map((run) => `
    <button class="cron-run-item ${run.id === selectedCronRunId ? "is-active" : ""}" data-cron-run-id="${escapeHtml(run.id)}" type="button">
      <i class="${escapeHtml(run.status)}"></i>
      <span><strong>${escapeHtml(run.status_label)}</strong><small>${escapeHtml(formatDate(run.ran_at))}</small></span>
      <span>${run.has_output ? escapeHtml(formatBytes(run.size_bytes)) : "无档案"}</span>
    </button>`).join("");
}

async function loadCronRunDetail(runId) {
  if (!cronHistory.job || !runId) return;
  selectedCronRunId = runId;
  renderCronRunList();
  const sequence = ++cronHistoryLoadSequence;
  $("#cronRunDetail").innerHTML = '<div class="data-loading">正在读取执行结果…</div>';
  try {
    const detail = await api(`/api/cron/jobs/${encodeURIComponent(cronHistory.job.id)}/runs/${encodeURIComponent(runId)}`);
    if (sequence !== cronHistoryLoadSequence) return;
    const errors = [detail.error, detail.delivery_error].filter(Boolean);
    $("#cronRunDetail").innerHTML = `
      <div class="cron-run-detail-header"><div><strong>${escapeHtml(detail.status_label)}</strong><small>${escapeHtml(formatDate(detail.ran_at))} · ${escapeHtml(detail.id)}</small></div><span class="status-badge ${escapeHtml(detail.status)}">${escapeHtml(detail.status_label)}</span></div>
      ${errors.length ? `<div class="cron-result-error">${errors.map((error) => escapeHtml(error)).join("<br>")}</div>` : ""}
      <div class="cron-result-block"><span>执行结果</span><pre class="cron-result-content">${escapeHtml(detail.result || (detail.has_output ? "本次运行未生成最终响应。" : "本次运行在生成输出档案前失败。"))}</pre></div>
      <details class="cron-log-details"><summary>查看完整执行日志</summary><pre class="cron-log-content">${escapeHtml(detail.log || detail.error || "没有可读取的运行档案。")}</pre></details>`;
  } catch (error) {
    if (sequence !== cronHistoryLoadSequence) return;
    $("#cronRunDetail").innerHTML = `<div class="data-empty"><strong>执行记录读取失败</strong><span>${escapeHtml(error.message)}</span></div>`;
  }
}

async function loadCronHistory(jobId) {
  const job = cronJobs.find((item) => item.id === jobId);
  if (!job) return;
  const sequence = ++cronHistoryLoadSequence;
  selectedCronRunId = null;
  cronHistory = { job, runs: [] };
  $("#cronHistoryPanel").hidden = false;
  $("#cronHistoryTitle").textContent = `${job.name || "未命名任务"} · 执行历史`;
  $("#cronHistorySummary").textContent = `任务 ${job.id} · 读取 Hermes cron/output 原生档案`;
  $("#cronRunList").innerHTML = '<div class="data-loading">正在读取执行历史…</div>';
  $("#cronRunDetail").innerHTML = '<div class="data-empty"><strong>正在准备历史记录</strong></div>';
  $("#cronHistoryPanel").scrollIntoView({ behavior: "smooth", block: "start" });
  try {
    const payload = await api(`/api/cron/jobs/${encodeURIComponent(jobId)}/runs`);
    if (sequence !== cronHistoryLoadSequence) return;
    cronHistory = payload;
    renderCronRunList();
    if (payload.runs.length) void loadCronRunDetail(payload.runs[0].id);
    else $("#cronRunDetail").innerHTML = '<div class="data-empty"><strong>暂无执行结果</strong><span>任务完成首次调度后可在此查看结果。</span></div>';
  } catch (error) {
    if (sequence !== cronHistoryLoadSequence) return;
    $("#cronRunList").innerHTML = `<div class="data-empty"><strong>执行历史读取失败</strong><span>${escapeHtml(error.message)}</span></div>`;
    $("#cronRunDetail").innerHTML = '<div class="data-empty"><strong>无法展示执行结果</strong></div>';
  }
}

function resetCronForm(job = null) {
  $("#cronJobId").value = job?.id || "";
  $("#cronName").value = job?.name || "";
  $("#cronSchedule").value = job?.schedule || "";
  $("#cronPrompt").value = job?.prompt || "";
  $("#cronDeliver").value = job?.deliver || "local";
  $("#cronEditorTitle").textContent = job ? "编辑定时任务" : "新建定时任务";
  $("#cronEditorHint").textContent = job ? `正在编辑 ${job.id}` : "填写任务提示词与 Hermes 支持的调度表达式。";
  $("#saveCronJob").textContent = job ? "保存任务" : "创建任务";
}

async function loadCronJobs({ quiet = false } = {}) {
  const sequence = ++cronLoadSequence;
  const button = $("#refreshCronJobs");
  button.disabled = true;
  try {
    const payload = await api("/api/cron/jobs");
    if (sequence !== cronLoadSequence) return;
    cronJobs = Array.isArray(payload) ? payload : [];
    renderCronJobs();
    $("#cronUpdatedAt").textContent = `更新于 ${new Date().toLocaleTimeString("zh-CN", { hour12: false })}`;
    if (!quiet) showToast(`已读取 ${cronJobs.length} 个定时任务`);
  } catch (error) {
    if (sequence !== cronLoadSequence) return;
    $("#cronJobList").innerHTML = `<div class="data-empty"><strong>定时任务读取失败</strong><span>${escapeHtml(error.message)}</span></div>`;
    showToast(`定时任务读取失败：${error.message}`, "error");
  } finally {
    if (sequence === cronLoadSequence) button.disabled = false;
  }
}

async function saveCronJob() {
  const form = $("#cronForm");
  if (cronActionInFlight || !form.reportValidity()) return;
  const jobId = $("#cronJobId").value;
  const body = {
    name: $("#cronName").value,
    schedule: $("#cronSchedule").value,
    prompt: $("#cronPrompt").value,
    deliver: $("#cronDeliver").value || "local"
  };
  cronActionInFlight = true;
  $("#saveCronJob").disabled = true;
  renderCronJobs();
  try {
    await api(jobId ? `/api/cron/jobs/${encodeURIComponent(jobId)}` : "/api/cron/jobs", {
      method: jobId ? "PUT" : "POST",
      body: JSON.stringify(body)
    });
    resetCronForm();
    await loadCronJobs({ quiet: true });
    showToast(jobId ? "定时任务已更新" : "定时任务已创建");
  } catch (error) {
    showToast(`定时任务保存失败：${error.message}`, "error");
  } finally {
    cronActionInFlight = false;
    $("#saveCronJob").disabled = false;
    renderCronJobs();
  }
}

async function runCronAction(action, jobId) {
  if (cronActionInFlight) return;
  const job = cronJobs.find((item) => item.id === jobId);
  if (!job) return;
  if (action === "delete" && !window.confirm(`删除定时任务“${job.name}”？任务输出目录也会由 Hermes 清理。`)) return;
  if (action === "trigger" && !window.confirm(`安排“${job.name}”在下一次 Gateway 调度周期执行？`)) return;
  cronActionInFlight = true;
  renderCronJobs();
  try {
    const path = action === "delete"
      ? `/api/cron/jobs/${encodeURIComponent(jobId)}`
      : `/api/cron/jobs/${encodeURIComponent(jobId)}/${action}`;
    await api(path, { method: action === "delete" ? "DELETE" : "POST", body: "{}" });
    if (action === "delete" && $("#cronJobId").value === jobId) resetCronForm();
    if (action === "delete" && cronHistory.job?.id === jobId) {
      cronHistoryLoadSequence += 1;
      cronHistory = { job: null, runs: [] };
      $("#cronHistoryPanel").hidden = true;
    }
    await loadCronJobs({ quiet: true });
    const labels = { pause: "任务已暂停", resume: "任务已恢复", trigger: "任务已安排到下一调度周期", delete: "任务已删除" };
    showToast(labels[action]);
  } catch (error) {
    showToast(`定时任务操作失败：${error.message}`, "error");
  } finally {
    cronActionInFlight = false;
    renderCronJobs();
  }
}

function renderRepository() {
  if (!repository) return;
  const guard = $("#repositoryGuard");
  const unavailable = repository.available === false;
  const blockedByWorkers = Number(repository.workers || 0) > 0;
  const dirty = Boolean(repository.dirty);
  guard.classList.toggle("is-warning", unavailable || blockedByWorkers || dirty);
  guard.classList.toggle("is-safe", !unavailable && !blockedByWorkers && !dirty);
  guard.querySelector("strong").textContent = unavailable
    ? repository.message || "CaseAgent 仓库不可用"
    : blockedByWorkers
      ? `${repository.workers} 个 Worker 正在运行，Git 写操作已锁定`
      : dirty
        ? "工作区存在本地变更；更新当前分支时将由远端版本覆盖"
        : "CaseAgent 工作区干净，可以执行受控 Git 操作";
  guard.querySelector("p").textContent = unavailable
    ? "请检查 /data/project/caseagent_project 的 Git 初始化状态。"
    : "操作目录固定为项目根仓库；不支持强制切换、自动合并或任意 Git 命令。";

  $("#repositoryBranch").textContent = repository.branch || "未检出";
  $("#repositoryUpstream").textContent = `上游 ${repository.upstream || "未配置"}`;
  $("#repositoryCommit").textContent = repository.commit || "无提交";
  $("#repositoryCommitTime").textContent = repository.latest?.committed_at ? formatDate(repository.latest.committed_at) : "尚无提交记录";
  $("#repositoryChangeCount").textContent = String(repository.changes?.total ?? "--");
  $("#repositoryChangeSummary").textContent = unavailable ? "状态不可用" : `${repository.changes?.staged || 0} 暂存 / ${repository.changes?.modified || 0} 修改 / ${repository.changes?.untracked || 0} 未跟踪`;
  $("#repositoryDivergence").textContent = repository.ahead == null || repository.behind == null ? "--" : `↑${repository.ahead} ↓${repository.behind}`;
  $("#repositoryRemoteSummary").textContent = `${repository.remotes?.length || 0} 个远端 / ${repository.remote_branches?.length || 0} 个远端分支`;

  const branchBadge = $("#repositoryBranchBadge");
  branchBadge.className = `status-badge ${unavailable ? "recorded" : dirty ? "failed" : "completed"}`;
  branchBadge.textContent = unavailable ? "状态不可用" : dirty ? "有本地变更" : "工作区干净";
  const remoteBadge = $("#repositoryRemoteBadge");
  remoteBadge.className = `status-badge ${repository.actions?.pull?.allowed ? "completed" : "recorded"}`;
  remoteBadge.textContent = repository.actions?.pull?.allowed ? "可更新" : "暂不可更新";

  const select = $("#repositoryBranchSelect");
  const targets = repository.switch_targets || [];
  select.innerHTML = targets.length
    ? '<option value="">选择目标分支</option>' + targets.map((item) => `<option value="${escapeHtml(item.ref)}">${escapeHtml(item.name)} · ${item.kind === "local" ? "本地" : "远端"} · ${escapeHtml(String(item.commit || "").slice(0, 8))}</option>`).join("")
    : '<option value="">没有可切换分支</option>';
  select.disabled = repositoryActionInFlight || !(repository.actions?.switch?.allowed && targets.length);
  $("#switchRepositoryBranch").disabled = true;
  $("#repositorySwitchReason").textContent = repository.actions?.switch?.reason || (dirty
    ? `当前 ${repository.changes?.total || 0} 项本地修改会保留并带到目标分支；有冲突时 Git 将拒绝切换。`
    : "选择目标分支后可执行切换；当前分支不会出现在列表中。");
  $("#pullRepository").hidden = unavailable;
  $("#pullRepository").disabled = repositoryActionInFlight || !repository.actions?.pull?.allowed;
  const pullBranch = repository.upstream?.startsWith("origin/") ? repository.upstream.slice(7) : "<当前分支>";
  $("#repositoryPullReason").textContent = repository.actions?.pull?.reason || `强制同步 origin/${pullBranch}，覆盖已跟踪修改并删除未跟踪文件。`;

  $("#repositoryLatestCommit").textContent = repository.latest?.commit || "--";
  $("#repositoryLatestSubject").textContent = repository.latest?.subject || "尚无提交信息";
  $("#repositoryLatestDate").textContent = repository.latest?.committed_at ? formatDate(repository.latest.committed_at) : "--";
}

async function loadRepository({ quiet = false } = {}) {
  if (repositoryActionInFlight) return;
  const sequence = ++repositoryLoadSequence;
  const button = $("#refreshRepository");
  button.disabled = true;
  try {
    const payload = await api("/api/repository");
    if (sequence !== repositoryLoadSequence) return;
    repository = payload;
    renderRepository();
    if (!quiet) $("#repositoryActivity").textContent = "仓库状态已刷新。";
  } catch (error) {
    if (sequence !== repositoryLoadSequence) return;
    repository = { available: false, message: `仓库状态读取失败：${error.message}`, actions: {} };
    renderRepository();
    $("#repositoryActivity").textContent = `仓库状态读取失败：${error.message}`;
    showToast(`仓库状态读取失败：${error.message}`, "error");
  } finally {
    if (sequence === repositoryLoadSequence) button.disabled = false;
  }
}

async function runRepositoryAction(action) {
  if (repositoryActionInFlight) return;
  const targetRef = $("#repositoryBranchSelect").value;
  const target = (repository?.switch_targets || []).find((item) => item.ref === targetRef);
  const actionLabels = { pull: "更新当前分支", switch: `切换到 ${target?.name || "目标分支"}` };
  if (action === "switch" && !target) return;
  const dirtySwitchWarning = action === "switch" && repository?.dirty
    ? `\n\n当前 ${repository.changes?.total || 0} 项本地修改将被保留并带到目标分支；有冲突时不会切换。`
    : "";
  const destructiveUpdateWarning = action === "pull"
    ? `\n\n当前分支将强制同步到远端，本地提交、已跟踪修改和未跟踪文件都会被永久覆盖。`
    : "";
  if (!window.confirm(`确认${actionLabels[action]}？${dirtySwitchWarning}${destructiveUpdateWarning}\n\n操作目录：caseagent`)) return;
  const sequence = ++repositoryLoadSequence;
  repositoryActionInFlight = true;
  renderRepository();
  $("#refreshRepository").disabled = true;
  $("#repositoryActivity").textContent = `正在${actionLabels[action]}…`;
  try {
    const body = action === "switch" ? { action, ref: target.ref, commit: target.commit } : { action };
    const result = await api("/api/repository/actions", { method: "POST", body: JSON.stringify(body) });
    if (sequence !== repositoryLoadSequence) return;
    repository = result.repository;
    repositoryActionInFlight = false;
    renderRepository();
    $("#repositoryActivity").textContent = `${new Date().toLocaleTimeString("zh-CN", { hour12: false })} · ${result.message}${result.command ? ` · ${result.command}` : ""}`;
    showToast(result.message);
  } catch (error) {
    if (sequence !== repositoryLoadSequence) return;
    repositoryActionInFlight = false;
    $("#repositoryActivity").textContent = `${actionLabels[action]}失败：${error.message}`;
    showToast(`Git 操作失败：${error.message}`, "error");
    await loadRepository({ quiet: true });
  } finally {
    if (sequence === repositoryLoadSequence) repositoryActionInFlight = false;
  }
}

function renderLogs(logs) {
  const container = $("#logViewer");
  if (!logs.length) {
    container.innerHTML = '<div class="data-empty"><strong>没有可读取的结构化日志</strong></div>';
    return;
  }
  container.innerHTML = logs.map((item) => {
    const level = item.level === "WARNING" ? "warn" : item.level === "ERROR" || item.level === "CRITICAL" ? "error" : "info";
    return `<div><time>${escapeHtml(item.timestamp.slice(11))}</time><span class="log-level ${level}">${escapeHtml(item.level)}</span><code title="${escapeHtml(item.logger)}">${escapeHtml(item.logger.split(".").slice(-2).join("."))}</code><p title="${escapeHtml(item.message)}">${escapeHtml(item.message)}</p></div>`;
  }).join("");
}

function applyConfigToForm(config) {
  currentConfig = config;
  const form = $("#configForm");
  const model = config.model?.default || "未配置";
  renderCodexModelOptions(model);
  const extra = config.platforms?.feishu?.extra || {};
  form.elements.enabled.checked = extra.caseagent_enabled !== false;
  form.elements.routeDm.checked = extra.caseagent_route_all_dm_messages !== false;
  form.elements.answerCard.checked = extra.caseagent_answer_card !== false;
  form.elements.concurrency.value = extra.caseagent_max_concurrent ?? 4;
  form.elements.timeout.value = Math.round((extra.caseagent_timeout_seconds ?? 900) / 60);
  form.elements.progressInterval.value = extra.caseagent_progress_update_seconds ?? 10;
  form.elements.busyMode.value = config.display?.busy_input_mode || "interrupt";
  form.elements.toolProgress.value = config.display?.tool_progress || "all";
  form.elements.toolProgressGrouping.value = config.display?.tool_progress_grouping || "accumulate";
  renderConfigRestartNotice(config._restart_required === true);
  setConfigDirty(false);
}

function renderConfigRestartNotice(required) {
  const notice = $("#configRestartNotice");
  notice.hidden = !required;
  $("#restartConfigGateway").disabled = !health?.gateway?.control_available || gatewayActionInFlight;
}

async function loadCodexModels() {
  try {
    const payload = await api("/api/codex/models");
    codexModels = Array.isArray(payload.models) ? payload.models : [];
    renderCodexModelOptions(currentConfig?.model?.default || "");
  } catch (error) {
    showToast(`Codex 模型目录读取失败：${error.message}`, "error");
  }
}

function renderCodexModelOptions(selectedModel) {
  const select = $("#codexModelSelect");
  if (!select) return;
  const models = [...codexModels];
  if (selectedModel && !models.some((item) => item.slug === selectedModel)) {
    models.unshift({ slug: selectedModel, display_name: `${selectedModel}（当前配置）` });
  }
  select.innerHTML = models.length
    ? models.map((item) => `<option value="${escapeHtml(item.slug)}">${escapeHtml(item.display_name || item.slug)}</option>`).join("")
    : `<option value="${escapeHtml(selectedModel)}">${escapeHtml(selectedModel || "模型目录不可用")}</option>`;
  select.value = selectedModel || models[0]?.slug || "";
}

function renderFeishuBotForm(profileId = $("#feishuBotSelectedId").value) {
  const bot = feishuBots.bots.find((item) => item.id === profileId);
  $("#feishuBotSelectedId").value = bot?.id || "";
  $("#feishuBotName").value = bot?.name || "";
  $("#feishuAppId").value = bot?.app_id || "";
  $("#feishuAppSecret").value = "";
  $("#activateFeishuBot").disabled = !bot || bot.active;
  $("#activateFeishuBot").textContent = bot?.active ? "当前机器人" : "切换为当前机器人";
  $("#deleteFeishuBot").hidden = !bot || bot.active;
  $("#feishuBotEditorTitle").textContent = bot ? bot.name : "新增飞书机器人";
  $("#feishuBotState").textContent = bot?.active
    ? "Gateway 当前使用此机器人"
    : bot ? "凭据已保存，尚未启用" : "填写 App ID 与 App Secret";
  $("#feishuBotBadge").className = `status-badge ${bot?.active ? "completed" : "recorded"}`;
  $("#feishuBotBadge").textContent = bot?.active ? "当前使用" : bot ? "已保存" : "新增";
  $("#feishuSecretHint").textContent = bot?.secret_configured
    ? "Secret 已配置；留空表示保持不变"
    : "新机器人必须填写 App Secret";
}

function renderFeishuBots(selectedId = null) {
  const resolvedId = selectedId && feishuBots.bots.some((bot) => bot.id === selectedId)
    ? selectedId : (feishuBots.active || feishuBots.bots[0]?.id || "");
  $("#feishuBotList").innerHTML = feishuBots.bots.length
    ? feishuBots.bots.map((bot) => `<button class="bot-profile-item ${bot.id === resolvedId ? "is-selected" : ""}" data-bot-profile-id="${escapeHtml(bot.id)}" type="button"><span class="user-avatar purple">${escapeHtml(userInitial(bot.name))}</span><span><strong>${escapeHtml(bot.name)}</strong><small>${escapeHtml(bot.app_id)}</small></span>${bot.active ? '<span class="status-badge completed">当前</span>' : ""}</button>`).join("")
    : '<div class="data-empty"><strong>尚未保存机器人</strong><span>点击“新增机器人”开始配置。</span></div>';
  renderFeishuBotForm(resolvedId);
}

async function loadFeishuBots() {
  try {
    feishuBots = await api("/api/feishu/bots");
    renderFeishuBots();
  } catch (error) {
    showToast(`飞书机器人配置读取失败：${error.message}`, "error");
  }
}

async function refreshConfig() {
  const sequence = ++configRefreshSequence;
  const config = await api("/api/config");
  if (sequence !== configRefreshSequence) return;
  if (state.configDirty) {
    currentConfig = config;
    renderConfigRestartNotice(config._restart_required === true);
    return;
  }
  applyConfigToForm(config);
}

function configPayload() {
  const form = $("#configForm");
  return {
    model: form.elements.model.value,
    caseagent_enabled: form.elements.enabled.checked,
    caseagent_route_all_dm_messages: form.elements.routeDm.checked,
    caseagent_answer_card: form.elements.answerCard.checked,
    caseagent_max_concurrent: Number(form.elements.concurrency.value),
    caseagent_timeout_seconds: Number(form.elements.timeout.value) * 60,
    caseagent_progress_update_seconds: Number(form.elements.progressInterval.value),
    busy_input_mode: form.elements.busyMode.value,
    tool_progress: form.elements.toolProgress.value,
    tool_progress_grouping: form.elements.toolProgressGrouping.value
  };
}

function setConfigDirty(dirty) {
  state.configDirty = dirty;
  const label = $("#saveState");
  label.classList.toggle("is-dirty", dirty);
  label.innerHTML = dirty ? "<i></i>存在未保存的更改" : "<i></i>当前有效配置已加载";
  $("#saveConfig").disabled = !dirty || configSaving;
}

function openCommandDialog() {
  commandTrigger = document.activeElement;
  $("#commandDialog").classList.add("is-open");
  $("#commandDialog").setAttribute("aria-hidden", "false");
  document.body.style.overflow = "hidden";
  setTimeout(() => $("#globalSearch").focus(), 20);
}

function closeCommandDialog() {
  $("#commandDialog").classList.remove("is-open");
  $("#commandDialog").setAttribute("aria-hidden", "true");
  $("#globalSearch").value = "";
  renderCommandResults("");
  if (!$("#sessionDrawer").classList.contains("is-open")) document.body.style.overflow = "";
  if (commandTrigger instanceof HTMLElement) commandTrigger.focus();
  commandTrigger = null;
}

function renderCommandResults(query) {
  const container = $("#commandResults");
  const normalized = query.trim().toLowerCase();
  if (!normalized) {
    container.innerHTML = `<p>快速前往</p><button data-command-view="sessions" type="button"><span class="command-symbol">⌁</span><span><strong>会话管理</strong><small>${webCasePage?.total || 0} 条工作台会话</small></span><kbd>G S</kbd></button><button data-command-view="users" type="button"><span class="command-symbol">U</span><span><strong>用户管理</strong><small>工作台注册审批与账号管理</small></span><kbd>G U</kbd></button><button data-command-view="cron" type="button"><span class="command-symbol">◷</span><span><strong>定时任务</strong><small>${cronJobs.length} 个 Hermes 自动化</small></span><kbd>G T</kbd></button><button data-command-view="config" type="button"><span class="command-symbol">⌘</span><span><strong>配置管理</strong><small>统一管理有效运行配置</small></span><kbd>G C</kbd></button><button data-command-view="health" type="button"><span class="command-symbol">∿</span><span><strong>系统健康</strong><small>文件、进程与实时日志</small></span><kbd>G H</kbd></button>`;
    return;
  }
  const matches = sessions.filter((session) => `${session.id} ${session.user} ${session.store} ${session.material}`.toLowerCase().includes(normalized)).slice(0, 8);
  container.innerHTML = `<p>真实会话结果 · ${matches.length}</p>${matches.length ? matches.map((session) => `<button data-command-session="${escapeHtml(session.id)}" type="button"><span class="command-symbol">CA</span><span><strong>${escapeHtml(session.store)} · ${escapeHtml(session.material)}</strong><small>${escapeHtml(shortId(session.id, 18))}</small></span><kbd>↵</kbd></button>`).join("") : '<div class="data-empty"><strong>没有匹配的历史记录</strong></div>'}`;
}

function renderWebCases(payload) {
  webCases = payload.items || [];
  webCasePage = payload.page || { limit: WEB_CASE_DISPLAY_LIMIT, offset: 0, total: webCases.length };
  const pageSize = webCasePage.limit || WEB_CASE_DISPLAY_LIMIT;
  const totalPages = Math.max(1, Math.ceil(webCasePage.total / pageSize));
  webCaseCurrentPage = Math.min(totalPages, Math.floor(webCasePage.offset / pageSize) + 1);
  const counts = webCases.reduce((result, job) => {
    const status = job.conversation_status || job.status;
    result[status] = (result[status] || 0) + 1;
    return result;
  }, {});
  const active = (counts.queued || 0) + (counts.running || 0) + (counts.cancelling || 0);
  const failures = (counts.failed || 0) + (counts.cancelled || 0) + (counts.interrupted || 0);
  $("#webActiveStat").textContent = active;
  $("#webCompletedStat").textContent = counts.completed || 0;
  $("#webFailureStat").textContent = failures;
  $("#webTotalStat").textContent = webCasePage.total;
  const body = $("#webCaseTableBody");
  body.innerHTML = webCases.map((job) => {
    const submission = job.submission || {};
    const ownerName = job.owner_display_name || job.owner;
    const status = job.conversation_status || job.status;
    const phase = job.conversation_phase || job.phase;
    const progress = job.conversation_progress ?? job.progress;
    const elapsed = job.conversation_duration_seconds ?? job.duration_seconds;
    const rating = job.conclusion_score;
    const ratingClass = rating == null ? "unrated" : rating >= 80 ? "high" : rating >= 60 ? "useful" : "low";
    const ratingText = rating == null ? "未评价" : `${rating} 分`;
    const active = ["waiting", "queued", "running", "cancelling"].includes(status);
    return `<tr data-web-case-id="${escapeHtml(job.id)}" tabindex="0"><td class="case-cell"><strong>${escapeHtml(shortId(job.id, 18))}</strong><small>${job.turn_count || 1} 轮 · ${escapeHtml(job.model || "未记录模型")}</small></td><td><div class="table-user"><span class="user-avatar purple">${escapeHtml(userInitial(ownerName))}</span><p><strong>${escapeHtml(ownerName)}</strong><small>工作台用户</small></p></div></td><td class="object-cell"><strong>${escapeHtml(submission.store || "--")} · ${escapeHtml(submission.material || "--")}</strong><small>${escapeHtml(submission.occurred_on || "日期未记录")}</small></td><td class="phase-cell ${status === "completed" ? "is-complete" : webStatusClass(status) === "failed" ? "is-failed" : ""}"><p>${escapeHtml(phase)}<span>${progress}%</span></p><span><i style="width:${Math.max(0, Math.min(100, progress || 0))}%"></i></span></td><td><span class="case-rating-badge ${ratingClass}">${ratingText}</span></td><td class="duration-cell">${escapeHtml(formatDate(job.created_at))}</td><td class="duration-cell">${escapeHtml(formatDuration(elapsed))}</td><td><span class="status-badge ${webStatusClass(status)}">${escapeHtml(webStatusLabel(status))}</span></td><td><div class="web-case-row-actions"><button class="row-action" data-web-case-id="${escapeHtml(job.id)}" type="button" aria-label="查看 Web 会话"><svg viewBox="0 0 24 24"><path d="m9 5 7 7-7 7" /></svg></button><button class="row-delete-action" data-delete-web-case="${escapeHtml(job.id)}" type="button" aria-label="删除 Web 会话" title="${active ? "执行中的会话不能删除" : "删除会话"}" ${active ? "disabled" : ""}><svg viewBox="0 0 24 24"><path d="M4 7h16M9 7V4h6v3M7 7l1 13h8l1-13M10 11v5M14 11v5" /></svg></button></div></td></tr>`;
  }).join("");
  $("#webCaseEmpty").hidden = webCases.length > 0;
  $("#webCasePagination").textContent = webCasePage.total
    ? `显示 ${webCasePage.offset + 1}-${webCasePage.offset + webCases.length}，共 ${webCasePage.total} 条持久化会话`
    : "暂无持久化会话";
  const pageItems = totalPages <= 7
    ? Array.from({ length: totalPages }, (_, index) => index + 1)
    : [
      1,
      ...(webCaseCurrentPage > 4 ? [null] : []),
      ...Array.from(
        { length: 3 },
        (_, index) => Math.min(totalPages - 1, Math.max(2, webCaseCurrentPage - 1)) + index
      ).filter((page, index, pages) => page < totalPages && pages.indexOf(page) === index),
      ...(webCaseCurrentPage < totalPages - 3 ? [null] : []),
      totalPages
    ];
  $("#webCasePageControls").innerHTML = `
    <button data-web-case-page="${webCaseCurrentPage - 1}" type="button" ${webCaseCurrentPage <= 1 ? "disabled" : ""}>上一页</button>
    ${pageItems.map((page) => page == null
      ? '<span class="pagination-ellipsis" aria-hidden="true">…</span>'
      : `<button class="${page === webCaseCurrentPage ? "is-current" : ""}" data-web-case-page="${page}" type="button" aria-label="第 ${page} 页" ${page === webCaseCurrentPage ? 'aria-current="page"' : ""}>${page}</button>`).join("")}
    <button data-web-case-page="${webCaseCurrentPage + 1}" type="button" ${webCaseCurrentPage >= totalPages ? "disabled" : ""}>下一页</button>`;
}

function webUserStatusLabel(status) {
  return { pending: "待审批", approved: "已通过", rejected: "已拒绝", disabled: "已停用" }[status] || status;
}

function renderWebUsers() {
  const approvalUsers = [...webUsers].sort(
    (left, right) => new Date(right.applied_at || 0) - new Date(left.applied_at || 0)
  );
  const filteredApprovals = webUserFilter === "all"
    ? approvalUsers
    : approvalUsers.filter((user) => user.status === webUserFilter);
  const totalPages = Math.max(1, Math.ceil(filteredApprovals.length / WEB_USER_PAGE_SIZE));
  webUserPage = Math.min(Math.max(1, webUserPage), totalPages);
  const pageStart = (webUserPage - 1) * WEB_USER_PAGE_SIZE;
  const visible = filteredApprovals.slice(pageStart, pageStart + WEB_USER_PAGE_SIZE);
  const counts = Object.fromEntries(["pending", "approved", "rejected", "disabled"].map((status) => [status, webUsers.filter((user) => user.status === status).length]));
  $("#pendingWebUsers").textContent = counts.pending;
  $("#approvedWebUsers").textContent = counts.approved;
  $("#blockedWebUsers").textContent = counts.rejected + counts.disabled;
  $("#totalWebUsers").textContent = webUsers.length;
  $("#pendingUserNavCount").textContent = counts.pending || "--";
  $("#webUserTableBody").innerHTML = visible.map((user) => {
    const statusClassName = user.status === "approved" ? "completed" : user.status === "pending" ? "pending" : "failed";
    const actions = user.status === "pending"
      ? `<button class="plain-button" data-review-user="${escapeHtml(user.username)}" data-review-status="approved" type="button">通过</button><button class="plain-button danger" data-review-user="${escapeHtml(user.username)}" data-review-status="rejected" type="button">拒绝</button>`
      : user.status === "approved"
        ? `<button class="plain-button danger" data-review-user="${escapeHtml(user.username)}" data-review-status="disabled" type="button">停用</button>`
        : `<button class="plain-button" data-review-user="${escapeHtml(user.username)}" data-review-status="approved" type="button">重新通过</button>`;
    return `<tr><td><div class="table-user"><span class="user-avatar purple">${escapeHtml(userInitial(user.display_name))}</span><p><strong>${escapeHtml(user.display_name)}</strong><small>${escapeHtml(user.username)}</small></p></div></td><td>${escapeHtml(formatDate(user.applied_at))}</td><td><span class="status-badge ${statusClassName}">${escapeHtml(webUserStatusLabel(user.status))}</span></td><td>${escapeHtml(user.reviewed_by || "尚未审批")}</td><td class="object-cell"><strong>${escapeHtml(user.review_note || "--")}</strong><small>${escapeHtml(formatDate(user.reviewed_at))}</small></td><td><div class="user-review-actions">${actions}</div></td></tr>`;
  }).join("");
  $("#webUserEmpty").hidden = visible.length > 0;
  $("#webUserPagination").textContent = filteredApprovals.length
    ? `显示第 ${pageStart + 1}-${pageStart + visible.length} 条，共 ${filteredApprovals.length} 条申请`
    : "当前筛选下没有注册申请";
  $("#webUserPageNumber").textContent = `${webUserPage} / ${totalPages}`;
  $("#webUserPrevPage").disabled = webUserPage <= 1;
  $("#webUserNextPage").disabled = webUserPage >= totalPages;
  const statistics = webUsers
    .filter((user) => Number(user.submissions || 0) > 0)
    .sort((left, right) => Number(right.submissions || 0) - Number(left.submissions || 0) || String(left.display_name).localeCompare(String(right.display_name)));
  const statsTotalPages = Math.max(1, Math.ceil(statistics.length / WEB_USER_STATS_PAGE_SIZE));
  webUserStatsPage = Math.min(Math.max(1, webUserStatsPage), statsTotalPages);
  const statsStart = (webUserStatsPage - 1) * WEB_USER_STATS_PAGE_SIZE;
  const visibleStatistics = statistics.slice(statsStart, statsStart + WEB_USER_STATS_PAGE_SIZE);
  $("#webUserStatsTableBody").innerHTML = visibleStatistics.map((user, index) => {
    const averageScore = user.average_score == null ? "未评价" : `${Number(user.average_score).toFixed(1).replace(/\.0$/, "")} 分`;
    const averageDuration = user.average_duration_seconds == null ? "未完成" : formatDuration(user.average_duration_seconds);
    return `<tr data-user-detail-source="web" data-user-detail-id="${escapeHtml(user.username)}" tabindex="0"><td><div class="table-user"><span class="usage-rank${statsStart + index < 3 ? " is-top" : ""}">${statsStart + index + 1}</span><span class="user-avatar purple">${escapeHtml(userInitial(user.display_name))}</span><p><strong>${escapeHtml(user.display_name)}</strong><small>${escapeHtml(user.username)}</small></p></div></td><td><strong>${user.submissions || 0}</strong></td><td>${escapeHtml(averageScore)}<small class="table-subline">${user.rated_count || 0} 个已评价</small></td><td class="duration-cell">${escapeHtml(averageDuration)}</td><td class="duration-cell">${escapeHtml(formatDate(user.last_active))}</td><td><button class="plain-button" type="button">查看明细</button></td></tr>`;
  }).join("");
  $("#webUserStatsEmpty").hidden = statistics.length > 0;
  $("#webUserStatsPagination").textContent = statistics.length
    ? `显示第 ${statsStart + 1}-${statsStart + visibleStatistics.length} 名，共 ${statistics.length} 个提交过 Case 的用户`
    : "暂无提交统计";
  $("#webUserStatsPageNumber").textContent = `${webUserStatsPage} / ${statsTotalPages}`;
  $("#webUserStatsPrevPage").disabled = webUserStatsPage <= 1;
  $("#webUserStatsNextPage").disabled = webUserStatsPage >= statsTotalPages;
}

function renderWebCaseUserFilter() {
  const select = $("#webCaseUserFilter");
  const options = [...webUsers]
    .sort((left, right) => String(left.display_name).localeCompare(String(right.display_name), "zh-CN"));
  select.innerHTML = `<option value="">全部用户</option>${options.map((user) => `<option value="${escapeHtml(user.username)}">${escapeHtml(user.display_name)} (${escapeHtml(user.username)})</option>`).join("")}`;
  select.value = state.webCaseUser;
}

async function loadWebUsers({ quiet = false } = {}) {
  const sequence = ++webUserLoadSequence;
  const button = $("#refreshWebUsers");
  if (button) button.disabled = true;
  if ($("#webUserUpdatedAt")) $("#webUserUpdatedAt").textContent = "正在同步...";
  try {
    const payload = await api("/api/web/users?status=all");
    if (sequence !== webUserLoadSequence) return;
    webUsers = payload;
    renderWebUsers();
    renderWebCaseUserFilter();
    if ($("#webUserUpdatedAt")) {
      $("#webUserUpdatedAt").textContent = `更新于 ${new Intl.DateTimeFormat("zh-CN", { hour: "2-digit", minute: "2-digit", second: "2-digit", hour12: false }).format(new Date())}`;
    }
    if (!quiet) showToast(`已同步 ${webUsers.length} 个工作台账号`);
  } catch (error) {
    if (sequence !== webUserLoadSequence) return;
    if ($("#webUserUpdatedAt")) $("#webUserUpdatedAt").textContent = "同步失败";
    showToast(`工作台用户读取失败：${error.message}`, "error");
  } finally {
    if (sequence === webUserLoadSequence && button) button.disabled = false;
  }
}

async function reviewWebUser(username, status) {
  const needsNote = ["rejected", "disabled"].includes(status);
  const note = needsNote ? window.prompt(status === "rejected" ? "填写拒绝原因" : "填写停用原因", "") : "";
  if (needsNote && note === null) return;
  try {
    await api(`/api/web/users/${encodeURIComponent(username)}`, {
      method: "PATCH",
      body: JSON.stringify({ status, review_note: note || "" })
    });
    await loadWebUsers({ quiet: true });
    showToast(`用户 ${username} 已更新为${webUserStatusLabel(status)}`);
  } catch (error) { showToast(`用户审批失败：${error.message}`, "error"); }
}

async function openUserDetail(source, userId) {
  try {
    const endpoint = source === "web"
      ? `/api/web/users/${encodeURIComponent(userId)}`
      : `/api/users/${encodeURIComponent(userId)}`;
    const payload = await api(endpoint);
    const user = payload.user;
    const sessions = payload.sessions || [];
    const name = user.display_name || user.username || user.operator_open_id;
    $("#userDetailSource").textContent = source === "web" ? "工作台用户" : "飞书用户";
    $("#userDetailSource").className = `status-badge ${source === "web" ? "running" : "completed"}`;
    $("#userDetailId").textContent = user.username || user.operator_open_id;
    $("#userDetailName").textContent = name;
    $("#userDetailSubtitle").textContent = source === "web"
      ? `审批状态：${webUserStatusLabel(user.status)}${user.review_note ? ` · ${user.review_note}` : ""}`
      : "基于飞书真实历史提交聚合";
    const submissions = source === "web" ? user.submissions || 0 : user.submissions || sessions.length;
    const secondary = source === "web"
      ? user.average_score == null ? "暂无评价" : `${Number(user.average_score).toFixed(1).replace(/\.0$/, "")} 分`
      : `${user.chat_count || 0} 个飞书会话`;
    const success = source === "web"
      ? user.average_duration_seconds == null ? "暂无已完成 Case" : formatDuration(user.average_duration_seconds)
      : user.success_rate == null ? "暂无终态" : `${user.success_rate}%`;
    $("#userDetailMeta").innerHTML = `<div><small>${source === "web" ? "Case 数量" : "历史提交"}</small><strong>${submissions}</strong></div><div><small>${source === "web" ? "平均分" : "使用范围"}</small><strong>${escapeHtml(secondary)}</strong></div><div><small>${source === "web" ? "平均耗时" : "完成情况"}</small><strong>${escapeHtml(success)}</strong></div><div><small>${source === "web" ? "最近提问时间" : "最近活跃"}</small><strong>${escapeHtml(formatDate(user.last_active || user.last_login_at))}</strong></div>`;
    $("#userDetailSessionCount").textContent = `${sessions.length} 条`;
    $("#userDetailSessions").innerHTML = sessions.length ? sessions.map((session) => {
      const submission = session.submission || session;
      const id = session.id || session.job_id;
      const status = session.conversation_status || session.status;
      const created = session.created_at || session.submitted_at;
      const badge = source === "web" ? webStatusClass(status) : statusClass(status);
      const label = source === "web" ? webStatusLabel(status) : (session.status_label || status);
      return `<article><div><strong>${escapeHtml(submission.store || "未记录门店")} · ${escapeHtml(submission.material || "未记录物料")}</strong><span class="status-badge ${badge}">${escapeHtml(label)}</span></div><p>${escapeHtml(submission.anomaly || session.phase || "未记录 Case 内容")}</p><small>${escapeHtml(shortId(id, 22))} · ${escapeHtml(session.model || "历史任务未记录模型")} · ${escapeHtml(formatDate(created))}</small></article>`;
    }).join("") : '<div class="data-empty"><strong>暂无历史提交</strong><span>该用户还没有发起过 Case。</span></div>';
    $("#userDetailDrawer").classList.add("is-open");
    $("#userDetailDrawer").setAttribute("aria-hidden", "false");
    $("#userDetailScrim").classList.add("is-open");
    document.body.style.overflow = "hidden";
  } catch (error) { showToast(`用户明细读取失败：${error.message}`, "error"); }
}

function closeUserDetail() {
  $("#userDetailDrawer").classList.remove("is-open");
  $("#userDetailDrawer").setAttribute("aria-hidden", "true");
  $("#userDetailScrim").classList.remove("is-open");
  document.body.style.overflow = "";
}

async function loadWebCases({ quiet = false } = {}) {
  const sequence = ++webCaseLoadSequence;
  const query = webCaseQuery(
    WEB_CASE_DISPLAY_LIMIT,
    (webCaseCurrentPage - 1) * WEB_CASE_DISPLAY_LIMIT
  );
  try {
    const payload = await api(`/api/web/cases?${query}`);
    if (sequence !== webCaseLoadSequence) return;
    const totalPages = Math.max(1, Math.ceil(payload.page.total / WEB_CASE_DISPLAY_LIMIT));
    if (webCaseCurrentPage > totalPages) {
      webCaseCurrentPage = totalPages;
      void loadWebCases({ quiet });
      return;
    }
    renderWebCases(payload);
    if (!quiet) showToast(`已读取 ${payload.page.total} 条 Web 会话`);
  } catch (error) {
    if (sequence !== webCaseLoadSequence) return;
    showToast(`Web 会话读取失败：${error.message}`, "error");
  }
}

function webCaseQuery(limit, offset) {
  const archived = state.webCaseFilter === "archived" ? "only" : "exclude";
  const status = state.webCaseFilter === "archived" ? "all" : state.webCaseFilter;
  const ratingUsesScore = ["eq", "gte", "lte"].includes(state.webCaseRatingMode);
  return new URLSearchParams({
    archived,
    status,
    search: state.webCaseSearch,
    owner: state.webCaseUser,
    rating: ratingUsesScore ? state.webCaseRating : state.webCaseRatingMode,
    rating_operator: ratingUsesScore ? state.webCaseRatingMode : "eq",
    limit: String(limit),
    offset: String(offset)
  });
}

function renderWebCaseDetail(conversation) {
  selectedWebCase = conversation;
  const turns = conversation.turns || [];
  const job = turns[turns.length - 1] || conversation;
  const submission = conversation.submission || job.submission || {};
  const rating = conversation.conclusion_score;
  const ratingLabel = rating == null ? "未评价" : webCaseRatingLabels[rating] || "已评价";
  const ratingClass = rating == null ? "unrated" : rating >= 80 ? "high" : rating >= 60 ? "useful" : "low";
  $("#webDrawerStatus").className = `status-badge ${webStatusClass(conversation.status)}`;
  $("#webDrawerStatus").textContent = webStatusLabel(conversation.status);
  $("#webDrawerId").textContent = conversation.id;
  $("#webDrawerTitle").textContent = `${submission.store || "--"} · ${submission.material || "--"}`;
  $("#webDrawerSubtitle").textContent = job.phase;
  $("#webDrawerMeta").innerHTML = `<div><small>提交用户</small><strong>${escapeHtml(conversation.owner_display_name || conversation.owner)}</strong></div><div><small>会话轮次</small><strong>${turns.length} 轮</strong></div><div><small>用户评分</small><strong>${rating == null ? "未评价" : `${rating} 分 · ${escapeHtml(ratingLabel)}`}</strong></div><div><small>${rating == null ? "提交时间" : "评价时间"}</small><strong>${escapeHtml(formatDate(rating == null ? conversation.created_at : conversation.conclusion_rated_at))}</strong></div>`;
  $("#webDrawerTimeline").innerHTML = turns.map((turn) => { const elapsed = turn.duration_seconds; return `<div class="web-turn-block"><div class="trace-summary"><p>第 ${turn.turn_number} 轮 · ${escapeHtml(turn.user_message || turn.submission.anomaly)}<br><small>${escapeHtml(turn.model || "模型未记录")} · 提交于 ${escapeHtml(formatDate(turn.created_at))} · ${elapsed == null ? (turn.codex_started_at ? "执行中" : "未执行") : escapeHtml(formatDuration(elapsed))}${turn.error ? ` · 失败原因：${escapeHtml(turn.error)}` : ""}</small></p><strong>${escapeHtml(webStatusLabel(turn.status))}</strong></div>${(turn.phases?.length ? turn.phases : [{ label: turn.phase, occurred_at: turn.created_at }]).map((phase, index, phases) => `<div class="timeline-item ${index === phases.length - 1 && !["completed", "failed", "cancelled", "interrupted"].includes(turn.status) ? "current" : ""}"><span class="timeline-icon"><svg viewBox="0 0 24 24"><path d="m6 12 4 4 8-9" /></svg></span><div class="timeline-copy"><strong>${escapeHtml(phase.label)}</strong><p>${escapeHtml(turn.phase)}</p></div><time>${escapeHtml(formatDate(phase.occurred_at, false))}</time></div>`).join("")}</div>`; }).join("");
  $("#webDrawerInput").innerHTML = `<div class="context-block"><span>日期 / 门店 / 物料</span><code>${escapeHtml(submission.occurred_on)} · ${escapeHtml(submission.store)} · ${escapeHtml(submission.material)}</code></div><div class="context-block"><span>追溯指标</span><p>${escapeHtml(submission.trace_target || "自动识别")}</p></div><div class="context-block"><span>异常说明</span><p>${escapeHtml(submission.anomaly)}</p></div>`;
  const resultState = conversation.status === "completed" ? "completed" : webStatusClass(conversation.status) === "failed" ? "failed" : "pending";
  const ratingCard = rating == null
    ? '<div class="web-case-rating unrated"><span>USER CASE RATING</span><strong>用户尚未评价本次 Case</strong><p>完成整体评价后，分数和评价时间会显示在这里。</p></div>'
    : `<div class="web-case-rating ${ratingClass}"><span>USER CASE RATING</span><strong><b>${rating}</b> 分 · ${escapeHtml(ratingLabel)}</strong><p>针对本次完整归因会话的整体评价 · ${escapeHtml(formatDate(conversation.conclusion_rated_at))}</p></div>`;
  $("#webDrawerResult").innerHTML = `<div class="evidence-state ${resultState}"><strong>${escapeHtml(webStatusLabel(conversation.status))}</strong><p>${escapeHtml(job.error || conversation.phase)}</p></div>${ratingCard}${turns.filter((turn) => turn.result?.reasons).map((turn) => {
    const question = turn.user_message || (Number(turn.turn_number) === 1 ? submission.anomaly : "未记录用户问题");
    const questionSummary = Number(turn.turn_number) === 1
      ? `日期：${submission.occurred_on || "--"} · 门店：${submission.store || "--"} · 物料：${submission.material || "--"} · 用户问题：${question || "初始归因"}`
      : question;
    return `<div class="reason-card"><span>第 ${turn.turn_number} 轮 CODEX RESULT</span><strong>${escapeHtml(questionSummary)}</strong><p>${escapeHtml(turn.result.reasons)}</p></div>`;
  }).join("") || '<div class="data-empty"><strong>尚无归因结果</strong><span>任务结束并持久化结果后展示。</span></div>'}`;
  $("#webDrawerFeedback").innerHTML = conversation.conclusion_feedback
    ? `<div class="web-feedback-card"><span>USER FEEDBACK</span><strong>用户对本次归因的建议</strong><p>${escapeHtml(conversation.conclusion_feedback)}</p><small>${escapeHtml(formatDate(conversation.conclusion_rated_at))}</small></div>`
    : '<div class="data-empty"><strong>用户未留下建议</strong><span>用户提交 Case 评价时填写的吐槽或改进建议会展示在这里。</span></div>';
  const active = turns.some((turn) => ["waiting", "queued", "running", "cancelling"].includes(turn.status));
  $("#cancelWebCase").hidden = !active;
  $("#cancelWebCase").disabled = job.status === "cancelling";
  $("#archiveWebCase").hidden = active;
  $("#archiveWebCase").textContent = conversation.archived ? "恢复会话" : "归档会话";
  $("#deleteWebCase").hidden = active;
  $("#webLogTurn").innerHTML = turns.map((turn) => `<option value="${escapeHtml(turn.id)}">第 ${turn.turn_number} 轮 · ${escapeHtml(webStatusLabel(turn.status))} · ${turn.event_count || 0} 条</option>`).join("");
}

async function openWebCaseDrawer(jobId) {
  try {
    const job = await api(`/api/web/cases/${encodeURIComponent(jobId)}`);
    renderWebCaseDetail(job);
    $("#webCaseDrawer").classList.add("is-open");
    $("#webCaseDrawer").setAttribute("aria-hidden", "false");
    $("#webCaseDrawerScrim").classList.add("is-open");
    document.body.style.overflow = "hidden";
  } catch (error) { showToast(`详情读取失败：${error.message}`, "error"); }
}

function closeWebCaseDrawer() {
  $("#webCaseDrawer").classList.remove("is-open");
  $("#webCaseDrawer").setAttribute("aria-hidden", "true");
  $("#webCaseDrawerScrim").classList.remove("is-open");
  if (!$("#sessionDrawer").classList.contains("is-open")) document.body.style.overflow = "";
}

async function deleteWebCase(jobId) {
  if (!window.confirm(`永久删除会话 ${jobId}？该会话的全部追问轮次、阶段和原始事件都会删除，且无法恢复。`)) return;
  try {
    await api(`/api/web/cases/${encodeURIComponent(jobId)}`, {
      method: "DELETE",
      body: JSON.stringify({ confirm_id: jobId })
    });
    if (selectedWebCase?.id === jobId) closeWebCaseDrawer();
    await loadWebCases({ quiet: true });
    showToast("会话已永久删除");
  } catch (error) { showToast(`删除失败：${error.message}`, "error"); }
}

async function loadWebCaseLogs() {
  const jobId = $("#webLogTurn").value;
  if (!jobId) return;
  $("#webLogList").innerHTML = '<div class="data-loading">正在读取 Codex 原始日志…</div>';
  try {
    const payload = await api(`/api/web/cases/${encodeURIComponent(jobId)}/events?limit=1000`);
    $("#webLogSummary").textContent = `${payload.items.length} / ${payload.total} 条原始事件 · 有限凭据脱敏`;
    $("#webLogList").innerHTML = payload.items.length ? payload.items.map((event) => `<article class="raw-event"><header><span class="raw-sequence">#${event.sequence}</span><span class="raw-event-name"><strong>${escapeHtml(rawEventTypeLabels[event.event_type] || "Codex 事件")}</strong><code>${escapeHtml(event.event_type)}</code><small>${escapeHtml(event.item_type || "顶层事件")}</small></span><span class="raw-event-meta"><span class="raw-badge truncated">原始</span><time>${escapeHtml(formatDate(event.occurred_at, false))}</time><em>${Number(event.stored_bytes || 0).toLocaleString()} B</em></span></header><pre>${escapeHtml(JSON.stringify(event.payload, null, 2))}</pre></article>`).join("") : '<div class="data-empty"><strong>暂无 Codex 原始日志</strong><span>排队任务启动后会实时写入事件。</span></div>';
  } catch (error) {
    $("#webLogList").innerHTML = `<div class="data-empty"><strong>日志读取失败</strong><span>${escapeHtml(error.message)}</span></div>`;
  }
}

function showToast(message, type = "success") {
  const toast = document.createElement("div");
  toast.className = `toast ${type}`;
  toast.textContent = message;
  $("#toastRegion").appendChild(toast);
  setTimeout(() => toast.remove(), 3500);
}

function closeSidebar() {
  $(".sidebar").classList.remove("is-open");
  $(".sidebar-scrim").classList.remove("is-open");
  $("#mobileMenu").setAttribute("aria-expanded", "false");
}

function csvCell(value) {
  let text = String(value ?? "");
  if (/^[=+\-@]/.test(text)) text = `'${text}`;
  return `"${text.replaceAll('"', '""')}"`;
}

function downloadText(content, filename, type) {
  const link = document.createElement("a");
  const url = URL.createObjectURL(new Blob([content], { type }));
  link.href = url;
  link.download = filename;
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

async function copyText(content, successMessage) {
  try {
    await navigator.clipboard.writeText(content);
    showToast(successMessage);
  } catch {
    showToast("浏览器未授予剪贴板权限，请使用导出功能", "error");
  }
}

function exportSessions() {
  const rows = filteredSessions();
  const headers = ["job_id", "source", "record_type", "model", "submitted_at", "updated_at", "status", "phase", "progress", "duration_seconds", "submitter", "chat_id", "thread_id", "occurred_on", "store", "material", "anomaly", "trace_target", "case_content", "attribution_result", "failure_reason"];
  const records = rows.map((session) => ({
    ...session,
    source: "feishu",
    submitter: session.operator_open_id,
    case_content: JSON.stringify({
      occurred_on: session.occurred_on,
      store: session.store,
      material: session.material,
      anomaly: session.anomaly,
      trace_target: session.trace_target || null
    }),
    attribution_result: session.result?.reasons || ""
  }));
  const csv = [headers, ...records.map((session) => headers.map((header) => session[header] ?? ""))]
    .map((row) => row.map(csvCell).join(","))
    .join("\n");
  downloadText(`\ufeff${csv}`, `caseagent-submissions-${new Date().toISOString().slice(0, 10)}.csv`, "text/csv;charset=utf-8");
  showToast(`已导出当前筛选结果 ${rows.length} 条`);
}

function asLearningCase(payload) {
  if (Array.isArray(payload?.rounds)) return payload;
  const turns = Array.isArray(payload?.turns) ? payload.turns : [];
  return {
    schema: "caseagent.learning-case.v1",
    case_content: payload?.conversation?.submission || turns[0]?.submission || {},
    rounds: turns.map((turn, index) => {
      const chain = {
        complete: Boolean(turn.codex_events?.complete),
        phases: (turn.phases || []).map((phase) => typeof phase === "string" ? phase : phase.label),
        events: (turn.codex_events?.items || [])
          .filter((event) => !["thread.started", "turn.completed"].includes(event.event_type))
          .map((event) => event.payload)
      };
      if (turn.error) chain.failure_reason = turn.error;
      return {
        round: turn.turn_number || index + 1,
        question: turn.user_message || turn.submission?.anomaly || "",
        result: turn.result || null,
        completion_chain: chain
      };
    })
  };
}

function learningCasesCsv(cases) {
  const headers = ["occurred_on", "store", "material", "anomaly", "trace_target", "attribution_chain"];
  const records = cases.map((item) => ({
    ...item.case_content,
    attribution_chain: JSON.stringify(item.rounds)
  }));
  return [headers, ...records.map((record) => headers.map((header) => record[header] ?? ""))]
    .map((row) => row.map(csvCell).join(","))
    .join("\n");
}

async function exportWebSessions() {
  if (!webCasePage?.total) {
    showToast("当前筛选条件下没有可导出的工作台会话", "error");
    return;
  }
  const button = $("#exportWebSessions");
  button.disabled = true;
  try {
    const summaries = [];
    let offset = 0;
    while (true) {
      const query = webCaseQuery(100, offset);
      const page = await api(`/api/web/cases?${query}`);
      summaries.push(...page.items);
      if (!page.page.has_more) break;
      if (!page.items.length) throw new Error("分页数据未继续返回");
      offset += page.items.length;
    }
    if (!summaries.length) {
      showToast("当前筛选条件下没有可导出的工作台会话", "error");
      return;
    }
    const cases = [];
    for (let index = 0; index < summaries.length; index += 10) {
      cases.push(...await Promise.all(
        summaries.slice(index, index + 10).map((item) => api(`/api/web/cases/${encodeURIComponent(item.id)}/export`))
      ));
    }
    const learningCases = cases.map(asLearningCase);
    const rounds = learningCases.reduce((total, item) => total + item.rounds.length, 0);
    downloadText(
      `\ufeff${learningCasesCsv(learningCases)}`,
      `caseagent-learning-cases-${new Date().toISOString().slice(0, 10)}.csv`,
      "text/csv;charset=utf-8"
    );
    showToast(`已导出 ${cases.length} 个 Case、${rounds} 轮结果与完成链路`);
  } catch (error) {
    showToast(`工作台会话导出失败：${error.message}`, "error");
  } finally {
    button.disabled = false;
  }
}

async function exportSelectedWebCase() {
  if (!selectedWebCase) return;
  const button = $("#exportWebCase");
  button.disabled = true;
  try {
    const payload = asLearningCase(await api(
      `/api/web/cases/${encodeURIComponent(selectedWebCase.id)}/export`
    ));
    downloadText(
      `\ufeff${learningCasesCsv([payload])}`,
      "caseagent-learning-case.csv",
      "text/csv;charset=utf-8"
    );
    showToast(`已导出 ${payload.rounds.length} 轮结果与完成链路`);
  } catch (error) {
    showToast(`完整 Case 导出失败：${error.message}`, "error");
  } finally {
    button.disabled = false;
  }
}

function downloadLogs() {
  const lines = logEvents.map((item) => `${item.timestamp}\t${item.level}\t${item.logger}\t${item.message}`);
  downloadText(lines.join("\n"), `caseagent-events-${new Date().toISOString().slice(0, 10)}.log`, "text/plain;charset=utf-8");
  showToast(`已下载 ${logEvents.length} 条结构化事件`);
}

async function loadData({ quiet = false } = {}) {
  const sequence = ++dataLoadSequence;
  const results = await Promise.allSettled([
    api("/api/overview"), api("/api/sessions"), api("/api/users"), api("/api/health"), api("/api/logs"), refreshConfig()
  ]);
  if (sequence !== dataLoadSequence) return;
  const errors = [];
  const [overviewResult, sessionsResult, usersResult, healthResult, logsResult, configResult] = results;
  if (overviewResult.status === "fulfilled") overview = overviewResult.value;
  else errors.push(`总览：${overviewResult.reason.message}`);
  if (sessionsResult.status === "fulfilled") sessions = sessionsResult.value.map(normalizeSession);
  else errors.push(`会话：${sessionsResult.reason.message}`);
  if (usersResult.status === "fulfilled") users = usersResult.value;
  else errors.push(`用户：${usersResult.reason.message}`);
  if (healthResult.status === "fulfilled") health = healthResult.value;
  else errors.push(`健康：${healthResult.reason.message}`);
  if (logsResult.status === "fulfilled") logEvents = logsResult.value;
  else errors.push(`事件：${logsResult.reason.message}`);
  if (configResult.status === "rejected") errors.push(`配置：${configResult.reason.message}`);

  if (overview && sessionsResult.status === "fulfilled") renderOverview();
  if (sessionsResult.status === "fulfilled") {
    renderSessionTable();
    renderUsers();
    if (state.selectedSession && $("#sessionDrawer").classList.contains("is-open")) {
      openSessionDrawer(state.selectedSession.id, { resetTab: false, focus: false });
    }
  }
  if (usersResult.status === "fulfilled" || sessionsResult.status === "fulfilled") renderSourceSummary();
  if (healthResult.status === "fulfilled") renderHealth();
  if (logsResult.status === "fulfilled") renderLogs(logEvents);
  if (errors.length) {
    showToast(`部分数据刷新失败：${errors.join("；")}`, "error");
    $$(".data-loading").forEach((item) => { item.textContent = "数据读取失败，请检查管理服务"; });
  } else if (!quiet) {
    showToast(`已读取 ${sessions.length} 条真实记录`);
  }
}

async function refreshHealthData() {
  dataLoadSequence += 1;
  const button = $("#refreshHealth");
  button.disabled = true;
  try {
    const [healthPayload, logs] = await Promise.all([api("/api/health"), api("/api/logs")]);
    health = healthPayload;
    logEvents = logs;
    renderHealth();
    renderLogs(logEvents);
    showToast("系统状态已刷新");
  } catch (error) {
    showToast(`状态刷新失败：${error.message}`, "error");
  } finally {
    button.disabled = false;
  }
}

async function runGatewayAction(action) {
  const gateway = health?.gateway || {};
  const label = action === "stop" ? "停止" : "重启";
  const warning = action === "stop"
    ? "停止 Gateway 会中断飞书消息接收，并可能终止正在执行的飞书 CaseAgent 任务。确认继续？"
    : "重启 Gateway 会短暂中断飞书消息接收，并可能终止正在执行的飞书 CaseAgent 任务。确认继续？";
  if (!window.confirm(warning)) return false;
  gatewayActionInFlight = true;
  renderHealth();
  try {
    const result = await api(`/api/gateway/${action}`, { method: "POST", body: "{}" });
    if (health?.gateway) health.gateway.operation = result.operation;
    renderHealth();
    showToast(`Gateway ${label}命令已提交`);
    if (result.operation?.state === "running") await pollGatewayAction(action, gateway.pid || null);
    else await refreshHealthData();
    return true;
  } catch (error) {
    showToast(`Gateway ${label}失败：${error.message}`, "error");
    return false;
  } finally {
    gatewayActionInFlight = false;
    renderHealth();
  }
}

async function pollGatewayAction(action, oldPid) {
  for (let attempt = 0; attempt < 120; attempt += 1) {
    await new Promise((resolve) => setTimeout(resolve, 1000));
    const payload = await api("/api/health");
    health = payload;
    renderHealth();
    const gateway = payload.gateway || {};
    const reachedTarget = action === "stop"
      ? gateway.running === false
      : gateway.running === true && gateway.pid !== oldPid;
    if (reachedTarget || gateway.operation?.state === "succeeded") {
      showToast(`Gateway 已${action === "stop" ? "停止" : "重启"}`);
      return;
    }
    if (gateway.operation?.state === "failed") {
      throw new Error(gateway.operation.error || "Gateway 管理命令执行失败");
    }
  }
  throw new Error("等待 Gateway 状态变更超时");
}

function closeFilterPopover() {
  $("#filterPopover").hidden = true;
  $("#filterButton").setAttribute("aria-expanded", "false");
}

function initializeEvents() {
  document.addEventListener("click", (event) => {
    const userReview = event.target.closest("[data-review-user]");
    if (userReview) void reviewWebUser(userReview.dataset.reviewUser, userReview.dataset.reviewStatus);
    const userDetail = event.target.closest("[data-user-detail-id]");
    if (userDetail && !userReview) void openUserDetail(userDetail.dataset.userDetailSource, userDetail.dataset.userDetailId);
    const nav = event.target.closest("[data-view]");
    if (nav) switchView(defaultManagementView(nav.dataset.view));
    const viewLink = event.target.closest("[data-view-link]");
    if (viewLink) switchView(defaultManagementView(viewLink.dataset.viewLink));
    const sessionTarget = event.target.closest("[data-session-id]");
    if (sessionTarget) openSessionDrawer(sessionTarget.dataset.sessionId);
    const webCaseDelete = event.target.closest("[data-delete-web-case]");
    if (webCaseDelete) {
      void deleteWebCase(webCaseDelete.dataset.deleteWebCase);
      return;
    }
    const webCaseTarget = event.target.closest("[data-web-case-id]");
    if (webCaseTarget) void openWebCaseDrawer(webCaseTarget.dataset.webCaseId);
    const botProfile = event.target.closest("[data-bot-profile-id]");
    if (botProfile) {
      $$("[data-bot-profile-id]").forEach((item) => item.classList.toggle("is-selected", item === botProfile));
      renderFeishuBotForm(botProfile.dataset.botProfileId);
    }
    const tableTab = event.target.closest("#sessionTabs [data-status]");
    if (tableTab) {
      state.sessionFilter = tableTab.dataset.status;
      $$("#sessionTabs button").forEach((button) => button.classList.toggle("is-active", button === tableTab));
      renderSessionTable();
    }
    const drawerTab = event.target.closest("[data-drawer-tab]");
    if (drawerTab) {
      $$("[data-drawer-tab]").forEach((button) => button.classList.toggle("is-active", button === drawerTab));
      $$("[data-drawer-pane]").forEach((pane) => pane.classList.toggle("is-active", pane.dataset.drawerPane === drawerTab.dataset.drawerTab));
      if (drawerTab.dataset.drawerTab === "raw" && state.selectedSession?.record_type === "job" && currentRawEvents.length === 0) {
        void loadRawEvents(state.selectedSession.id);
      }
    }
    const webDrawerTab = event.target.closest("[data-web-drawer-tab]");
    if (webDrawerTab) {
      $$('[data-web-drawer-tab]').forEach((button) => button.classList.toggle("is-active", button === webDrawerTab));
      $$('[data-web-drawer-pane]').forEach((pane) => pane.classList.toggle("is-active", pane.dataset.webDrawerPane === webDrawerTab.dataset.webDrawerTab));
      if (webDrawerTab.dataset.webDrawerTab === "logs") void loadWebCaseLogs();
    }
    const webStatusTab = event.target.closest("#webCaseTabs [data-web-status]");
    if (webStatusTab) {
      state.webCaseFilter = webStatusTab.dataset.webStatus;
      webCaseCurrentPage = 1;
      $$("#webCaseTabs button").forEach((button) => button.classList.toggle("is-active", button === webStatusTab));
      void loadWebCases();
    }
    const webCasePageButton = event.target.closest("#webCasePageControls [data-web-case-page]");
    if (webCasePageButton && !webCasePageButton.disabled) {
      webCaseCurrentPage = Number(webCasePageButton.dataset.webCasePage);
      void loadWebCases({ quiet: true });
    }
    const webUserTab = event.target.closest("#webUserTabs [data-user-status]");
    if (webUserTab) {
      webUserFilter = webUserTab.dataset.userStatus;
      webUserPage = 1;
      $$("#webUserTabs button").forEach((button) => button.classList.toggle("is-active", button === webUserTab));
      renderWebUsers();
    }
    const hermesOverviewTab = event.target.closest("[data-hermes-overview-tab]");
    if (hermesOverviewTab) {
      $$('[data-hermes-overview-tab]').forEach((button) => button.classList.toggle("is-active", button === hermesOverviewTab));
      $$('[data-hermes-overview-pane]').forEach((pane) => pane.classList.toggle("is-active", pane.dataset.hermesOverviewPane === hermesOverviewTab.dataset.hermesOverviewTab));
    }
    const configAnchor = event.target.closest("[data-config-anchor]");
    if (configAnchor) {
      $$("[data-config-anchor]").forEach((button) => button.classList.toggle("is-active", button === configAnchor));
      $(`#config-${configAnchor.dataset.configAnchor}`).scrollIntoView({ behavior: "smooth", block: "start" });
    }
    const commandView = event.target.closest("[data-command-view]");
    if (commandView) { switchView(defaultManagementView(commandView.dataset.commandView)); closeCommandDialog(); }
    const commandSession = event.target.closest("[data-command-session]");
    if (commandSession) { closeCommandDialog(); openSessionDrawer(commandSession.dataset.commandSession); }
    const cronEdit = event.target.closest("[data-cron-edit]");
    if (cronEdit) {
      const job = cronJobs.find((item) => item.id === cronEdit.dataset.cronEdit);
      if (job) { resetCronForm(job); $("#cronName").focus(); }
    }
    const cronHistoryButton = event.target.closest("[data-cron-history]");
    if (cronHistoryButton) void loadCronHistory(cronHistoryButton.dataset.cronHistory);
    const cronRun = event.target.closest("[data-cron-run-id]");
    if (cronRun) void loadCronRunDetail(cronRun.dataset.cronRunId);
    const cronAction = event.target.closest("[data-cron-action]");
    if (cronAction) void runCronAction(cronAction.dataset.cronAction, cronAction.dataset.cronId);
    if (!event.target.closest("#filterPopover") && !event.target.closest("#filterButton")) closeFilterPopover();
  });

  $("#mobileMenu").addEventListener("click", () => {
    $(".sidebar").classList.add("is-open");
    $(".sidebar-scrim").classList.add("is-open");
    $("#mobileMenu").setAttribute("aria-expanded", "true");
  });
  $("[data-close-sidebar]").addEventListener("click", closeSidebar);
  $("#closeDrawer").addEventListener("click", closeSessionDrawer);
  $("#drawerScrim").addEventListener("click", closeSessionDrawer);
  $("#commandSearch").addEventListener("click", openCommandDialog);
  $("#commandDialog").addEventListener("click", (event) => { if (event.target === $("#commandDialog")) closeCommandDialog(); });
  $("#globalSearch").addEventListener("input", (event) => renderCommandResults(event.target.value));
  document.addEventListener("keydown", (event) => {
    if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "k") { event.preventDefault(); openCommandDialog(); }
    const targetIsInput = event.target instanceof HTMLInputElement
      || event.target instanceof HTMLTextAreaElement
      || event.target instanceof HTMLSelectElement;
    if (!targetIsInput && !event.metaKey && !event.ctrlKey && !event.altKey) {
      const key = event.key.toLowerCase();
      if (key === "g") navigationPrefixAt = Date.now();
      else if (Date.now() - navigationPrefixAt < 1000 && { s: "sessions", u: "users", t: "cron", c: "config", h: "health" }[key]) {
        event.preventDefault();
        switchView(defaultManagementView({ s: "sessions", u: "users", t: "cron", c: "config", h: "health" }[key]));
        navigationPrefixAt = 0;
      }
    }
    const sessionRow = event.target.closest?.("#sessionTableBody tr[data-session-id]");
    if (sessionRow && (event.key === "Enter" || event.key === " ")) {
      event.preventDefault();
      openSessionDrawer(sessionRow.dataset.sessionId);
    }
    const userRow = event.target.closest("[data-user-detail-id]");
    if (userRow && (event.key === "Enter" || event.key === " ")) {
      event.preventDefault();
      void openUserDetail(userRow.dataset.userDetailSource, userRow.dataset.userDetailId);
    }
    if (event.key === "Escape") {
      if ($("#commandDialog").classList.contains("is-open")) closeCommandDialog();
      else if ($("#sessionDrawer").classList.contains("is-open")) closeSessionDrawer();
      else if ($("#webCaseDrawer").classList.contains("is-open")) closeWebCaseDrawer();
      else if ($("#userDetailDrawer").classList.contains("is-open")) closeUserDetail();
      else if (!$("#filterPopover").hidden) closeFilterPopover();
      else closeSidebar();
    }
  });

  $("#sessionSearch").addEventListener("input", (event) => { state.search = event.target.value; renderSessionTable(); });
  $("#webCaseSearch").addEventListener("input", (event) => {
    state.webCaseSearch = event.target.value;
    webCaseCurrentPage = 1;
    void loadWebCases({ quiet: true });
  });
  $("#webCaseUserFilter").addEventListener("change", (event) => {
    state.webCaseUser = event.target.value;
    webCaseCurrentPage = 1;
    void loadWebCases({ quiet: true });
  });
  $("#webCaseRatingMode").addEventListener("change", (event) => {
    state.webCaseRatingMode = event.target.value;
    $("#webCaseRatingFilter").hidden = !["eq", "gte", "lte"].includes(state.webCaseRatingMode);
    webCaseCurrentPage = 1;
    void loadWebCases({ quiet: true });
  });
  $("#webCaseRatingFilter").addEventListener("change", (event) => {
    state.webCaseRating = event.target.value;
    webCaseCurrentPage = 1;
    void loadWebCases({ quiet: true });
  });
  $("#refreshWebCases").addEventListener("click", () => void loadWebCases());
  $("#refreshWebUsers").addEventListener("click", () => void loadWebUsers());
  $("#webUserPrevPage").addEventListener("click", () => {
    if (webUserPage > 1) { webUserPage -= 1; renderWebUsers(); }
  });
  $("#webUserNextPage").addEventListener("click", () => {
    webUserPage += 1;
    renderWebUsers();
  });
  $("#webUserStatsPrevPage").addEventListener("click", () => {
    if (webUserStatsPage > 1) { webUserStatsPage -= 1; renderWebUsers(); }
  });
  $("#webUserStatsNextPage").addEventListener("click", () => {
    webUserStatsPage += 1;
    renderWebUsers();
  });
  $("#closeWebCaseDrawer").addEventListener("click", closeWebCaseDrawer);
  $("#webCaseDrawerScrim").addEventListener("click", closeWebCaseDrawer);
  $("#closeUserDetail").addEventListener("click", closeUserDetail);
  $("#userDetailScrim").addEventListener("click", closeUserDetail);
  $("#webLogTurn").addEventListener("change", () => void loadWebCaseLogs());
  $("#refreshWebLogs").addEventListener("click", () => void loadWebCaseLogs());
  $("#cancelWebCase").addEventListener("click", async () => {
    if (!selectedWebCase || !window.confirm("确认取消此 Web 归因任务？")) return;
    try {
      const job = await api(`/api/web/cases/${encodeURIComponent(selectedWebCase.id)}/cancel`, { method: "POST", body: "{}" });
      renderWebCaseDetail(job);
      await loadWebCases({ quiet: true });
      showToast("取消请求已提交");
    } catch (error) { showToast(`取消失败：${error.message}`, "error"); }
  });
  $("#archiveWebCase").addEventListener("click", async () => {
    if (!selectedWebCase) return;
    const archived = !selectedWebCase.archived;
    try {
      const job = await api(`/api/web/cases/${encodeURIComponent(selectedWebCase.id)}`, { method: "PATCH", body: JSON.stringify({ archived }) });
      renderWebCaseDetail(job);
      await loadWebCases({ quiet: true });
      showToast(archived ? "Web 会话已归档" : "Web 会话已恢复");
    } catch (error) { showToast(`会话操作失败：${error.message}`, "error"); }
  });
  $("#deleteWebCase").addEventListener("click", () => {
    if (selectedWebCase) void deleteWebCase(selectedWebCase.id);
  });
  $("#copyWebCaseId").addEventListener("click", () => {
    if (selectedWebCase) void copyText(selectedWebCase.id, "Web 任务 ID 已复制");
  });
  $("#exportWebCase").addEventListener("click", () => void exportSelectedWebCase());
  $("#rawEventSearch").addEventListener("input", renderRawEvents);
  $("#rawEventTypeFilter").addEventListener("change", renderRawEvents);
  $("#refreshRawEvents").addEventListener("click", () => {
    if (state.selectedSession?.record_type === "job") void loadRawEvents(state.selectedSession.id);
  });
  $("#copyRawEvents").addEventListener("click", () => {
    const items = filteredRawEvents();
    if (items.length) void copyText(JSON.stringify(items, null, 2), `已复制 ${items.length} 个原始事件`);
  });
  $("#exportRawEvents").addEventListener("click", () => {
    const items = filteredRawEvents();
    if (!items.length || !state.selectedSession) return;
    downloadText(JSON.stringify({ job_id: state.selectedSession.id, events: items }, null, 2), `${state.selectedSession.id}-codex-events.json`, "application/json;charset=utf-8");
    showToast(`已导出 ${items.length} 个原始事件`);
  });
  $("#filterButton").addEventListener("click", () => {
    const open = $("#filterPopover").hidden;
    $("#filterPopover").hidden = !open;
    $("#filterButton").setAttribute("aria-expanded", String(open));
  });
  $("#applyFilters").addEventListener("click", () => { state.dateFilter = $("#sessionDateFilter").value; renderSessionTable(); closeFilterPopover(); });
  $("#rangeSelect").addEventListener("change", (event) => { state.overviewRange = Number(event.target.value); renderOverview(); });
  $("#userRangeSelect").addEventListener("change", (event) => { state.userRange = event.target.value === "all" ? "all" : Number(event.target.value); renderUsers(); });
  $("#hermesSkillSearch").addEventListener("input", renderHermesSkills);
  $("#refreshCronJobs").addEventListener("click", async () => {
    const selectedJobId = cronHistory.job?.id;
    await loadCronJobs();
    if (selectedJobId && cronJobs.some((job) => job.id === selectedJobId)) {
      await loadCronHistory(selectedJobId);
    }
  });
  $("#newCronJob").addEventListener("click", () => { resetCronForm(); $("#cronName").focus(); });
  $("#closeCronEditor").addEventListener("click", () => resetCronForm());
  $("#closeCronHistory").addEventListener("click", () => {
    cronHistoryLoadSequence += 1;
    selectedCronRunId = null;
    cronHistory = { job: null, runs: [] };
    $("#cronHistoryPanel").hidden = true;
  });
  $("#cancelCronEdit").addEventListener("click", () => resetCronForm());
  $("#cronForm").addEventListener("submit", (event) => { event.preventDefault(); void saveCronJob(); });
  $("#refreshRepository").addEventListener("click", () => void loadRepository());
  $("#repositoryBranchSelect").addEventListener("change", (event) => {
    $("#switchRepositoryBranch").disabled = repositoryActionInFlight || !event.target.value || !repository?.actions?.switch?.allowed;
  });
  $("#pullRepository").addEventListener("click", () => void runRepositoryAction("pull"));
  $("#switchRepositoryBranch").addEventListener("click", () => void runRepositoryAction("switch"));
  $("#exportSessions").addEventListener("click", exportSessions);
  $("#exportWebSessions").addEventListener("click", () => void exportWebSessions());
  $("#downloadLogs").addEventListener("click", downloadLogs);
  $("#copySessionId").addEventListener("click", async () => {
    if (!state.selectedSession) return;
    await copyText(state.selectedSession.id, "Job ID 已复制");
  });
  $("#copySessionSnapshot").addEventListener("click", () => {
    if (state.selectedSession) void copyText(JSON.stringify(state.selectedSession, null, 2), "会话 JSON 已复制");
  });
  $("#refreshSession").addEventListener("click", async () => {
    const button = $("#refreshSession");
    button.disabled = true;
    try { await loadData({ quiet: true }); showToast("会话详情已刷新"); }
    finally { button.disabled = false; }
  });

  const configForm = $("#configForm");
  const markConfigDirty = (event) => {
    if (event.target.closest?.("[data-feishu-credential]")) return;
    configEditVersion += 1;
    setConfigDirty(true);
  };
  configForm.addEventListener("input", markConfigDirty);
  configForm.addEventListener("change", markConfigDirty);
  $("#saveConfig").addEventListener("click", async () => {
    if (configSaving || !configForm.reportValidity()) return;
    const savedEditVersion = configEditVersion;
    const button = $("#saveConfig");
    configSaving = true;
    button.disabled = true;
    button.textContent = "正在保存…";
    try {
      configRefreshSequence += 1;
      const headers = currentConfig?._revision ? { "If-Match": `"${currentConfig._revision}"` } : {};
      const result = await api("/api/config", { method: "PUT", headers, body: JSON.stringify(configPayload()) });
      result.config._restart_required = result.restart_required === true;
      renderConfigRestartNotice(result.config._restart_required);
      if (savedEditVersion === configEditVersion) {
        applyConfigToForm(result.config);
      } else {
        currentConfig = result.config;
        setConfigDirty(true);
      }
      showToast(savedEditVersion === configEditVersion
        ? (result.restart_required ? "配置已写入，重启 Gateway 后生效" : "配置已生效")
        : "保存完成；保存期间的新更改仍未保存");
    } catch (error) {
      if (error.status === 409) void refreshConfig().catch(() => {});
      showToast(`配置保存失败：${error.message}`, "error");
    } finally {
      configSaving = false;
      button.textContent = "保存配置";
      setConfigDirty(state.configDirty);
    }
  });
  $("#resetConfig").addEventListener("click", () => { if (currentConfig) applyConfigToForm(currentConfig); });
  $("#restartConfigGateway").addEventListener("click", async () => {
    const button = $("#restartConfigGateway");
    button.disabled = true;
    const restarted = await runGatewayAction("restart");
    if (restarted) {
      if (currentConfig) currentConfig._restart_required = false;
      renderConfigRestartNotice(false);
      await refreshConfig().catch(() => {});
    } else {
      renderConfigRestartNotice(true);
    }
  });
  $("#newFeishuBot").addEventListener("click", () => {
    $$("[data-bot-profile-id]").forEach((item) => item.classList.remove("is-selected"));
    renderFeishuBotForm("");
    $("#feishuBotName").focus();
  });
  $("#saveFeishuBot").addEventListener("click", async () => {
    const button = $("#saveFeishuBot");
    button.disabled = true;
    try {
      const selectedId = $("#feishuBotSelectedId").value;
      feishuBots = await api("/api/feishu/bots", {
        method: "PUT",
        body: JSON.stringify({
          id: selectedId,
          name: $("#feishuBotName").value,
          app_id: $("#feishuAppId").value,
          app_secret: $("#feishuAppSecret").value
        })
      });
      const saved = feishuBots.bots.find((bot) => bot.app_id === $("#feishuAppId").value);
      renderFeishuBots(saved?.id);
      showToast(saved?.active ? "机器人凭据已更新，重启 Gateway 后生效" : "飞书机器人已保存");
    } catch (error) { showToast(`飞书机器人保存失败：${error.message}`, "error"); }
    finally { button.disabled = false; }
  });
  $("#activateFeishuBot").addEventListener("click", async () => {
    const profileId = $("#feishuBotSelectedId").value;
    if (!profileId) return;
    const button = $("#activateFeishuBot");
    button.disabled = true;
    try {
      feishuBots = await api(`/api/feishu/bots/${encodeURIComponent(profileId)}/select`, { method: "POST", body: "{}" });
      renderFeishuBots(profileId);
      showToast("当前飞书机器人已切换，重启 Gateway 后生效");
    } catch (error) { showToast(`机器人切换失败：${error.message}`, "error"); }
    finally { button.disabled = false; }
  });
  $("#deleteFeishuBot").addEventListener("click", async () => {
    const profileId = $("#feishuBotSelectedId").value;
    const bot = feishuBots.bots.find((item) => item.id === profileId);
    if (!bot || bot.active || !window.confirm(`删除机器人配置“${bot.name}”？`)) return;
    try {
      feishuBots = await api(`/api/feishu/bots/${encodeURIComponent(profileId)}`, { method: "DELETE", body: "{}" });
      renderFeishuBots();
      showToast("飞书机器人配置已删除");
    } catch (error) { showToast(`机器人删除失败：${error.message}`, "error"); }
  });
  $("#refreshHealth").addEventListener("click", refreshHealthData);
  $("#alertRuleTableBody").addEventListener("click", (event) => {
    const button = event.target.closest("[data-alert-rule-save]");
    if (button) void saveAlertRule(button);
  });
  $("#stopGateway").addEventListener("click", () => { void runGatewayAction("stop"); });
  $("#restartGateway").addEventListener("click", () => { void runGatewayAction("restart"); });
  $("#logoutButton").addEventListener("click", async () => {
    try { await api("/api/auth/logout", { method: "POST", body: "{}" }); }
    finally { authSession = null; window.location.replace("/login.html"); }
  });
  window.addEventListener("focus", () => {
    if (state.view === "config") void refreshConfig().catch(() => {});
    if (state.view === "cron") void loadCronJobs({ quiet: true });
    if (state.view === "web-cases") void loadWebCases({ quiet: true });
  });
}

$("#overviewDate").textContent = new Intl.DateTimeFormat("zh-CN", {
  year: "numeric", month: "long", day: "numeric", weekday: "long"
}).format(new Date());
switchView(state.view);
initializeEvents();
loadData();
void loadWebUsers({ quiet: true });
setInterval(() => {
  void loadData({ quiet: true });
  if (state.view === "cron" && !document.hidden) void loadCronJobs({ quiet: true });
  if (state.view === "web-cases" && !document.hidden) void loadWebCases({ quiet: true });
  if (!document.hidden) void loadWebUsers({ quiet: true });
}, 180000);
setInterval(() => {
  if (state.view === "config" && !document.hidden) void refreshConfig().catch(() => {});
  if (!document.hidden && $("#rawEventAutoRefresh").checked && $("#sessionDrawer").classList.contains("is-open") && $("[data-drawer-pane='raw']").classList.contains("is-active") && state.selectedSession?.record_type === "job") {
    void loadRawEvents(state.selectedSession.id, { quiet: true });
  }
}, 5000);
