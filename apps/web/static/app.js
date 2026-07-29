let authSession = null;
let jobs = [];
let activeJobId = null;
let activeConversation = null;
let conversationRootId = null;
let selectedCodexTurnId = null;
let submitting = false;
let manualReviewJobId = null;
const pollers = new Map();
const terminalStatuses = new Set(["completed", "failed", "cancelled", "interrupted"]);
const conclusionRatings = [
  [100, "完全正确", "结论准确、证据充分，可以直接采用"],
  [80, "大幅提效", "方向正确，显著减少了排查时间"],
  [60, "有效线索", "给出了关键数据或线索，明显帮助排查"],
  [40, "仅命中现象", "识别了现象，但没有解释根因"],
  [20, "方向错误", "分析方向或结论与实际不符"],
  [0, "完全无关", "答非所问，与当前问题无关"]
];
const historyGroupStateKey = "caseagent-history-groups";
let historyGroupState = {};

const executionModes = {
  normal: { label: "快速模式", model: "gpt-5.6-terra", modelLabel: "GPT-5.6 Terra", effort: "medium" },
  followup: { label: "核验模式", model: "gpt-5.6-terra", modelLabel: "GPT-5.6 Terra", effort: "high" },
  exploration: { label: "探索模式", model: "gpt-5.6-sol", modelLabel: "GPT-5.6 Sol", effort: "high" }
};
const deepExplorationPattern = /(全面|深入|彻底|所有(?:的)?可能|穷举|完整链路)/;

function normalizeExecutionEffort(value) {
  return String(value || "").toLowerCase() === "high" ? "高" : "中";
}

function getConversationExecutionProfile(conversation, { isFollowup = false, message = "" } = {}) {
  if (isFollowup && deepExplorationPattern.test(String(message))) return executionModes.exploration;
  if (isFollowup) return executionModes.followup;
  const turns = conversation?.turns || [];
  return turns.length > 1 ? executionModes.followup : executionModes.normal;
}

function setExecutionMode(conversation, options = {}) {
  const profile = getConversationExecutionProfile(conversation, options);
  const modeLabel = profile.label;
  const explore = profile !== executionModes.normal;

  const analysisTag = $("#analysisModeTag");
  const executionTag = $("#executionMode");
  const executionDesc = $("#executionModeDesc");
  if (analysisTag) {
    analysisTag.textContent = modeLabel;
    analysisTag.className = `execution-mode-badge ${explore ? "is-exploration" : ""}`.trim();
  }
  if (executionTag) {
    executionTag.textContent = modeLabel;
    executionTag.className = `execution-mode ${explore ? "is-exploration" : ""}`.trim();
  }
  if (executionDesc) {
    executionDesc.textContent = `首轮使用 ${executionModes.normal.modelLabel}（${normalizeExecutionEffort(executionModes.normal.effort)}）快速并行查证；追问默认用同模型高强度核验，只有明确要求全面深挖时才切换 ${executionModes.exploration.modelLabel}。`;
  }
}

try {
  historyGroupState = JSON.parse(localStorage.getItem(historyGroupStateKey) || "{}") || {};
} catch {
  historyGroupState = {};
}

const $ = (selector, root = document) => root.querySelector(selector);

async function ensureSession() {
  if (authSession) return authSession;
  const response = await fetch("/api/auth/session", { cache: "no-store" });
  if (!response.ok) {
    window.location.replace("/login.html");
    throw new Error("请先登录");
  }
  authSession = await response.json();
  $("#accountName").textContent = authSession.username;
  $("#accountIdentity").textContent = authSession.feishu_bound
    ? `${authSession.feishu_name} · 飞书已绑定`
    : "飞书未绑定";
  return authSession;
}

async function api(path, options = {}) {
  const session = await ensureSession();
  const method = String(options.method || "GET").toUpperCase();
  const response = await fetch(path, {
    cache: "no-store",
    ...options,
    headers: {
      "Content-Type": "application/json",
      ...(["GET", "HEAD"].includes(method) ? {} : { "X-CSRF-Token": session.csrf }),
      ...(options.headers || {})
    }
  });
  const payload = await response.json().catch(() => ({}));
  if (response.status === 401) {
    authSession = null;
    window.location.replace("/login.html");
  }
  if (!response.ok) throw new Error(payload.error || `请求失败：${response.status}`);
  return payload;
}

function formatTime(value) {
  const date = new Date(value);
  if (!value || Number.isNaN(date.getTime())) return "";
  return new Intl.DateTimeFormat("zh-CN", {
    month: "2-digit", day: "2-digit", hour: "2-digit", minute: "2-digit", hour12: false
  }).format(date);
}

function statusLabel(job) {
  return { waiting: "追问排队中", queued: "等待执行", running: "归因分析中", cancelling: "正在取消", completed: "归因完成", failed: "执行失败", cancelled: "已取消", interrupted: "服务重启中断" }[job.status] || job.status;
}

