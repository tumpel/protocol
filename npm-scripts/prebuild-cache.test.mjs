import assert from "node:assert/strict";
import { test } from "node:test";
import {
  decode,
  PrebuildCustomizationSchema,
  PrebuildPreviewSchema,
  PrebuildSchema,
} from "../build/schemas/schemas.ts";

test("a keyed prebuild customization parses and keeps its patterns in order", () => {
  const customization = { cacheKey: { files: ["package-lock.json", "!docs/**", "packages/*/package.json"] } };
  assert.deepEqual(PrebuildCustomizationSchema.parse(customization), customization);
});

test("a prebuild customization without cacheKey or with an invalid pattern is refused", () => {
  const refusedAt = (customization) =>
    PrebuildCustomizationSchema.safeParse(customization).error?.issues.map((issue) => issue.path) ?? [];
  assert.deepEqual(refusedAt({}), [["cacheKey"]]);
  assert.deepEqual(refusedAt({ cacheKey: { files: [] } }), [["cacheKey", "files"]]);
  assert.deepEqual(refusedAt({ cacheKey: { files: ["package lock.json"] } }), [["cacheKey", "files", 0]]);
  assert.deepEqual(refusedAt({ cacheKey: { files: [""] } }), [["cacheKey", "files", 0]]);
  assert.deepEqual(refusedAt({ cacheKey: { files: ["Cargo.lock"], restoreKeys: [] } }), [["cacheKey"]]);
});

test("a prebuild reads back with or without its legacy persona, and a retired startedBy kind asks for an update", () => {
  const prebuild = {
    prebuildId: "prebuild-1",
    tenantId: "tenant-1",
    personaId: "persona-1",
    repository: "https://github.com/acme/app",
    headSha: "0123456789abcdef0123456789abcdef01234567",
    inputDigest: "a".repeat(64),
    guestImageDigest: "b".repeat(64),
    configSource: "RepositoryFile",
    status: { state: "Done", layerDigest: "c".repeat(64), layerSizeBytes: 1024, finishedAt: "2026-11-18T10:00:00Z" },
    startedBy: { kind: "Person", principalId: "principal-1" },
    startedAt: "2026-11-18T09:50:00Z",
    logUrl: "https://tumpel.example/v1/sessions/session-1/transcript",
    createdAt: 1,
    updatedAt: 2,
  };
  assert.deepEqual(PrebuildSchema.parse(prebuild), prebuild);
  const { headSha, ...fromCurrentService } = prebuild;
  assert.deepEqual(decode("PrebuildSchema", fromCurrentService), {
    success: true,
    data: fromCurrentService,
    unrecognised: [],
  });
  const { personaId, ...withoutPersona } = prebuild;
  assert.deepEqual(PrebuildSchema.parse(withoutPersona), withoutPersona);

  const retired = {
    ...prebuild,
    startedBy: { kind: "BaseImageRelease", releaseVersion: "1.2.3", supersededPrebuildId: "prebuild-0" },
  };
  assert.equal(PrebuildSchema.safeParse(retired).success, false);
  const decoded = decode("PrebuildSchema", retired);
  assert.equal(decoded.success, true);
  assert.deepEqual(decoded.unrecognised, ["BaseImageRelease"]);
});

test("a preview from a service that lists no key files reads back, and an empty list is refused", () => {
  const preview = {
    repository: "https://github.com/acme/app",
    configSource: "RepositoryFile",
    commands: [],
    containerEnv: {},
    inputDigest: "a".repeat(64),
    findings: [],
  };
  assert.deepEqual(PrebuildPreviewSchema.parse(preview), preview);
  assert.equal(PrebuildPreviewSchema.safeParse({ ...preview, keyFiles: [] }).success, false);
});
