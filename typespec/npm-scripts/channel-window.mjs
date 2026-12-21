import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const RANGE = /const ChannelProtocolOldest = (\d+);\nconst ChannelProtocolVersion = (\d+);/;

export const channelWindowPaths = (apiRoot) => ({ models: join(apiRoot, "lib", "models.tsp") });

const readRange = (paths) => {
  const matched = RANGE.exec(readFileSync(paths.models, "utf8"));
  if (matched === null)
    throw new Error(
      `${paths.models} has no ChannelProtocolOldest and ChannelProtocolVersion constants next to each other; restore them and run the script again`,
    );
  return { oldest: Number(matched[1]), version: Number(matched[2]) };
};

const writeRange = (paths, { oldest, version }) => {
  const models = readFileSync(paths.models, "utf8");
  writeFileSync(
    paths.models,
    models.replace(RANGE, `const ChannelProtocolOldest = ${oldest};\nconst ChannelProtocolVersion = ${version};`),
  );
};

export const raiseVersion = (paths) => {
  const range = readRange(paths);
  const raised = { ...range, version: range.version + 1 };
  writeRange(paths, raised);
  return raised;
};

export const raiseOldest = (paths) => {
  const range = readRange(paths);
  if (range.oldest >= range.version)
    throw new Error(
      `ChannelProtocolOldest already equals ChannelProtocolVersion (${range.version}), and the control plane must speak at least one version; raise the version with npm run channel:bump first`,
    );
  const raised = { ...range, oldest: range.oldest + 1 };
  writeRange(paths, raised);
  return raised;
};