function localDateValue(date = new Date()) {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function escapeHtml(value) {
  return String(value)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

function renderMarkdownInline(value) {
  const tokens = [];
  const token = (html) => {
    tokens.push(html);
    return `\u0000MDTOKEN${tokens.length - 1}\u0000`;
  };
  let source = String(value || "").replace(/\u0000/g, "");
  source = source.replace(/`([^`\n]+)`/g, (_match, code) => token(`<code>${escapeHtml(code)}</code>`));
  source = source.replace(/\[([^\]\n]+)\]\(([^)\s]+)\)/g, (match, label, href) => {
    if (!/^(https?:\/\/|mailto:)/i.test(href)) return match;
    return token(`<a href="${escapeHtml(href)}" target="_blank" rel="noopener noreferrer">${renderMarkdownInline(label)}</a>`);
  });
  let html = escapeHtml(source)
    .replace(/\*\*([^*\n]+)\*\*/g, "<strong>$1</strong>")
    .replace(/__([^_\n]+)__/g, "<strong>$1</strong>")
    .replace(/~~([^~\n]+)~~/g, "<del>$1</del>")
    .replace(/(^|[^*])\*([^*\n]+)\*/g, "$1<em>$2</em>")
    .replace(/(^|[\s(])_([^_\n]+)_(?=$|[\s).,!?:;，。！？；：])/g, "$1<em>$2</em>");
  tokens.forEach((item, index) => {
    html = html.split(`\u0000MDTOKEN${index}\u0000`).join(item);
  });
  return html;
}

function splitMarkdownRow(line) {
  let source = line.trim();
  if (source.startsWith("|")) source = source.slice(1);
  if (source.endsWith("|")) source = source.slice(0, -1);
  const cells = [];
  let cell = "";
  for (let index = 0; index < source.length; index += 1) {
    if (source[index] === "\\" && source[index + 1] === "|") {
      cell += "|";
      index += 1;
    } else if (source[index] === "|") {
      cells.push(cell.trim());
      cell = "";
    } else {
      cell += source[index];
    }
  }
  cells.push(cell.trim());
  return cells;
}

function renderMarkdown(value) {
  const lines = String(value || "").replace(/\r\n?/g, "\n").split("\n");
  const output = [];
  let paragraph = [];
  let listType = null;

  const flushParagraph = () => {
    if (!paragraph.length) return;
    output.push(`<p>${paragraph.map(renderMarkdownInline).join("<br>")}</p>`);
    paragraph = [];
  };
  const closeList = () => {
    if (!listType) return;
    output.push(`</${listType}>`);
    listType = null;
  };
  const startList = (type) => {
    if (listType === type) return;
    closeList();
    output.push(`<${type}>`);
    listType = type;
  };

  for (let index = 0; index < lines.length; index += 1) {
    const line = lines[index];
    const fence = /^ {0,3}(`{3,}|~{3,})\s*([\w+-]*)\s*$/.exec(line);
    if (fence) {
      flushParagraph();
      closeList();
      const code = [];
      const closingFence = new RegExp(`^ {0,3}${fence[1][0]}{${fence[1].length},}\\s*$`);
      index += 1;
      while (index < lines.length && !closingFence.test(lines[index])) {
        code.push(lines[index]);
        index += 1;
      }
      const language = fence[2] ? ` class="language-${escapeHtml(fence[2])}"` : "";
      output.push(`<pre><code${language}>${escapeHtml(code.join("\n"))}</code></pre>`);
      continue;
    }
    if (!line.trim()) {
      flushParagraph();
      closeList();
      continue;
    }

    const nextLine = lines[index + 1];
    const tableHeader = line.includes("|") && nextLine?.includes("|")
      ? splitMarkdownRow(nextLine)
      : [];
    if (tableHeader.length && tableHeader.every((cell) => /^:?-{3,}:?$/.test(cell))) {
      flushParagraph();
      closeList();
      const headers = splitMarkdownRow(line);
      const alignments = tableHeader.map((cell) => cell.startsWith(":") && cell.endsWith(":")
        ? "center"
        : cell.endsWith(":") ? "right" : "left");
      output.push("<table><thead><tr>");
      headers.forEach((cell, cellIndex) => output.push(`<th style="text-align:${alignments[cellIndex] || "left"}">${renderMarkdownInline(cell)}</th>`));
      output.push("</tr></thead><tbody>");
      index += 2;
      while (index < lines.length && lines[index].trim() && lines[index].includes("|")) {
        const cells = splitMarkdownRow(lines[index]);
        output.push("<tr>");
        headers.forEach((_header, cellIndex) => output.push(`<td style="text-align:${alignments[cellIndex] || "left"}">${renderMarkdownInline(cells[cellIndex] || "")}</td>`));
        output.push("</tr>");
        index += 1;
      }
      output.push("</tbody></table>");
      index -= 1;
      continue;
    }

    const heading = /^ {0,3}(#{1,4})\s+(.+?)\s*#*\s*$/.exec(line);
    if (heading) {
      flushParagraph();
      closeList();
      const level = heading[1].length;
      output.push(`<h${level}>${renderMarkdownInline(heading[2])}</h${level}>`);
      continue;
    }
    if (/^ {0,3}((\*\s*){3,}|(-\s*){3,}|(_\s*){3,})$/.test(line)) {
      flushParagraph();
      closeList();
      output.push("<hr>");
      continue;
    }
    if (/^ {0,3}>/.test(line)) {
      flushParagraph();
      closeList();
      const quote = [];
      while (index < lines.length && /^ {0,3}>/.test(lines[index])) {
        quote.push(lines[index].replace(/^ {0,3}> ?/, ""));
        index += 1;
      }
      output.push(`<blockquote>${renderMarkdown(quote.join("\n"))}</blockquote>`);
      index -= 1;
      continue;
    }

    const unordered = /^\s*[-+*]\s+(.+)$/.exec(line);
    const ordered = /^\s*\d+[.)]\s+(.+)$/.exec(line);
    if (unordered || ordered) {
      flushParagraph();
      startList(unordered ? "ul" : "ol");
      output.push(`<li>${renderMarkdownInline((unordered || ordered)[1])}</li>`);
      continue;
    }

    closeList();
    paragraph.push(line.trim());
  }
  flushParagraph();
  closeList();
  return output.join("");
}

function upsertJob(job) {
  const index = jobs.findIndex((item) => item.id === job.id);
  if (index >= 0) {
    if ((jobs[index].version || 0) > (job.version || 0)) return jobs[index];
    jobs[index] = { ...jobs[index], ...job };
    return jobs[index];
  }
  jobs.unshift(job);
  return job;
}

function historyGroupFor(value) {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return "earlier";
  const today = new Date();
  const todayDay = Date.UTC(today.getFullYear(), today.getMonth(), today.getDate());
  const jobDay = Date.UTC(date.getFullYear(), date.getMonth(), date.getDate());
  const daysAgo = Math.floor((todayDay - jobDay) / 86400000);
  if (daysAgo <= 0) return "today";
  if (daysAgo === 1) return "yesterday";
  if (daysAgo <= 7) return "week";
  return "earlier";
}

function setHistoryGroupState(group, collapsed) {
  historyGroupState[group] = collapsed;
  try {
    localStorage.setItem(historyGroupStateKey, JSON.stringify(historyGroupState));
  } catch { /* The controls still work when browser storage is unavailable. */ }
}

