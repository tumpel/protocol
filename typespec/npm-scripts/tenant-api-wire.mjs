#!/usr/bin/env node
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { baselineRef, releasedSchemas, releaseTags } from "./channel-wire-baseline.mjs";
import { channelProtocolRange, channelWireShape, TENANT_API_WIRE, wireChanges } from "./channel-wire-shape.mjs";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const schemas = JSON.parse(readFileSync(join(root, "..", "build", "openapi", "openapi.json"), "utf8")).components
  .schemas;
const range = channelProtocolRange(schemas, TENANT_API_WIRE);

const fail = (message) => {
  console.error(`tenant-api-wire: ${message}`);
  process.exit(1);
};

const [tag] = releaseTags(root, baselineRef(root, fail), fail);
const before = channelWireShape(await releasedSchemas(tag), TENANT_API_WIRE);
if (range.version === before.channelProtocolVersion) {
  const changes = wireChanges(before, channelWireShape(schemas, TENANT_API_WIRE)).filter(
    (change) => !change.startsWith("added TenantApi.TenantRequest variant "),
  );
  if (changes.length > 0)
    fail(
      `the Tenant API changed while TenantApiVersion stays ${range.version} against release ${tag} (${changes.join(", ")}); a new operation is the only change that keeps the version, so raise TenantApiVersion and keep serving the previous version for one deploy`,
    );
}
