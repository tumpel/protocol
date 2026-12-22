import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const REVIEWER = "tumpel-dev[bot]";
const VERDICT = /^Verdict: approved?$/;

export const verdict = (review) => (review.body ?? "").trim().split(/\r?\n/)[0];

export const approves = (review) => review.user.login === REVIEWER && VERDICT.test(verdict(review));

export const latestReview = (reviews, sha) =>
  reviews.filter((review) => review.commit_id === sha && review.user.login === REVIEWER).at(-1);

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { GITHUB_REPOSITORY: repository, PULL: pull } = process.env;
  const gh = (...args) => JSON.parse(execFileSync("gh", ["api", ...args], { encoding: "utf8" }));
  const mark = (sha, state, description, ...extra) =>
    gh(
      `repos/${repository}/statuses/${sha}`,
      "-f",
      `state=${state}`,
      "-f",
      "context=agent-review",
      "-f",
      `description=${description}`,
      ...extra,
    );
  const sha = gh(`repos/${repository}/pulls/${pull}`).head.sha;
  const review = latestReview(gh("--paginate", "--slurp", `repos/${repository}/pulls/${pull}/reviews`).flat(), sha);
  if (!review) {
    if (!gh(`repos/${repository}/commits/${sha}/statuses`).some((status) => status.context === "agent-review")) {
      mark(sha, "pending", "Waiting for agent review");
    }
  } else if (approves(review)) {
    mark(sha, "success", `Approved by ${REVIEWER}`, "-f", `target_url=${review.html_url}`);
  } else {
    mark(
      sha,
      "failure",
      verdict(review).slice(0, 140) || `Not approved by ${REVIEWER}`,
      "-f",
      `target_url=${review.html_url}`,
    );
  }
}