function renderHistory() {
  const container = $("#caseHistory");
  const toggleAll = $("#toggleHistory");
  if (!jobs.length) {
    container.innerHTML = '<p class="history-empty">暂无分析记录</p>';
    toggleAll.textContent = "全部折叠";
    toggleAll.disabled = true;
    return;
  }
  toggleAll.disabled = false;
  const definitions = [
    ["today", "今天"],
    ["yesterday", "昨天"],
    ["week", "近 7 天"],
    ["earlier", "更早"]
  ];
  const groups = new Map(definitions.map(([key, label]) => [key, { key, label, jobs: [] }]));
  jobs.forEach((job) => groups.get(historyGroupFor(job.created_at)).jobs.push(job));
  const visibleGroups = [...groups.values()].filter((group) => group.jobs.length);
  const createHistoryItem = (job) => {
    const button = document.createElement("button");
    button.type = "button";
    button.className = `history-item${job.id === activeJobId ? " is-active" : ""}`;
    button.dataset.jobId = job.id;
    const dot = document.createElement("span");
    const state = job.conversation_status || job.status;
    dot.className = `history-state ${state}`;
    const title = document.createElement("strong");
    title.textContent = `${job.submission.store} · ${job.submission.material}`;
    const meta = document.createElement("small");
    meta.textContent = `${formatTime(job.created_at)} · ${job.turn_count || 1} 轮 · ${statusLabel({ status: state })}`;
    button.append(dot, title, meta);
    return button;
  };
  container.replaceChildren(...visibleGroups.map((group) => {
    const section = document.createElement("section");
    section.className = "history-group";
    const toggle = document.createElement("button");
    toggle.type = "button";
    toggle.className = "history-group-toggle";
    toggle.dataset.historyGroup = group.key;
    const items = document.createElement("div");
    items.id = `history-group-${group.key}`;
    items.className = "history-group-items";
    items.replaceChildren(...group.jobs.map(createHistoryItem));
    const collapsedByDefault = jobs.length > 10 && ["week", "earlier"].includes(group.key);
    const collapsed = Object.hasOwn(historyGroupState, group.key)
      ? Boolean(historyGroupState[group.key])
      : collapsedByDefault;
    toggle.setAttribute("aria-expanded", String(!collapsed));
    toggle.setAttribute("aria-controls", items.id);
    toggle.setAttribute("aria-label", `${collapsed ? "展开" : "折叠"}${group.label}的 ${group.jobs.length} 条会话`);
    toggle.innerHTML = `<span><svg viewBox="0 0 12 12" aria-hidden="true"><path d="m3 4.5 3 3 3-3" /></svg>${group.label}</span><small>${group.jobs.length}</small>`;
    items.hidden = collapsed;
    section.append(toggle, items);
    return section;
  }));
  const allCollapsed = visibleGroups.every((group) => {
    const toggle = container.querySelector(`[data-history-group="${group.key}"]`);
    return toggle?.getAttribute("aria-expanded") === "false";
  });
  toggleAll.textContent = allCollapsed ? "全部展开" : "全部折叠";
}

function userMessage(job) {
  const article = document.createElement("article");
  article.className = "message user";
  article.innerHTML = '<div class="message-avatar">YOU</div><div class="message-body"><div class="message-heading"><strong>你</strong><time></time></div><div class="case-summary"><dl></dl><p></p></div></div>';
  $("time", article).textContent = formatTime(job.created_at);
  const details = [
    ["日期", job.submission.occurred_on], ["门店", job.submission.store],
    ["物料", job.submission.material], ["追溯", job.submission.trace_target || "自动识别"]
  ];
  const list = $("dl", article);
  if ((job.turn_number || 1) > 1) list.remove();
  else details.forEach(([label, value]) => {
    const row = document.createElement("div");
    const term = document.createElement("dt");
    const description = document.createElement("dd");
    term.textContent = label;
    description.textContent = value;
    row.append(term, description);
    list.append(row);
  });
  $(".case-summary p", article).textContent = (job.turn_number || 1) > 1
    ? job.user_message
    : job.submission.anomaly;
  return article;
}

function assistantMessage(job, conversationRated = false) {
  const article = document.createElement("article");
  article.className = "message assistant";
  article.innerHTML = '<div class="message-avatar">CA</div><div class="message-body"><div class="message-heading"><strong>CaseAgent</strong><time></time></div><div class="analysis-card"><div class="analysis-status"><span></span><div><strong></strong><small></small></div><span class="progress-track"><i></i></span></div><div class="analysis-content"></div></div></div>';
  $("time", article).textContent = formatTime(job.updated_at);
  const status = $(".analysis-status", article);
  status.classList.add(job.status);
  $(".analysis-status strong", article).textContent = statusLabel(job);
  const effortLabel = job.reasoning_effort === "medium" ? "中强度" : "高强度";
  $(".analysis-status small", article).textContent = `${job.phase} · ${job.model} · ${effortLabel}`;
  $(".progress-track i", article).style.width = `${job.progress || 0}%`;
  const content = $(".analysis-content", article);
  if (job.status === "completed") {
    const result = document.createElement("div");
    result.className = "result-copy markdown-body";
    result.innerHTML = renderMarkdown(job.result?.reasons || "归因任务已完成，但没有可展示结果。");
    const actions = document.createElement("div");
    actions.className = "result-actions";
    const copy = document.createElement("button");
    copy.type = "button";
    copy.dataset.copyResult = job.id;
    copy.textContent = "复制结论";
    actions.append(copy);
    content.append(result, actions);
  } else if (job.status === "failed") {
    const error = document.createElement("div");
    error.className = "error-copy";
    error.textContent = job.error || "归因执行失败，请稍后重试。";
    content.append(error);
  } else if (["cancelled", "interrupted"].includes(job.status)) {
    const error = document.createElement("div");
    error.className = "error-copy";
    error.textContent = job.error || (job.status === "cancelled" ? "本次归因已取消。" : "任务因服务重启而中断，可重新提交分析。");
    content.append(error);
  } else {
    const phases = document.createElement("div");
    phases.className = "phase-list";
    const visible = job.phases?.length ? job.phases.slice(-4) : [{ label: job.phase }];
    visible.forEach((phase) => {
      const row = document.createElement("span");
      row.textContent = phase.label;
      phases.append(row);
    });
    content.append(phases);
  }
  const actions = $(".result-actions", article) || document.createElement("div");
  if (!actions.classList.contains("result-actions")) actions.className = "result-actions";
  if (["waiting", "queued", "running", "cancelling"].includes(job.status)) {
    const cancel = document.createElement("button");
    cancel.type = "button";
    cancel.className = "danger-action";
    cancel.dataset.cancelJob = job.id;
    cancel.disabled = job.status === "cancelling";
    cancel.textContent = job.status === "cancelling" ? "正在取消" : "取消任务";
    actions.append(cancel);
  } else {
    if (!conversationRated) {
      const retry = document.createElement("button");
      retry.type = "button";
      retry.dataset.retryJob = job.id;
      retry.textContent = "重新分析";
      actions.append(retry);
    }
    if (job.status === "completed") {
      const manualReview = document.createElement("button");
      manualReview.type = "button";
      manualReview.className = "plain-action";
      manualReview.dataset.manualReviewJob = job.id;
      manualReview.textContent = "人工排查";
      actions.append(manualReview);
    }
  }
  if (!actions.parentElement) content.append(actions);
  return article;
}

