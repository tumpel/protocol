#!/usr/bin/env node
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import openapiTS, { astToString } from "openapi-typescript";
import { baselineRef, git, releasedSchemas, releaseTags } from "./channel-wire-baseline.mjs";
import { channelProtocolRange, channelWireLock, checkChannelWire, lockShape } from "./channel-wire-shape.mjs";

const RANGE = /const ChannelProtocolVersion = (\d+);/;

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const buildDir = join(root, "..", "build");
const lockDir = join(buildDir, "channel-wire");
const frozenDir = join(buildDir, "openapi", "frozen");
const schemas = JSON.parse(readFileSync(join(buildDir, "openapi", "openapi.json"), "utf8")).components.schemas;
const range = channelProtocolRange(schemas);
const currentLock = channelWireLock(schemas);

const fail = (message) => {
  console.error(`channel-wire: ${message}`);
  process.exit(1);
};

const releasedVersions = (tags) => {
  const versions = new Map();
  for (const tag of tags) {
    const matched = RANGE.exec(git(root, ["show", `${tag}:typespec/lib/models.tsp`]).stdout);
    if (matched !== null && !versions.has(Number(matched[1]))) versions.set(Number(matched[1]), tag);
  }
  return versions;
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
const released = lockShape(channelWireLock(await releasedSchemas(tags[0])));
const result = checkChannelWire(released, lockShape(currentLock));
if (!result.ok)
  fail(
    `the channel wire shape changed while ChannelProtocol.Version stays ${range.version} against release ${tags[0]} (${result.changes.join(", ")}); a host on the old shape would be accepted and misread. Every wire change but a new optional field needs npm run channel:bump, and before that bump ships the control plane must accept Hello for every version from ChannelProtocol.Oldest to Version and send a new message only to hosts whose version carries it`,
  );

mkdirSync(lockDir, { recursive: true });
mkdirSync(frozenDir, { recursive: true });
const versions = releasedVersions(tags);
for (let version = range.oldest; version < range.version; version++) {
  const tag = versions.get(version);
  if (tag === undefined)
    fail(
      `ChannelProtocol speaks ${range.oldest} to ${range.version} but no release reachable from ${base} speaks version ${version}, so its frozen types have no source; every version below Version must have shipped, so lower ChannelProtocol.Version to ${released.channelProtocolVersion + 1} and fold the changes into that one version`,
    );
  const lock = channelWireLock(await releasedSchemas(tag));
  writeLock(version, lock);
  await frozenTypes(version, lock);
}
writeLock(range.version, currentLock);
