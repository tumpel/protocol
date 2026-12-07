import assert from "node:assert/strict";
import { test } from "node:test";
import { ConfigTriggerSchema, ConnectorSchema, TriggerCreateSchema, TriggerSchema } from "../build/schemas/schemas.ts";

test("a trigger may target a session and listen to check suites and reviews", () => {
  for (const event of ["check_suite", "pull_request_review"]) {
    const create = {
      name: `wake-session-1-pr-7-${event}`,
      source: { kind: "GitHub", event, conditions: [{ field: "repository.full_name", values: ['"tumpel/protocol"'] }] },
      sessionId: "session-1",
      personaId: "persona-1",
      model: "claude-opus-5-5",
      prompt: "PR 7: {{action}}",
    };
    assert.deepEqual(TriggerCreateSchema.parse(create), create);
    const trigger = {
      ...create,
      triggerId: "trigger-1",
      tenantId: "tenant-1",
      principalId: "principal-1",
      createdAt: 1,
      updatedAt: 1,
    };
    assert.deepEqual(TriggerSchema.parse(trigger), trigger);
  }
});

test("a config trigger naming a target session is refused", () => {
  const configTrigger = {
    name: "agent-review",
    source: { kind: "GitHub", event: "status", conditions: [] },
    model: "claude-opus-5-5",
    prompt: "Review {{sha}}",
    personaName: "reviewer",
  };
  assert.deepEqual(ConfigTriggerSchema.parse(configTrigger), configTrigger);
  const refused = ConfigTriggerSchema.safeParse({ ...configTrigger, sessionId: "session-1" });
  assert.equal(refused.success, false);
  assert.deepEqual(
    refused.error.issues.map((issue) => issue.path),
    [["sessionId"]],
  );
});

test("a connector trigger targets a session, or starts one on its repository, but never comes from config", () => {
  const source = {
    kind: "Connector",
    connectorId: "connector-1",
    event: "answer.posted",
    conditions: [{ field: "data.sessionId", values: ['"session-1"'] }],
  };
  const targeted = {
    name: "wake-session-1-answer",
    source,
    sessionId: "session-1",
    personaId: "persona-1",
    model: "claude-opus-5-5",
    prompt: "Answer: {{data.answer}}",
  };
  assert.deepEqual(TriggerCreateSchema.parse(targeted), targeted);
  const untargeted = {
    name: "answer-posted",
    source: { ...source, repository: "https://github.com/tumpel/protocol" },
    personaId: "persona-1",
    model: "claude-opus-5-5",
    prompt: "Answer: {{data.answer}}",
  };
  assert.deepEqual(TriggerCreateSchema.parse(untargeted), untargeted);
  const configTrigger = {
    name: "answer-posted",
    source,
    model: "claude-opus-5-5",
    prompt: "Hi",
    personaName: "reviewer",
  };
  assert.equal(ConfigTriggerSchema.safeParse(configTrigger).success, false);
});

test("a connector reads with its webhook catalog, and a failed webhook says why", () => {
  const connector = {
    auth: "OAuth",
    connectorId: "connector-1",
    tenantId: "tenant-1",
    name: "recall",
    url: "https://recall.example/mcp",
    status: { state: "Connected", connectedAt: "2026-12-07T10:00:00Z" },
    webhook: { state: "Registered", events: ["answer.posted"], updatedAt: 1 },
    createdAt: 1,
    updatedAt: 1,
  };
  assert.deepEqual(ConnectorSchema.parse(connector), connector);
  const failed = { ...connector, webhook: { state: "Failed", events: [], updatedAt: 1 } };
  assert.equal(ConnectorSchema.safeParse(failed).success, false);
  const explained = { ...connector, webhook: { ...failed.webhook, detail: "The server refused the registration." } };
  assert.deepEqual(ConnectorSchema.parse(explained), explained);
});