function conversationRating(conversation) {
  const latest = conversation.turns.at(-1);
  if (conversation.status !== "completed" || latest?.status !== "completed" || !latest.result?.reasons) return null;
  const section = document.createElement("section");
  section.className = "conversation-rating";
  section.dataset.conversationRating = conversation.id;
  const current = conclusionRatings.find(([score]) => score === conversation.conclusion_score);
  const ratingOutdated = Boolean(
    current
    && latest.completed_at
    && conversation.conclusion_rated_at
    && new Date(latest.completed_at) > new Date(conversation.conclusion_rated_at)
  );
  section.classList.toggle("is-outdated", ratingOutdated);
  const intro = document.createElement("div");
  intro.className = "conversation-rating-intro";
  if (current) {
    const title = ratingOutdated
      ? "最新结论产生后，整体评价待更新"
      : `本次 Case 已评价 · ${current[1]}`;
    const description = ratingOutdated
      ? `此前评价为 ${current[0]} 分 · ${current[1]}，请结合最新一轮结论重新确认。`
      : `${current[2]}，评价覆盖全部 ${conversation.turns.length} 轮归因。`;
    intro.innerHTML = `<div class="rating-mark">${current[0]}</div><div><span>CASE FEEDBACK</span><strong>${title}</strong><p>${description}</p></div>`;
    if (conversation.conclusion_feedback) {
      const feedback = document.createElement("blockquote");
      feedback.className = "rating-feedback-summary";
      feedback.textContent = conversation.conclusion_feedback;
      intro.children[1].append(feedback);
    }
    const edit = document.createElement("button");
    edit.type = "button";
    edit.className = "rating-edit";
    edit.dataset.openConversationRating = "";
    edit.textContent = ratingOutdated ? "更新评价" : "修改评价";
    intro.append(edit);
  } else {
    intro.innerHTML = '<div class="rating-mark">✓</div><div><span>CASE FEEDBACK</span><strong>本次归因是否已经解决问题？</strong><p>确认本次分析完成后，请评价整个 Case 的整体效果。</p></div>';
    const actions = document.createElement("div");
    actions.className = "conversation-rating-actions";
    const openButton = document.createElement("button");
    openButton.type = "button";
    openButton.className = "rating-primary";
    openButton.dataset.openConversationRating = "";
    openButton.textContent = "结束 Case 并评价";
    actions.append(openButton);
    intro.append(actions);
  }
  const form = document.createElement("form");
  form.className = "conversation-rating-form";
  form.hidden = true;
  const heading = document.createElement("div");
  heading.className = "rating-form-heading";
  heading.innerHTML = `<span>OVERALL CASE RATING</span><strong>评价本次 Case 的整体归因效果</strong><p>评分针对全部 ${conversation.turns.length} 轮对话，提交后仍可修改同一条评价。</p>`;
  const choices = document.createElement("div");
  choices.className = "rating-choices";
  conclusionRatings.forEach(([score, label, description]) => {
    const choice = document.createElement("label");
    choice.className = "rating-choice";
    const input = document.createElement("input");
    input.type = "radio";
    input.name = "score";
    input.value = String(score);
    input.required = true;
    input.checked = score === conversation.conclusion_score;
    const copy = document.createElement("span");
    copy.innerHTML = `<b>${score}</b><strong>${label}</strong><small>${description}</small>`;
    choice.append(input, copy);
    choices.append(choice);
  });
  const feedbackLabel = document.createElement("label");
  feedbackLabel.className = "rating-feedback";
  const feedbackTitle = document.createElement("span");
  feedbackTitle.textContent = "你的吐槽，就是优化清单";
  const feedbackInput = document.createElement("textarea");
  feedbackInput.name = "feedback";
  feedbackInput.rows = 3;
  feedbackInput.maxLength = 2000;
  feedbackInput.placeholder = "哪里说偏了、证据不够，或哪一步让你多走了弯路？尽管吐槽，也欢迎支招。";
  feedbackInput.value = conversation.conclusion_feedback || "";
  feedbackLabel.append(feedbackTitle, feedbackInput);
  const formActions = document.createElement("div");
  formActions.className = "rating-form-actions";
  const cancel = document.createElement("button");
  cancel.type = "button";
  cancel.dataset.cancelConversationRating = "";
  cancel.textContent = "取消";
  const submit = document.createElement("button");
  submit.type = "submit";
  submit.className = "rating-primary";
  submit.disabled = conversation.conclusion_score == null;
  submit.textContent = "提交评价";
  formActions.append(cancel, submit);
  form.append(heading, choices, feedbackLabel, formActions);
  section.append(intro, form);
  return section;
}

