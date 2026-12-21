#!/usr/bin/env node
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import openapiTS, { astToString } from "openapi-typescript";
import { baselineRef, git, releasedSchemas, releaseTags } from "./channel-wire-baseline.mjs";
import {
  channelProtocolRange,
  channelWireLock,
  channelWireShape,
  checkChannelWire,
  lockShape,
  TENANT_API_WIRE,
  wireChanges,
} from "./channel-wire-shape.mjs";

const RANGE = /const ChannelProtocolVersion = (\d+);/;

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const buildDir = join(root, "..", "build");
const lockDir = join(buildDir, "channel-wire");
const frozenDir = join(buildDir, "openapi", "frozen");
const schemas = JSON.parse(readFileSync(join(buildDir, "openapi", "openapi.json"), "utf8")).components.schemas;
const range = channelProtocolRange(schemas);
const currentLock = channelWireLock(schemas);
const current = lockShape(currentLock);

const fail = (message) => {
  console.error(`channel-wire: ${message}`);
  process.exit(1);
};

const versionAt = (ref) => {
  const matched = RANGE.exec(git(root, ["show", `${ref}:typespec/lib/models.tsp`]).stdout);
  return matched === null ? undefined : Number(matched[1]);
};

const published = async (tags) => {
  for (const tag of tags) {
    const released = await releasedSchemas(tag);
    if (released !== undefined) return { tag, schemas: released };
  }
  return undefined;
};

const frozenTypes = async (version, lock) => {
  const document = {
    openapi: "3.0.0",
    info: { title: `Tumpel channel protocol ${version}`, version: String(version) },
    paths: {},
    components: { schemas: lock.schemas },
  };
  writeFileSync(join(frozenDir, `v${version}.ts`), astToString(await openapiTS(document)));
};

const writeLock = (version, lock) =>
  writeFileSync(join(lockDir, `v${version}.json`), `${JSON.stringify(lock, null, 2)}\n`);

const base = baselineRef(root, fail);
const tags = releaseTags(root, base, fail);
const release = await published(tags);
if (release === undefined)
  fail(`no release reachable from ${base} publishes its schema, so there is no baseline for the wire shape`);
const released = channelWireShape(release.schemas);
const onMain = base === git(root, ["rev-parse", "HEAD"]).stdout.trim();
const mainVersion = versionAt(base);
if (!onMain && mainVersion > released.channelProtocolVersion && wireChanges(released, current).length > 0)
  fail(
    `main already speaks ChannelProtocol ${mainVersion} but the newest published release ${release.tag} speaks ${released.channelProtocolVersion}, so this change has no released baseline; run the check again once the release of main is published`,
  );
const result = checkChannelWire(released, current);
if (!result.ok)
  fail(
    `the channel wire shape changed while ChannelProtocol.Version stays ${range.version} against release ${release.tag} (${result.changes.join(", ")}); a host on the old shape would be accepted and misread. Every wire change but a new optional field needs npm run channel:bump, and before that bump ships the control plane must accept Hello for every version from ChannelProtocol.Oldest to Version and send a new message only to hosts whose version carries it`,
  );

const tenantVersion = channelProtocolRange(schemas, TENANT_API_WIRE).version;
const tenantBefore = channelWireShape(release.schemas, TENANT_API_WIRE);
if (tenantVersion === tenantBefore.channelProtocolVersion) {
  const changes = wireChanges(tenantBefore, channelWireShape(schemas, TENANT_API_WIRE)).filter(
    (change) => !change.startsWith("added TenantApi.TenantRequest variant "),
  );
  if (changes.length > 0)
    fail(
      `the Tenant API changed while TenantApiVersion stays ${tenantVersion} against release ${release.tag} (${changes.join(", ")}); a new operation is the only change that keeps the version, so raise TenantApiVersion and keep serving the previous version for one deploy`,
    );
}

mkdirSync(lockDir, { recursive: true });
mkdirSync(frozenDir, { recursive: true });
const spoken = new Map(tags.map((tag) => [tag, versionAt(tag)]));
for (let version = range.oldest; version < range.version; version++) {
  const candidates = tags.filter((tag) => spoken.get(tag) === version);
  const found = candidates.includes(release.tag) ? release : await published(candidates);
  if (found === undefined)
    fail(
      `ChannelProtocol speaks ${range.oldest} to ${range.version} but no published release reachable from ${base} speaks version ${version}, so its frozen types have no source; every version below Version must have shipped, so lower ChannelProtocol.Version to ${released.channelProtocolVersion + 1} and fold the changes into that one version`,
    );
  const lock = channelWireLock(found.schemas);
  writeLock(version, lock);
  await frozenTypes(version, lock);
}
writeLock(range.version, currentLock);
