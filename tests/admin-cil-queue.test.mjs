import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { createRequire } from "node:module";
import test from "node:test";
import ts from "typescript";

const require = createRequire(import.meta.url);

function load(path, mocks = {}) {
  const code = ts.transpileModule(readFileSync(new URL(`../${path}`, import.meta.url), "utf8"), {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2022 },
  }).outputText;
  const loadedModule = { exports: {} };
  new Function("require", "module", "exports", code)((id) => mocks[id] ?? require(id), loadedModule, loadedModule.exports);
  return loadedModule.exports;
}

test("initial CIL admin projection is stage-separated, bounded, and payload-safe", async () => {
  const calls = [];
  const responses = {
    deal_stage_entries: {
      data: [{
        id: "cil-1",
        agent_id: "agent-1",
        project_id: "project-1",
        property_name: "Published project",
        developer_name: "Developer",
        status: "Submitted",
        created_at: "2026-12-05T08:00:00.000Z",
        updated_at: "2026-12-05T08:00:00.000Z",
        unit_code: "A-101",
        amount: "1250000.00",
        is_demo: false,
        payload: { clientName: "Private client", clientPhone: "+201000000000", notes: "Private note" },
        attachments: ["agent-1/request.pdf"],
      }],
      error: null,
    },
    users_profile: { data: [{ id: "agent-1", display_name: "Agent One" }], error: null },
  };
  const supabaseServer = {
    from(table) {
      const query = {
        select(value) { calls.push([table, "select", value]); return query; },
        eq(key, value) { calls.push([table, "eq", key, value]); return query; },
        order(key, value) { calls.push([table, "order", key, value]); return query; },
        limit(value) { calls.push([table, "limit", value]); return query; },
        in(key, value) { calls.push([table, "in", key, value]); return query; },
        then(resolve, reject) { return Promise.resolve(responses[table]).then(resolve, reject); },
      };
      return query;
    },
  };
  const { fetchInitialCils } = load("src/lib/adminDeals.ts", { "./supabaseServer": { supabaseServer } });

  const result = await fetchInitialCils(500, "live");

  assert.equal(result.available, true);
  assert.deepEqual(result.entries, [{
    id: "cil-1",
    agentId: "agent-1",
    agentName: "Agent One",
    projectName: "Published project",
    developerName: "Developer",
    unitCode: "A-101",
    amount: "1250000",
    status: "Submitted",
    createdAt: "2026-12-05T08:00:00.000Z",
    updatedAt: "2026-12-05T08:00:00.000Z",
    isDemo: false,
  }]);

  assert.ok(calls.some(([table, method, value]) => table === "deal_stage_entries" && method === "select" && value.includes("unit_code:payload->>unitCode") && value.includes("amount:payload->>saleAmount")));
  assert.ok(calls.some(([table, method, key, value]) => table === "deal_stage_entries" && method === "eq" && key === "stage" && value === "CIL"));
  assert.ok(calls.some(([table, method, key, value]) => table === "deal_stage_entries" && method === "eq" && key === "is_demo" && value === false));
  assert.ok(calls.some(([table, method, value]) => table === "deal_stage_entries" && method === "limit" && value === 100));
  const profileSelect = calls.find(([table, method]) => table === "users_profile" && method === "select");
  assert.equal(profileSelect?.[2], "id, display_name");
  const cilSelect = calls.find(([table, method]) => table === "deal_stage_entries" && method === "select");
  assert.doesNotMatch(cilSelect?.[2] ?? "", /clientName|clientPhone|notes|attachments/);
  assert.equal(Object.hasOwn(result.entries[0], "clientName"), false);
  assert.equal(Object.hasOwn(result.entries[0], "attachments"), false);
});

test("initial CIL queue remains a read-only surface separate from sales-claim actions", () => {
  const page = readFileSync(new URL("../src/app/deals/page.tsx", import.meta.url), "utf8");
  const queue = readFileSync(new URL("../src/components/InitialCilQueue.tsx", import.meta.url), "utf8");
  assert.match(page, /fetchInitialCils/);
  assert.match(page, /<InitialCilQueue/);
  assert.match(queue, /Read-only mobile submissions/);
  assert.match(queue, /Client details and private document paths are withheld/);
  assert.doesNotMatch(queue, /api\/sales-claims|<form|onClick=/);
});
