import assert from "node:assert/strict";
import { test } from "node:test";
import { DispatchVariableSchema, decode, HostPatchSchema, InvitationCreateSchema } from "../build/schemas/schemas.ts";

test("dispatch variable parsing preserves the value and an explicit false flag", () => {
  const variable = { name: "TUMPEL_SESSION_ID", value: "session-123" };
  assert.deepEqual(DispatchVariableSchema.parse(variable), variable);
  assert.deepEqual(DispatchVariableSchema.parse({ ...variable, secret: false }), { ...variable, secret: false });
});

test("the named schemas refuse an unknown enum value", () => {
  assert.equal(InvitationCreateSchema.safeParse({ email: "a@example.com", role: "Admin" }).success, false);
});

test("a host patch names at least one known field and keeps an explicit 0", () => {
  const accepts = (body) => HostPatchSchema.safeParse(body).success;
  assert.deepEqual(
    [
      accepts({}),
      accepts({ name: "h1", extra: 1 }),
      accepts({ memoryOversubscriptionPercent: null }),
      accepts({ memoryOversubscriptionPercent: 0 }),
      accepts({ diskOversubscriptionPercent: 300 }),
      accepts({ diskOversubscriptionPercent: 301 }),
      accepts({ placement: "Open" }),
      accepts({ placement: "Paused" }),
      accepts({ placement: "Draining" }),
      accepts({ runtime: { boxCapacity: 20 } }),
      accepts({
        runtime: { memoryMib: 8192, budgets: { bootSeconds: 60, firstLineSeconds: 30, snapshotSeconds: 120 } },
      }),
      accepts({ runtime: { boxCapacity: 0 } }),
      accepts({ runtime: { boxCapacity: 257 } }),
      accepts({ runtime: { unknownField: 1 } }),
      accepts({ runtime: {} }),
      accepts({ runtime: null }),
    ],
    [false, false, false, true, true, false, true, true, false, true, true, false, false, false, false, false],
  );
  assert.deepEqual(HostPatchSchema.parse({ memoryOversubscriptionPercent: 0 }), { memoryOversubscriptionPercent: 0 });
  assert.deepEqual(HostPatchSchema.parse({ diskOversubscriptionPercent: 0 }), { diskOversubscriptionPercent: 0 });
  assert.deepEqual(HostPatchSchema.parse({ placement: "Paused" }), { placement: "Paused" });
  assert.deepEqual(HostPatchSchema.parse({ runtime: { boxCapacity: 20, updateGraceSeconds: 0 } }), {
    runtime: { boxCapacity: 20, updateGraceSeconds: 0 },
  });
});

test("decode keeps a host whose placement is missing or unknown", () => {
  const host = {
    hostId: "host-1",
    tenantId: "tenant-1",
    name: "tumpel",
    state: "Enrolled",
    health: "Healthy",
    reportedHealth: "Healthy",
    architecture: "Amd64",
    cpuCount: 4,
    memoryBytes: 8589934592,
    publicKey: "cHVibGljLWtleQ==",
    supervisorVersion: "1.0.0",
    labels: [],
    memoryOversubscriptionPercent: 25,
    diskOversubscriptionPercent: 100,
    supervisorUpdateStep: { state: "NotReported" },
    supervisorUpdateFailure: { state: "NotReported" },
    channelProtocol: { state: "NotReported" },
    guestProtocol: { state: "NotReported" },
    createdAt: 0,
    updatedAt: 0,
    presence: "Offline",
  };
  assert.deepEqual(decode("HostSchema", host), { success: true, data: host, unrecognised: [] });
  assert.deepEqual(decode("HostSchema", { ...host, placement: "Draining" }), {
    success: true,
    data: { ...host, placement: "Unrecognised" },
    unrecognised: ["Draining"],
  });
  const runtime = { boxCapacity: 20, memoryMib: 8192 };
  assert.deepEqual(decode("HostSchema", { ...host, runtime }), {
    success: true,
    data: { ...host, runtime },
    unrecognised: [],
  });
  assert.equal(decode("HostSchema", { ...host, runtime: { boxCapacity: 0 } }).success, false);
});

test("decode reads an unknown enum value as Unrecognised and names it", () => {
  assert.deepEqual(decode("InvitationCreateSchema", { email: "a@example.com", role: "Admin" }), {
    success: true,
    data: { email: "a@example.com", role: "Unrecognised" },
    unrecognised: ["Admin"],
  });
});

test("decode keeps the payload of an unknown tag", () => {
  assert.deepEqual(decode("SessionOriginSchema", { kind: "Pull", pullNumber: 7 }), {
    success: true,
    data: { kind: "Unrecognised", pullNumber: 7 },
    unrecognised: ["Pull"],
  });
});

test("decode still validates a known tag", () => {
  assert.equal(decode("SessionOriginSchema", { kind: "Issue", issueNumber: 7 }).success, false);
});

test("decode names nothing from a plain union branch that failed", () => {
  const usage = [{ measure: "NewMeasure", window: "NewWindow", limit: 1 }];
  assert.deepEqual(decode("TenantLimitsSetSchema", { reset: true, usage }), {
    success: true,
    data: { reset: true },
    unrecognised: [],
  });
});
