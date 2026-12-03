#!/usr/bin/env node
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const build = join(dirname(fileURLToPath(import.meta.url)), "..", "..", "build");
const declared = JSON.parse(readFileSync(join(build, "openapi", "openapi.json"), "utf8")).components.schemas;
const closed = Object.fromEntries(
  Object.entries(declared)
    .filter(([, schema]) => schema.additionalProperties === false)
    .map(([name, schema]) => [name.slice(name.lastIndexOf(".") + 1), schema.minProperties ?? 0]),
);

const file = join(build, "schemas", "schemas.ts");
const blocks = readFileSync(file, "utf8").split(/(?=^const )/m);

const marked = blocks.map((block) => {
  const name = /^const (\w+)Schema = /.exec(block)?.[1];
  if (name === undefined || !(name in closed)) return block;
  const end = block.indexOf("\n});");
  if (!block.startsWith(`const ${name}Schema = z.object({`) || end === -1)
    throw new Error(`no generated z.object to close: ${name}Schema`);
  const least = closed[name];
  const refine =
    least === 0
      ? ""
      : `.refine((value) => Object.keys(value).length >= ${least}, { message: "name at least ${least} field to change" })`;
  return `const ${name}Schema = z.strictObject(${block.slice(`const ${name}Schema = z.object(`.length, end + 2)})${refine};${block.slice(end + 4)}`;
});

writeFileSync(file, marked.join(""));
