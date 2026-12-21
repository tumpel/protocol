import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";
import {
  ControlEnvelopeSchema,
  ControlFrameSchema,
  HostEnvelopeSchema,
  HostFrameSchema,
} from "../build/schemas/schemas.ts";
import { channelWindowPaths, raiseOldest, raiseVersion } from "../typespec/npm-scripts/channel-window.mjs";
import {
  channelWireLock,
  channelWireShape,
  checkChannelWire,
  lockShape,
} from "../typespec/npm-scripts/channel-wire-shape.mjs";

const ROOT = dirname(dirname(fileURLToPath(import.meta.url)));
mkdirSync(join(ROOT, ".tmp"), { recursive: true });
const DIR = mkdtempSync(join(ROOT, ".tmp", "channel-wire-test-"));
after(() => rmSync(DIR, { recursive: true, force: true }));

const REF = "#/components/schemas/";

const schemas = (version, offer) => ({
  ChannelProtocol: { type: "integer", minimum: version, maximum: version, "x-bound-names": ["Oldest", "Version"] },
  "Channel.ControlMessage": { oneOf: [{ $ref: `${REF}Channel.TurnOffer` }] },
  "Channel.TurnOffer": offer,
  Harness: { type: "string", enum: ["ClaudeCode", "Codex"] },
});

const OFFER = {
  type: "object",
  required: ["type", "harness"],
  properties: { type: { type: "string", enum: ["TurnOffer"] }, harness: { $ref: `${REF}Harness` } },
};

const WITH_IMAGE = {
  ...OFFER,
  required: [...OFFER.required, "image"],
  properties: { ...OFFER.properties, image: { type: "string", description: "The boot image." } },
};

test("a required field added without a protocol bump fails", () => {
  const result = checkChannelWire(channelWireShape(schemas(14, OFFER)), channelWireShape(schemas(14, WITH_IMAGE)));
  assert.deepEqual(result, { ok: false, changes: ["added Channel.TurnOffer.image"] });
});

test("the same field added with a protocol bump passes", () => {
  const result = checkChannelWire(channelWireShape(schemas(14, OFFER)), channelWireShape(schemas(15, WITH_IMAGE)));
  assert.deepEqual(result, { ok: true });
});

test("a retyped field, a new message and a removed enum member fail without a bump", () => {
  const previous = channelWireShape(schemas(14, WITH_IMAGE));
  const next = schemas(14, {
    ...WITH_IMAGE,
    properties: { ...WITH_IMAGE.properties, image: { $ref: `${REF}Harness` } },
  });
  next["Channel.ControlMessage"] = {
    oneOf: [{ $ref: `${REF}Channel.TurnOffer` }, { $ref: `${REF}Channel.TurnClaimed` }],
  };
  next["Channel.TurnClaimed"] = { type: "object", required: [], properties: {} };
  next.Harness = { type: "string", enum: ["ClaudeCode"] };
  assert.deepEqual(checkChannelWire(previous, channelWireShape(next)), {
    ok: false,
    changes: [
      "removed Harness.Codex",
      "added Channel.ControlMessage variant Channel.TurnClaimed",
      "changed Channel.TurnOffer.image",
    ],
  });
});

test("a changed description is not a wire change", () => {
  const described = { ...WITH_IMAGE, properties: { ...WITH_IMAGE.properties, image: { type: "string" } } };
  const result = checkChannelWire(channelWireShape(schemas(14, WITH_IMAGE)), channelWireShape(schemas(14, described)));
  assert.deepEqual(result, { ok: true });
});

const openapi = JSON.parse(readFileSync(new URL("../build/openapi/openapi.json", import.meta.url), "utf8"));
const lock = channelWireShape(openapi.components.schemas);

const withField = (shape, version) => {
  const [name, schema] = Object.entries(shape.schemas).find(([, entry]) => entry.fields !== undefined);
  return {
    channelProtocolVersion: version,
    schemas: { ...shape.schemas, [name]: { fields: { ...schema.fields, addedField: '{"type":"string"}' } } },
  };
};

test("a field added to the generated shape without a bump fails against it", () => {
  const result = checkChannelWire(lock, withField(lock, lock.channelProtocolVersion));
  assert.equal(result.ok, false);
  assert.match(result.changes.join(), /^added .+\.addedField$/);
});