function renderCodexLogEvents(turn) {
  const body = $("#codexSidebarBody");
  const events = turn?.events || [];
  $("#codexLogCount").textContent = `${turn?.event_count ?? events.length} 条事件`;
  $("#codexLogState").textContent = turn
    ? `第 ${turn.turn_number} 轮 · ${statusLabel(turn)} · ${turn.model}`
    : "未连接会话";
  $("#rawLiveDot").classList.toggle(
    "is-live", Boolean(turn && ["queued", "running", "cancelling"].includes(turn.status))
  );
  if (!turn) {
    body.innerHTML = '<div class="codex-sidebar-empty"><span>RAW</span><strong>等待 CaseAgent 执行</strong><p>提交 Case 后，可展示的受限 JSON 事件会实时显示在这里。</p></div>';
    return;
  }
  if (!events.length) {
    body.innerHTML = `<div class="codex-sidebar-empty"><span>${turn.status === "waiting" ? "QUEUE" : "RAW"}</span><strong>${turn.status === "waiting" ? "追问正在排队" : "尚无原始事件"}</strong><p>${turn.status === "waiting" ? "前一轮结束后将自动启动并显示日志。" : "Codex 启动后将在这里实时写入事件。"}</p></div>`;
    return;
  }
  body.replaceChildren(...events.map((event) => {
    const article = document.createElement("article");
    article.className = "sidebar-raw-event";
    const header = document.createElement("header");
    const name = document.createElement("strong");
    const time = document.createElement("time");
    name.textContent = `#${event.sequence} ${event.event_type}${event.item_type ? ` · ${event.item_type}` : ""}`;
    time.textContent = formatTime(event.occurred_at);
    header.append(name, time);
    const pre = document.createElement("pre");
    pre.textContent = JSON.stringify(event.payload, null, 2);
    article.append(header, pre);
    return article;
  }));
}

function renderCodexSidebar(conversation) {
  const turns = conversation?.turns || [];
  const selectedExists = turns.some((turn) => turn.id === selectedCodexTurnId);
  if (!selectedExists) {
    const current = [...turns].reverse().find((turn) => ["queued", "running", "cancelling"].includes(turn.status));
    selectedCodexTurnId = (current || turns[turns.length - 1])?.id || null;
  }
  $("#codexLogTurn").replaceChildren(...(turns.length ? turns.map((turn) => {
    const option = document.createElement("option");
    option.value = turn.id;
    option.textContent = `第 ${turn.turn_number} 轮 · ${statusLabel(turn)} · ${turn.event_count || 0} 条`;
    return option;
  }) : [new Option("尚未创建 Case", "")]));
  $("#codexLogTurn").value = selectedCodexTurnId || "";
  renderCodexLogEvents(turns.find((turn) => turn.id === selectedCodexTurnId));
}

function setCodexSidebarOpen(open) {
  const sidebar = $("#codexSidebar");
  $(".workspace-shell").classList.toggle("logs-open", open);
  $("#codexToggle").setAttribute("aria-expanded", String(open));
  $("#codexToggle").setAttribute("aria-label", open ? "收起归因日志" : "展开归因日志");
  $("#codexToggle span").textContent = open ? "收起日志" : "归因日志";
  sidebar.hidden = !open;
  if (open) sidebar.removeAttribute("inert");
  else sidebar.setAttribute("inert", "");
}

function setFollowupMode(conversation) {
  const closed = conversation?.conclusion_score != null;
  conversationRootId = conversation?.id || null;
  $("#caseForm").classList.toggle("followup-mode", Boolean(conversation));
  $("#caseForm").classList.toggle("closed-mode", closed);
  $("#caseClosed").hidden = !closed;
  $("#activeContext").hidden = !conversation || closed;
  $("#anomaly").disabled = closed;
  $("#composerNote").textContent = closed
    ? "本次 Case 已完成评价并关闭。如需继续分析，请新建归因。"
    : "首轮提交后可连续追问，运行中的追问会按顺序排队。结论请结合业务现场复核。";
  if (conversation) {
    const submission = conversation.submission;
    $("#occurredOn").value = submission.occurred_on;
    $("#store").value = submission.store;
    $("#material").value = submission.material;
    $("#traceTarget").value = submission.trace_target || "";
    $("#activeContextTitle").textContent = `${submission.occurred_on} · ${submission.store} · ${submission.material}`;
    $("#anomaly").placeholder = "继续追问或补充线索...（当前分析运行时提交会自动排队）";
  } else {
    $("#anomaly").placeholder = "描述异常现象、期望值和实际值...（Enter 提交，Shift + Enter 换行）";
  }
  setExecutionMode(conversation);
}

function renderConversation(conversation) {
  activeConversation = conversation;
  activeJobId = conversation.id;
  setFollowupMode(conversation);
  $("#welcome").hidden = true;
  const messages = [];
  conversation.turns.forEach((turn) => messages.push(
    userMessage(turn), assistantMessage(turn, conversation.conclusion_score != null)
  ));
  const rating = conversationRating(conversation);
  if (rating) messages.push(rating);
  $("#messageList").replaceChildren(...messages);
  renderCodexSidebar(conversation);
  $("#submitCase").disabled = submitting;
  renderHistory();
  requestAnimationFrame(() => { $("#conversation").scrollTop = $("#conversation").scrollHeight; });
}

function renderJob(job) {
  renderConversation({
    id: job.root_id || job.id,
    submission: job.submission,
    turns: [job],
    status: job.status,
    phase: job.phase
  });
}

function resetCase() {
  activeJobId = null;
  activeConversation = null;
  conversationRootId = null;
  selectedCodexTurnId = null;
  setFollowupMode(null);
  $("#welcome").hidden = false;
  $("#messageList").replaceChildren();
  renderCodexSidebar(null);
  $("#caseForm").reset();
  $("#traceTarget").value = "";
  $("#occurredOn").value = localDateValue();
  $("#submitCase").disabled = false;
  renderHistory();
  closeSidebar();
  $("#store").focus();
}

function showToast(message, type = "success") {
  const toast = $("#toast");
  toast.textContent = message;
  toast.className = `toast ${type}`;
  toast.hidden = false;
  clearTimeout(showToast.timer);
  showToast.timer = setTimeout(() => { toast.hidden = true; }, 3200);
}

