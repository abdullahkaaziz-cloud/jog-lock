// Jog for It's three PostHog dashboards (docs/analytics.md), as data. Run in a signed-in
// eu.posthog.com page (it uses that session, never a key): it adds only what's missing.
// Every insight counts release builds only (variant = release).
const PROJECT = 400923;
const VARIANT = "release";
const event = (name, opts = {}) => {
  const { label, math = "total", prop, ...where } = opts;
  const node = { kind: "EventsNode", event: name, name: label || name, custom_name: label || name, math,
    properties: Object.entries(where).map(([key, value]) => ({ key, value: [value], operator: "exact", type: "event" })) };
  if (prop) node.math_property = prop;
  return node;
};
const base = (days) => ({ dateRange: { date_from: `-${days}d` }, filterTestAccounts: false,
  properties: [{ key: "variant", value: [VARIANT], operator: "exact", type: "event" }] });
const broken = (by) => (by ? { breakdownFilter: { breakdown: by, breakdown_type: "event" } } : {});
const trends = (series, by) => ({ kind: "TrendsQuery", series, interval: "day", ...base(30), ...broken(by) });
const funnel = (series, days = 14, by) => ({ kind: "FunnelsQuery", series, ...base(90), ...broken(by),
  funnelsFilter: { funnelVizType: "steps", funnelOrderType: "ordered", funnelWindowInterval: days,
    funnelWindowIntervalUnit: "day" } });
const habit = () => {
  const met = { id: "run_finished", name: "run_finished", type: "events", kind: "EventsNode",
    properties: event("run_finished", { outcome: "goal_met" }).properties };
  return { kind: "RetentionQuery", ...base(90), retentionFilter: { period: "Day", totalIntervals: 31,
    retentionType: "retention_first_time", targetEntity: met, returningEntity: met } };
};
const DASHBOARDS = {
  "First run": [
    ["First run, step by step", funnel([
      event("onboarding_step_viewed", { label: "Screen Time page", step: "screen_time" }),
      event("onboarding_step_viewed", { label: "Choose apps", step: "apps" }),
      event("onboarding_step_viewed", { label: "Distance", step: "distance" }),
      event("onboarding_step_viewed", { label: "Ready", step: "ready" }),
      event("onboarding_completed"),
      event("run_started", { label: "First run started" }),
      event("run_finished", { label: "First run met its target", outcome: "goal_met" }),
      event("apps_unlocked", { label: "First unlock" }),
    ])],
    ["Screen Time permission", trends([event("screen_time_permission")], "result")],
    ["Location permission", trends([event("location_permission")], "result")],
    ["Motion & Fitness permission", trends([event("motion_permission")], "result")],
    ["Plans chosen in the first run", trends([event("onboarding_completed")], "plan")],
    ["Daily targets chosen", trends([event("onboarding_completed")], "goal")],
  ],
  "Runs and the lock": [
    ["Runs started", trends([event("run_started")], "mode")],
    ["How runs end", trends([event("run_finished")], "outcome")],
    ["Run problems", trends([event("run_problem")], "kind")],
    ["Unlocks", trends([event("apps_unlocked")], "by")],
    ["Borrowing and banked minutes", trends([event("borrowed"), event("banked_minutes_used")])],
    ["The lock turned off or losing access", trends([event("lock_stopped")], "reason")],
    ["Habit: a run that met its target, again", habit()],
    ["Sharing", trends([event("run_shared")], "kind")],
    ["Lock buddies", trends([event("buddy_team")], "change")],
    ["People opening the app", trends([event("app_opened", { label: "People", math: "dau" })])],
  ],
  "Plus": [
    ["Paywall to free trial", funnel([event("paywall_viewed"), event("trial_started")], 1, "source")],
    ["Where the paywall opens", trends([event("paywall_viewed")], "source")],
    ["How the paywall closes", trends([event("paywall_closed")], "result")],
    ["The free plan's one-app question", trends([event("free_limit")], "answer")],
    ["Trials, subscriptions and ends", trends([event("trial_started"), event("subscription_started"),
      event("subscription_ended")])],
  ],
};
const csrf = (document.cookie.split("; ").find((c) => c.startsWith("posthog_csrftoken=")) || "").split("=")[1];
const call = async (path, body) => {
  const r = await fetch(`/api/projects/${PROJECT}${path}`, { method: body ? "POST" : "GET", credentials: "include",
    headers: { "Content-Type": "application/json", "X-CSRFToken": csrf }, body: body ? JSON.stringify(body) : undefined });
  return [r.status, await r.json()];
};
const log = [];
const [, dashboards] = await call("/dashboards/?limit=200");
const have = Object.fromEntries(dashboards.results.filter((d) => !d.deleted).map((d) => [d.name, d.id]));
const [, insights] = await call("/insights/?limit=500&saved=true");
const made = new Set(insights.results.map((i) => i.name));
for (const [dashboard, items] of Object.entries(DASHBOARDS)) {
  if (!have[dashboard]) {
    const [status, answer] = await call("/dashboards/", { name: dashboard,
      description: "Usage data from people who said yes; release builds only (docs/analytics.md)." });
    if (status >= 300) { log.push(`Cannot create ${dashboard}: ${JSON.stringify(answer).slice(0, 200)}`); continue; }
    have[dashboard] = answer.id;
  }
  for (const [name, query] of items) {
    if (made.has(name)) { log.push(`already there: ${name}`); continue; }
    const [status, answer] = await call("/insights/", { name, saved: true, dashboards: [have[dashboard]],
      query: { kind: "InsightVizNode", source: query } });
    log.push(`${status < 300 ? "created" : "FAILED"}: ${dashboard} · ${name}` +
      (status < 300 ? "" : ` ${JSON.stringify(answer).slice(0, 200)}`));
  }
  log.push(`${dashboard}: https://eu.posthog.com/project/${PROJECT}/dashboard/${have[dashboard]}`);
}
log;
