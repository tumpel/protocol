import { spawnSync } from "node:child_process";

const RELEASES = "https://github.com/tumpel/protocol/releases/download";

export const git = (cwd, args) => {
  const { status, stdout, stderr } = spawnSync("git", args, { cwd, encoding: "utf8" });
  return { ok: status === 0, stdout, stderr: stderr.trim() };
};

export const baselineRef = (root, fail) => {
  if (!git(root, ["rev-parse", "--verify", "--quiet", "origin/main"]).ok) {
    const fetched = git(root, ["fetch", "--no-tags", "--depth=1", "origin", "main"]);
    if (!fetched.ok)
      fail(
        `origin/main is not in this checkout and fetching it failed (${fetched.stderr}); the wire shape needs it as the baseline, so add a remote named origin that holds main and run the check again`,
      );
    if (!git(root, ["update-ref", "refs/remotes/origin/main", "FETCH_HEAD"]).ok)
      fail("fetched origin main but could not point origin/main at it; run git fetch origin main and try again");
  }
  const base = git(root, ["merge-base", "HEAD", "origin/main"]);
  if (base.ok) return base.stdout.trim();
  return fail(
    `HEAD and origin/main share no commit (${base.stderr}), so there is no baseline for the wire shape; fetch the full history with its tags, rebase onto origin/main and run the check again`,
  );
};

export const releaseTags = (root, ref, fail) => {
  const tags = git(root, ["tag", "--merged", ref, "--sort=-creatordate", "--list", "v[0-9]*"]);
  const list = tags.stdout.split("\n").filter((tag) => tag !== "");
  if (!tags.ok || list.length === 0)
    fail(
      `no release tag is reachable from ${ref} (${tags.stderr}); the wire shape is checked against the released schema, so fetch the full history with its tags and run the check again`,
    );
  return list;
};

export const releasedSchemas = async (tag) => {
  const url = `${RELEASES}/${tag}/tumpel-openapi-${tag.slice(1)}.tgz`;
  const response = await fetch(url);
  if (response.status === 404) return undefined;
  if (!response.ok) throw new Error(`wire: downloading ${url} answered ${response.status}`);
  const { status, stdout, stderr } = spawnSync("tar", ["-xzO", "package/openapi.json"], {
    input: Buffer.from(await response.arrayBuffer()),
    maxBuffer: Number.POSITIVE_INFINITY,
    encoding: "utf8",
  });
  if (status !== 0) throw new Error(`wire: reading openapi.json from ${url} failed (${stderr.trim()})`);
  return JSON.parse(stdout).components.schemas;
};