test("a field added to the generated shape with a bump passes against it", () => {
  assert.deepEqual(checkChannelWire(lock, withField(lock, lock.channelProtocolVersion + 1)), { ok: true });
});

test("a lowered version does not excuse a change", () => {
  const base = channelWireShape(schemas(15, OFFER));
  const lowered = channelWireShape(schemas(14, WITH_IMAGE));
  assert.equal(checkChannelWire(base, lowered).ok, false);
});

test("a lock holds the raw schemas, and its shape ignores descriptions", () => {
  const described = { ...OFFER, description: "A turn on offer." };
  const raw = channelWireLock({ ...schemas(14, described), Session: { type: "object" } });
  assert.deepEqual(raw.schemas["Channel.TurnOffer"], described);
  assert.equal(raw.schemas.Session, undefined);
  assert.deepEqual(lockShape(raw), channelWireShape(schemas(14, OFFER)));
});

test("an optional field added without a protocol bump passes, since both ends ignore fields they do not know", () => {
  const optional = { ...OFFER, properties: { ...OFFER.properties, note: { type: "string" } } };
  const result = checkChannelWire(channelWireShape(schemas(14, OFFER)), channelWireShape(schemas(14, optional)));
  assert.deepEqual(result, { ok: true });
});

test("a new model reached only through a new optional field passes without a protocol bump", () => {
  const next = schemas(14, { ...OFFER, properties: { ...OFFER.properties, range: { $ref: `${REF}Range` } } });
  next.Range = { type: "object", required: ["oldest"], properties: { oldest: { type: "integer" } } };
  assert.deepEqual(checkChannelWire(channelWireShape(schemas(14, OFFER)), channelWireShape(next)), { ok: true });
});

test("a new model behind a new required field fails without a protocol bump", () => {
  const next = schemas(14, {
    ...OFFER,
    required: [...OFFER.required, "range"],
    properties: { ...OFFER.properties, range: { $ref: `${REF}Range` } },
  });
  next.Range = { type: "object", required: ["oldest"], properties: { oldest: { type: "integer" } } };
  assert.deepEqual(checkChannelWire(channelWireShape(schemas(14, OFFER)), channelWireShape(next)), {
    ok: false,
    changes: ["added Channel.TurnOffer.range"],
  });
});

test("an optional field of a new enum added without a protocol bump passes, and that enum as a required field fails", () => {
  const next = (required) => {
    const shape = schemas(14, {
      ...OFFER,
      required: [...OFFER.required, ...required],
      properties: { ...OFFER.properties, setup: { $ref: `${REF}SetupHarness` } },
    });
    shape.SetupHarness = { type: "string", enum: ["ClaudeCode", "Codex"] };
    return channelWireShape(shape);
  };
  const previous = channelWireShape(schemas(14, OFFER));
  assert.deepEqual(checkChannelWire(previous, next([])), { ok: true });
  assert.deepEqual(checkChannelWire(previous, next(["setup"])), {
    ok: false,
    changes: ["added Channel.TurnOffer.setup"],
  });
});

test("an optional field removed without a protocol bump fails", () => {
  const optional = { ...OFFER, properties: { ...OFFER.properties, note: { type: "string" } } };
  const result = checkChannelWire(channelWireShape(schemas(14, optional)), channelWireShape(schemas(14, OFFER)));
  assert.deepEqual(result, { ok: false, changes: ["removed Channel.TurnOffer.note"] });
});

test("an optional field turned required is a wire change", () => {
  const optional = { ...WITH_IMAGE, required: OFFER.required };
  const result = checkChannelWire(channelWireShape(schemas(14, optional)), channelWireShape(schemas(14, WITH_IMAGE)));
  assert.deepEqual(result, { ok: false, changes: ["changed Channel.TurnOffer.image"] });
});