async function copyText(text) {
  try {
    if (!navigator.clipboard?.writeText) throw new Error("Clipboard API unavailable");
    await navigator.clipboard.writeText(text);
    return true;
  } catch {
    const textarea = document.createElement("textarea");
    textarea.value = text;
    textarea.readOnly = true;
    textarea.style.position = "fixed";
    textarea.style.opacity = "0";
    document.body.append(textarea);
    textarea.select();
    textarea.setSelectionRange(0, textarea.value.length);
    try {
      return document.execCommand("copy");
    } catch {
      return false;
    } finally {
      textarea.remove();
    }
  }
}

function closeManualReview() {
  manualReviewJobId = null;
  const dialog = $("#manualReviewDialog");
  if (typeof dialog.close === "function") dialog.close();
  else dialog.removeAttribute("open");
}

async function openManualReview(jobId) {
  const session = await ensureSession();
  if (!session.feishu_bound) {
    sessionStorage.setItem("caseagent-pending-manual-review", jobId);
    window.location.assign("/api/auth/feishu/start");
    return;
  }
  const job = activeConversation?.turns.find((turn) => turn.id === jobId);
  if (!job?.result?.reasons) {
    showToast("未找到可用于人工排查的归因结论", "error");
    return;
  }
  try {
    const options = await api("/api/manual-review/options");
    const fillSelect = (selector, values, selected) => {
      $(selector).replaceChildren(...values.map((item) => {
        const option = document.createElement("option");
        option.value = typeof item === "string" ? item : item.open_id;
        option.textContent = typeof item === "string" ? item : item.name;
        option.selected = option.value === selected;
        return option;
      }));
    };
    fillSelect("#reviewProblemType", options.problem_types, "数据问题");
    fillSelect("#reviewHistorical", options.historical_options, "否");
    fillSelect("#reviewHandler", options.handlers);
    const submission = job.submission;
    $("#reviewCaseContent").value = [
      `发生日期：${submission.occurred_on}`,
      `门店：${submission.store}`,
      `物料：${submission.material}`,
      `Case 内容：${job.user_message || submission.anomaly}`,
      ...(submission.trace_target ? [`追溯字段/指标：${submission.trace_target}`] : [])
    ].join("\n");
    $("#reviewAiAnswer").value = job.result.reasons;
    manualReviewJobId = jobId;
    const dialog = $("#manualReviewDialog");
    if (typeof dialog.showModal === "function") dialog.showModal();
    else dialog.setAttribute("open", "");
  } catch (error) { showToast(error.message, "error"); }
}

async function loadJobs() {
  const payload = await api("/api/cases?limit=100");
  const details = new Map(jobs.filter((job) => job.result || job.phases).map((job) => [job.id, job]));
  jobs = payload.items.map((job) => ({ ...details.get(job.id), ...job }));
  renderHistory();
  if (activeJobId) {
    const current = jobs.find((job) => job.id === activeJobId);
    if (current) {
      await loadConversation(current.id);
    }
  }
  if (activeConversation) activeConversation.turns.filter((turn) => !terminalStatuses.has(turn.status) && turn.status !== "waiting").forEach((turn) => pollJob(turn.id));
}

async function loadConversation(jobId) {
  const conversation = await api(`/api/cases/${encodeURIComponent(jobId)}/conversation`);
  await Promise.all(conversation.turns.map(async (turn) => {
    try {
      const payload = await api(`/api/cases/${encodeURIComponent(turn.id)}/events?limit=300`);
      turn.events = payload.items;
      turn.event_count = payload.total;
    } catch { turn.events = []; }
  }));
  const summary = jobs.find((job) => job.id === conversation.id);
  if (summary) {
    summary.conversation_status = conversation.status;
    summary.conversation_phase = conversation.phase;
    summary.turn_count = conversation.turns.length;
  }
  renderConversation(conversation);
  conversation.turns.filter((turn) => !terminalStatuses.has(turn.status) && turn.status !== "waiting").forEach((turn) => pollJob(turn.id));
  return conversation;
}

async function pollJob(jobId) {
  if (pollers.has(jobId)) return;
  const token = Symbol(jobId);
  pollers.set(jobId, token);
  let failures = 0;
  while (pollers.get(jobId) === token) {
    await new Promise((resolve) => setTimeout(resolve, 1400));
    if (document.hidden) continue;
    let job;
    try {
      job = await api(`/api/cases/${encodeURIComponent(jobId)}`);
      failures = 0;
    } catch (error) {
      failures += 1;
      if (failures >= 3) {
        showToast(`状态同步中断：${error.message}，将在页面恢复时重试`, "error");
        pollers.delete(jobId);
        return;
      }
      continue;
    }
    if (!job.root_id || job.root_id === job.id) upsertJob(job);
    else if (activeConversation?.id === job.root_id) {
      const index = activeConversation.turns.findIndex((turn) => turn.id === job.id);
      if (index >= 0) activeConversation.turns[index] = job;
    }
    renderHistory();
    if (activeJobId === (job.root_id || job.id)) await loadConversation(job.root_id || job.id);
    if (terminalStatuses.has(job.status)) {
      pollers.delete(jobId);
      if (job.status === "completed") showToast("归因分析已完成");
      if (activeJobId === (job.root_id || job.id)) await loadConversation(job.root_id || job.id);
      return;
    }
  }
}

