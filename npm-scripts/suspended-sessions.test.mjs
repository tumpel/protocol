import assert from "node:assert/strict";
import { test } from "node:test";
import {
  BoxDiskLimit,
  BoxDiskLimitSchema,
  ControlFrameSchema,
  EventFrameSchema,
  HostFrameSchema,
  SessionSchema,
  TenantEventSchema,
} from "../build/schemas/schemas.ts";

test("a session reads Suspended with its host and box", () => {
  const session = {
    sessionId: "session-1",
    tenantId: "tenant-1",
    principalId: "principal-1",
    personaId: "persona-1",
    repository: "tumpel/protocol",
    origin: { kind: "Prompt" },
    startedBy: { kind: "Person", principalId: "principal-1" },
    tags: [],
    harness: "ClaudeCode",
    harnessVersion: "2.1.0",
    model: "claude-opus-5-5",
    lastTurnId: "turn-1",
    lastTurnState: "Completed",
    lastTurnAt: "2026-12-10T10:00:00.000Z",
    lastTurn: {
      turnId: "turn-1",
      tenantId: "tenant-1",
      sessionId: "session-1",
      boxId: "box-1",
      prompt: "Run the checks",
      lineCount: 2,
      createdAt: 1,
      updatedAt: 2,
      state: "Completed",
    },
    boxRetention: "Auto",
    createdAt: 1,
    updatedAt: 2,
    hostId: "host-1",
    boxId: "box-1",
    state: "Suspended",
  };
  assert.deepEqual(SessionSchema.parse(session), session);
});

test("the channel carries BoxSuspend, BoxSuspended and SuspendedDiskEvicted frames", () => {
  const suspend = {
    type: "Frame",
    seq: 1,
    ack: 0,
    message: { type: "BoxSuspend", sessionId: "session-1", boxId: "box-1" },
  };
  assert.deepEqual(ControlFrameSchema.parse(suspend), suspend);
  const suspended = {
    type: "Frame",
    seq: 2,
    ack: 1,
    message: { type: "BoxSuspended", sessionId: "session-1", boxId: "box-1", diskBytes: 4096 },
  };
  assert.deepEqual(HostFrameSchema.parse(suspended), suspended);
  const evicted = {
    type: "Frame",
    seq: 3,
    ack: 1,
    message: { type: "SuspendedDiskEvicted", sessionId: "session-1", boxId: "box-1", diskBytes: 4096 },
  };
  assert.deepEqual(HostFrameSchema.parse(evicted), evicted);
});

test("the SessionSuspended event reaches the event log and the follow frames", () => {
  const event = {
    event: "SessionSuspended",
    eventId: 4,
    tenantId: "tenant-1",
    createdAt: 3,
    sessionId: "session-1",
  };
  assert.deepEqual(TenantEventSchema.parse(event), event);
  assert.deepEqual(EventFrameSchema.parse(event), event);
});

test("the default box disk is 131072 MiB", () => {
  assert.equal(BoxDiskLimitSchema.parse(BoxDiskLimit.DefaultMib), 131072);
  assert.equal(BoxDiskLimitSchema.parse(BoxDiskLimit.MaxMib), 262144);
  assert.equal(BoxDiskLimitSchema.safeParse(32768).success, false);
});