test("raising Version edits only the version constant", () => {
  const paths = channelWindowPaths(join(DIR, "bump"));
  mkdirSync(dirname(paths.models), { recursive: true });
  writeFileSync(paths.models, "const ChannelProtocolOldest = 18;\nconst ChannelProtocolVersion = 18;\n");
  assert.deepEqual(raiseVersion(paths), { oldest: 18, version: 19 });
  assert.equal(
    readFileSync(paths.models, "utf8"),
    "const ChannelProtocolOldest = 18;\nconst ChannelProtocolVersion = 19;\n",
  );
});

test("raising Oldest edits only the oldest constant", () => {
  const paths = channelWindowPaths(join(DIR, "drop"));
  mkdirSync(dirname(paths.models), { recursive: true });
  writeFileSync(paths.models, "const ChannelProtocolOldest = 16;\nconst ChannelProtocolVersion = 18;\n");
  assert.deepEqual(raiseOldest(paths), { oldest: 17, version: 18 });
  assert.equal(
    readFileSync(paths.models, "utf8"),
    "const ChannelProtocolOldest = 17;\nconst ChannelProtocolVersion = 18;\n",
  );
});

test("raising Oldest past Version fails", () => {
  const paths = channelWindowPaths(join(DIR, "floor"));
  mkdirSync(dirname(paths.models), { recursive: true });
  writeFileSync(paths.models, "const ChannelProtocolOldest = 18;\nconst ChannelProtocolVersion = 18;\n");
  assert.throws(() => raiseOldest(paths), /ChannelProtocolOldest already equals ChannelProtocolVersion \(18\)/);
});

const dropFixture = (name) => {
  const repo = join(DIR, name);
  const scripts = join(repo, "typespec", "npm-scripts");
  mkdirSync(scripts, { recursive: true });
  for (const script of ["channel-wire-drop.mjs", "channel-window.mjs"])
    copyFileSync(join(ROOT, "typespec", "npm-scripts", script), join(scripts, script));
  writeFileSync(join(repo, "package.json"), '{ "private": true, "scripts": { "generate": "node --version" } }\n');
  const paths = channelWindowPaths(join(repo, "typespec"));
  mkdirSync(dirname(paths.models), { recursive: true });
  writeFileSync(paths.models, "const ChannelProtocolOldest = 17;\nconst ChannelProtocolVersion = 18;\n");
  const drop = (...args) =>
    spawnSync(process.execPath, [join(scripts, "channel-wire-drop.mjs"), ...args], { cwd: repo, encoding: "utf8" });
  return { paths, drop };
};

test("channel:drop refuses without --confirm-fleet-drained and changes nothing", () => {
  const { paths, drop } = dropFixture("drop-refused");
  const run = drop();
  assert.equal(run.status, 1);
  assert.match(run.stderr, /locks out every host still on the oldest version.+--confirm-fleet-drained/);
  assert.equal(
    readFileSync(paths.models, "utf8"),
    "const ChannelProtocolOldest = 17;\nconst ChannelProtocolVersion = 18;\n",
  );
});

test("channel:drop with --confirm-fleet-drained raises Oldest", () => {
  const { paths, drop } = dropFixture("drop-confirmed");
  const run = drop("--confirm-fleet-drained");
  assert.equal(run.status, 0, run.stderr);
  assert.equal(
    readFileSync(paths.models, "utf8"),
    "const ChannelProtocolOldest = 18;\nconst ChannelProtocolVersion = 18;\n",
  );
});

test("a snapshot not stored frame names the snapshot and why", () => {
  const notStored = (reason) =>
    ControlFrameSchema.safeParse({
      type: "Frame",
      seq: 1,
      ack: 0,
      message: { type: "SnapshotNotStored", snapshotId: "snp_01", reason },
    });
  assert.deepEqual(notStored("Rejected").data?.message, {
    type: "SnapshotNotStored",
    snapshotId: "snp_01",
    reason: "Rejected",
  });
  assert.equal(notStored(undefined).success, false);
});

