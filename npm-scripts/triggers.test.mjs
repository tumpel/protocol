import assert from "node:assert/strict";
import { test } from "node:test";
import { ConfigTriggerSchema, TriggerCreateSchema, TriggerSchema } from "../build/schemas/schemas.ts";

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

test("a config trigger naming a target session or handover is refused", () => {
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
  const handover = ConfigTriggerSchema.safeParse({
    ...configTrigger,
    handover: { sessionId: "session-1" },
  });
  assert.equal(handover.success, false);
});

test("a config trigger accepts untargeted Schedule sources without runtime state", () => {
  const cron = {
    name: "morning-briefing",
    source: {
      kind: "Schedule",
      when: { kind: "Cron", expression: "0 7 * * *", timeZone: "Europe/Amsterdam" },
      repository: "https://github.com/acme/app",
    },
    model: "claude-opus-5-5",
    prompt: "Plan the day",
    personaName: "reviewer",
  };
  assert.deepEqual(ConfigTriggerSchema.parse(cron), cron);
  const at = {
    ...cron,
    source: {
      kind: "Schedule",
      when: { kind: "At", at: "2026-12-11T07:00:00Z" },
      repository: "https://github.com/acme/app",
    },
  };
  assert.deepEqual(ConfigTriggerSchema.parse(at), at);
  const withState = {
    ...cron,
    source: { ...cron.source, state: { kind: "Paused", pausedAt: "2026-12-10T06:00:00Z" } },
  };
  assert.equal(ConfigTriggerSchema.safeParse(withState).success, false);
});

test("a config trigger with a Connector source is refused", () => {
  const configTrigger = {
    name: "answer-posted",
    source: { kind: "Connector", connectorId: "connector-1", event: "answer.posted", conditions: [] },
    model: "claude-opus-5-5",
    prompt: "Hi",
    personaName: "reviewer",
  };
  assert.equal(ConfigTriggerSchema.safeParse(configTrigger).success, false);
});