async function submitCase(event) {
  event.preventDefault();
  const form = $("#caseForm");
  if (activeConversation?.conclusion_score != null) {
    showToast("本次 Case 已完成评价，不能继续追问", "error");
    return;
  }
  const message = $("#anomaly").value.trim();
  if (!message) {
    $("#anomaly").setCustomValidity("请输入异常说明或追问内容");
    $("#anomaly").reportValidity();
    $("#anomaly").setCustomValidity("");
    return;
  }
  if (!conversationRootId && !form.reportValidity()) return;
  const execution = getConversationExecutionProfile(activeConversation, {
    isFollowup: Boolean(conversationRootId),
    message
  });
  const body = conversationRootId
    ? { message, model: execution.model, reasoning_effort: execution.effort }
    : {
    occurred_on: $("#occurredOn").value,
    store: $("#store").value,
    material: $("#material").value,
    anomaly: message,
    trace_target: $("#traceTarget").value || null,
    model: execution.model,
    reasoning_effort: execution.effort
  };
  if (submitting) return;
  submitting = true;
  $("#submitCase").disabled = true;
  try {
    const requestId = crypto.randomUUID ? crypto.randomUUID() : `web-${Date.now()}-${Math.random().toString(16).slice(2)}`;
    const endpoint = conversationRootId
      ? `/api/cases/${encodeURIComponent(conversationRootId)}/followups`
      : "/api/cases";
    const rootId = conversationRootId;
    const job = await api(endpoint, { method: "POST", headers: { "Idempotency-Key": requestId }, body: JSON.stringify(body) });
    selectedCodexTurnId = job.id;
    if (!rootId) upsertJob(job);
    sessionStorage.removeItem("caseagent-draft");
    $("#anomaly").value = "";
    $("#anomaly").style.height = "auto";
    if (rootId) await loadConversation(rootId);
    else renderJob(job);
    if (job.status !== "waiting") void pollJob(job.id);
    showToast(job.status === "waiting" ? "追问已加入队列" : rootId ? "追问已提交" : "Case 已提交");
  } catch (error) {
    showToast(error.message, "error");
  } finally {
    submitting = false;
    $("#submitCase").disabled = false;
  }
}

function openSidebar() {
  $("#caseSidebar").classList.add("is-open");
  $("#mobileScrim").classList.add("is-open");
  $("#menuButton").setAttribute("aria-expanded", "true");
  $("#caseSidebar").removeAttribute("inert");
  $("#sidebarClose").focus();
}

function closeSidebar() {
  $("#caseSidebar").classList.remove("is-open");
  $("#mobileScrim").classList.remove("is-open");
  $("#menuButton").setAttribute("aria-expanded", "false");
  if (sidebarMedia.matches) $("#caseSidebar").setAttribute("inert", "");
}