test("a setup box offer decodes with and without the box size", () => {
  const digest = "0".repeat(64);
  const offer = {
    type: "ClaudeSetupBoxOffer",
    claudeSetupId: "cst_01",
    tenantId: "tnt_01",
    boxId: "box_01",
    harnessVersion: "2.1.0",
    image: {
      kind: "Full",
      imageDigest: digest,
      kernelDigest: digest,
      manifestDigest: digest,
      imageUrl: "https://images.example/image",
      kernelUrl: "https://images.example/kernel",
      manifestUrl: "https://images.example/manifest",
      downloadExpiresAt: "2026-12-05T12:00:00Z",
      fetchSeconds: 600,
    },
    tokenUrl: "https://api.example/token",
    tokenCredential: "t".repeat(43),
    expiresAt: "2026-12-05T12:30:00Z",
    urlSeconds: 120,
    codeSeconds: 900,
  };
  const decode = (message) => ControlFrameSchema.safeParse({ type: "Frame", seq: 1, ack: 0, message }).data?.message;
  assert.deepEqual(decode(offer), offer);
  const sized = { ...offer, boxMemoryMib: 2048, boxDiskMib: 32768 };
  assert.deepEqual(decode(sized), sized);
});

test("a legacy restore names part 1 or later and at most 500 chunks", () => {
  const frame = {
    type: "Frame",
    seq: 1,
    ack: 0,
    message: {
      type: "RestoreChunks",
      turnId: "trn_01",
      part: 1,
      chunks: Array.from({ length: 500 }, (_, offset) => ({
        digest: offset.toString(16).padStart(64, "0"),
        packDigest: "f".repeat(64),
        offset,
        length: 1,
      })),
    },
  };
  assert.deepEqual(HostFrameSchema.parse(frame), frame);
  const extraChunk = { digest: "e".repeat(64), packDigest: "f".repeat(64), offset: 500, length: 1 };
  const tooMany = { ...frame, message: { ...frame.message, chunks: [...frame.message.chunks, extraChunk] } };
  assert.equal(HostFrameSchema.safeParse(tooMany).success, false);
  const partZero = { ...frame, message: { ...frame.message, part: 0 } };
  assert.equal(HostFrameSchema.safeParse(partZero).success, false);
});

test("a welcome decodes without holds on channel 46 and with an empty or filled list on 47", () => {
  const older = { type: "Welcome", hostId: "hst_01", protocolVersion: 46 };
  const welcome = { type: "Welcome", hostId: "hst_01", protocolVersion: 47 };
  const warm = {
    sessionId: "ses_01",
    boxId: "box_01",
    boxRetention: "Auto",
    idleSeconds: 900,
    snapshotCurrent: false,
  };
  const running = {
    sessionId: "ses_02",
    boxId: "box_02",
    boxRetention: "Warm",
    idleSeconds: 900,
    snapshotCurrent: true,
    turn: { turnId: "trn_02", deadline: "2026-12-05T12:00:00Z", cancelPending: true },
  };
  assert.deepEqual(ControlEnvelopeSchema.parse(older), older);
  assert.deepEqual(ControlEnvelopeSchema.parse({ ...welcome, holds: [] }), { ...welcome, holds: [] });
  assert.deepEqual(ControlEnvelopeSchema.parse({ ...welcome, holds: [warm, running] }), {
    ...welcome,
    holds: [warm, running],
  });
});

test("a channel 47 hello decodes with and without the received cursor, and a 52 one keeps the suspended disk", () => {
  const hello = {
    type: "Hello",
    hostId: "hst_01",
    protocolVersion: 47,
    supervisorVersion: "1.0.0",
    signature: "c2lnbmF0dXJl",
    boxCapacity: 2,
    usage: {
      loadAverage: 0.5,
      memoryAvailableMib: 8192,
      diskBudgetMib: 0,
      diskHeldMib: 0,
      memoryBudgetMib: 0,
      memoryHeldMib: 0,
    },
    heldTurnIds: [],
    diskAvailableMib: 20480,
    diskFloorMib: 4096,
    resendFrom: 3,
  };
  assert.deepEqual(HostEnvelopeSchema.parse(hello), hello);
  assert.deepEqual(HostEnvelopeSchema.parse({ ...hello, received: 0 }), { ...hello, received: 0 });
  assert.deepEqual(HostEnvelopeSchema.parse({ ...hello, received: 12 }), { ...hello, received: 12 });
  const suspended = { ...hello, protocolVersion: 52, usage: { ...hello.usage, suspendedDiskMib: 4096 } };
  assert.deepEqual(HostEnvelopeSchema.parse(suspended), suspended);
});