$("#caseForm").addEventListener("submit", submitCase);
$("#newCaseButton").addEventListener("click", resetCase);
$("#refreshHistory").addEventListener("click", () => void loadJobs().catch((error) => showToast(error.message, "error")));
$("#toggleHistory").addEventListener("click", () => {
  const toggles = [...document.querySelectorAll("[data-history-group]")];
  const collapse = toggles.some((toggle) => toggle.getAttribute("aria-expanded") === "true");
  toggles.forEach((toggle) => setHistoryGroupState(toggle.dataset.historyGroup, collapse));
  renderHistory();
});
$("#codexLogTurn").addEventListener("change", (event) => {
  selectedCodexTurnId = event.target.value || null;
  renderCodexLogEvents(
    activeConversation?.turns.find((turn) => turn.id === selectedCodexTurnId)
  );
});
$("#menuButton").addEventListener("click", openSidebar);
$("#sidebarClose").addEventListener("click", closeSidebar);
$("#mobileScrim").addEventListener("click", closeSidebar);
$("#caseHistory").addEventListener("click", (event) => {
  const groupToggle = event.target.closest("[data-history-group]");
  if (groupToggle) {
    setHistoryGroupState(
      groupToggle.dataset.historyGroup,
      groupToggle.getAttribute("aria-expanded") === "true"
    );
    renderHistory();
    return;
  }
  const target = event.target.closest("[data-job-id]");
  if (!target) return;
  const job = jobs.find((item) => item.id === target.dataset.jobId);
  if (job) {
    void loadConversation(job.id).catch((error) => showToast(error.message, "error"));
    closeSidebar();
  }
});
$("#messageList").addEventListener("click", async (event) => {
  const target = event.target.closest("[data-copy-result]");
  const job = target && activeConversation?.turns.find((item) => item.id === target.dataset.copyResult);
  if (!job?.result?.reasons) return;
  if (await copyText(job.result.reasons)) {
    showToast("归因结论已复制");
  } else {
    showToast("复制失败，请手动选择结论复制", "error");
  }
});
$("#messageList").addEventListener("change", (event) => {
  const input = event.target.closest('.conversation-rating-form input[name="score"]');
  if (input) input.form.querySelector('[type="submit"]').disabled = false;
});
$("#messageList").addEventListener("submit", async (event) => {
  const form = event.target.closest(".conversation-rating-form");
  if (!form || !activeConversation) return;
  event.preventDefault();
  const submit = form.querySelector('[type="submit"]');
  submit.disabled = true;
  submit.textContent = "正在提交...";
  try {
    const selectedScore = new FormData(form).get("score");
    if (selectedScore == null) {
      submit.textContent = "提交评价";
      showToast("请先选择评分", "error");
      form.querySelector('input[name="score"]')?.focus();
      return;
    }
    const score = Number(selectedScore);
    const feedback = String(new FormData(form).get("feedback") || "").trim();
    const updated = await api(`/api/cases/${encodeURIComponent(activeConversation.id)}/rating`, {
      method: "POST",
      body: JSON.stringify({ score, feedback })
    });
    activeConversation.conclusion_score = updated.conclusion_score;
    activeConversation.conclusion_rated_at = updated.conclusion_rated_at;
    activeConversation.conclusion_feedback = updated.conclusion_feedback;
    Object.assign(activeConversation.turns[0], updated);
    upsertJob(updated);
    renderConversation(activeConversation);
    showToast(`本次 Case 已评价为 ${updated.conclusion_score} 分`);
  } catch (error) {
    submit.disabled = false;
    submit.textContent = "提交评价";
    showToast(error.message, "error");
  }
});
$("#messageList").addEventListener("click", async (event) => {
  const openRating = event.target.closest("[data-open-conversation-rating]");
  const cancelRating = event.target.closest("[data-cancel-conversation-rating]");
  const cancel = event.target.closest("[data-cancel-job]");
  const retry = event.target.closest("[data-retry-job]");
  const manualReview = event.target.closest("[data-manual-review-job]");
  if (openRating) {
    const section = openRating.closest(".conversation-rating");
    $(".conversation-rating-intro", section).hidden = true;
    $(".conversation-rating-form", section).hidden = false;
    ($(".conversation-rating-form input:checked", section)
      || $(".conversation-rating-form input", section))?.focus();
  }
  if (cancelRating) {
    const section = cancelRating.closest(".conversation-rating");
    $(".conversation-rating-form", section).hidden = true;
    $(".conversation-rating-intro", section).hidden = false;
  }
  if (cancel) {
    if (!window.confirm("确认取消当前归因任务？已执行的查询不会回滚。")) return;
    try {
      const job = await api(`/api/cases/${encodeURIComponent(cancel.dataset.cancelJob)}/cancel`, { method: "POST", body: "{}" });
      renderJob(upsertJob(job));
      void pollJob(job.id);
    } catch (error) { showToast(error.message, "error"); }
  }
  if (retry) {
    const job = activeConversation?.turns.find((item) => item.id === retry.dataset.retryJob);
    if (!job) return;
    $("#anomaly").value = job.user_message || job.submission.anomaly;
    $("#caseForm").requestSubmit();
  }
  if (manualReview) await openManualReview(manualReview.dataset.manualReviewJob);
});
$("#closeManualReview").addEventListener("click", closeManualReview);
$("#cancelManualReview").addEventListener("click", closeManualReview);
$("#manualReviewDialog").addEventListener("click", (event) => {
  if (event.target === event.currentTarget) closeManualReview();
});
$("#manualReviewForm").addEventListener("submit", async (event) => {
  event.preventDefault();
  if (!manualReviewJobId) return;
  const button = $("#submitManualReview");
  button.disabled = true;
  button.textContent = "正在提交";
  try {
    const form = new FormData(event.currentTarget);
    const body = Object.fromEntries(form.entries());
    const result = await api(`/api/cases/${encodeURIComponent(manualReviewJobId)}/manual-review`, {
      method: "POST",
      body: JSON.stringify(body)
    });
    closeManualReview();
    showToast(result.created ? "人工排查审批已创建" : "人工排查审批已发起，请勿重复提交");
  } catch (error) { showToast(error.message, "error"); }
  finally {
    button.disabled = false;
    button.textContent = "提交审批";
  }
});
$("#anomaly").addEventListener("input", (event) => {
  event.target.style.height = "auto";
  event.target.style.height = `${Math.min(120, event.target.scrollHeight)}px`;
  sessionStorage.setItem("caseagent-draft", JSON.stringify({
    occurred_on: $("#occurredOn").value, store: $("#store").value,
    material: $("#material").value,
    anomaly: $("#anomaly").value
  }));
});
$("#anomaly").addEventListener("keydown", (event) => {
  if (event.key === "Enter" && !event.shiftKey && !event.isComposing && event.keyCode !== 229) {
    event.preventDefault();
    $("#caseForm").requestSubmit();
  }
});
document.addEventListener("click", (event) => {
  const example = event.target.closest("[data-example]");
  if (!example) return;
  const values = {
    "库存": "可用库存显示与门店实际库存不一致，请分析首次异常层和传导原因。",
    "订货": "建议订货量较历史水平明显突增，请分析数据输入、策略路由和计算链路。",
    "推送": "计算结果已经生成，但门店端没有展示或收到推送，请定位阻断环节。"
  }[example.dataset.example];
  $("#anomaly").value = values;
  $("#store").focus();
});
document.addEventListener("keydown", (event) => {
  if (event.key === "Escape" && !$("#codexSidebar").hidden) {
    setCodexSidebarOpen(false);
    $("#codexToggle").focus();
    return;
  }
  if (event.key === "Escape" && $("#caseSidebar").classList.contains("is-open")) {
    closeSidebar();
    $("#menuButton").focus();
    return;
  }
  if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === "k" && !event.target.closest("input, textarea, select")) {
    event.preventDefault();
    resetCase();
  }
});
$("#codexToggle").addEventListener("click", () => {
  setCodexSidebarOpen($("#codexSidebar").hidden);
});
$("#codexClose").addEventListener("click", () => {
  setCodexSidebarOpen(false);
  $("#codexToggle").focus();
});
$("#occurredOn").value = localDateValue();
try {
  const draft = JSON.parse(sessionStorage.getItem("caseagent-draft") || "null");
  if (draft) Object.entries(draft).forEach(([name, value]) => {
    if (["trace_target", "model", "reasoning_effort"].includes(name)) return;
    const input = $(`[name="${name}"]`);
    if (input) input.value = value || "";
  });
} catch { sessionStorage.removeItem("caseagent-draft"); }
$("#traceTarget").value = "";
setExecutionMode(null);
ensureSession()
  .then(() => api("/api/health/ready").then((health) => {
    $("#serviceStatus").textContent = health.ready ? "CaseAgent 服务就绪" : "CaseAgent 服务不可用";
    $("#serviceDot").classList.toggle("is-offline", !health.ready);
  }).catch(() => {
    $("#serviceStatus").textContent = "CaseAgent 服务不可用";
    $("#serviceDot").classList.add("is-offline");
  }))
  .then(loadJobs)
  .then(async () => {
    const binding = new URLSearchParams(window.location.search).get("feishu_binding");
    if (binding) {
      showToast(
        binding === "success" ? "飞书身份绑定成功，请重新发起人工排查" : "飞书身份绑定失败，请重试",
        binding === "success" ? "success" : "error"
      );
      window.history.replaceState({}, "", window.location.pathname);
    }
    const pendingReview = binding === "success"
      ? sessionStorage.getItem("caseagent-pending-manual-review")
      : null;
    if (pendingReview) {
      sessionStorage.removeItem("caseagent-pending-manual-review");
      await loadConversation(pendingReview);
      await openManualReview(pendingReview);
      return;
    }
    const running = jobs.find((job) => ["queued", "running"].includes(job.status));
    if (running) void loadConversation(running.id);
  })
  .catch((error) => showToast(error.message, "error"));
document.addEventListener("visibilitychange", () => {
  if (!document.hidden) void loadJobs().catch((error) => showToast(error.message, "error"));
});
const sidebarMedia = window.matchMedia
  ? window.matchMedia("(max-width: 820px)")
  : { matches: false, addEventListener: null };
const syncSidebarAccessibility = () => {
  if (sidebarMedia.matches && !$("#caseSidebar").classList.contains("is-open")) $("#caseSidebar").setAttribute("inert", "");
  else $("#caseSidebar").removeAttribute("inert");
};
sidebarMedia.addEventListener?.("change", syncSidebarAccessibility);
syncSidebarAccessibility();
