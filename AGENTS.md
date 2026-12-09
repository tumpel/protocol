# Agent rules

Always follow `rules/errors.md` and `rules/coding-standards.md`.

- When editing TypeSpec, follow `rules/typespec.md`.
- When adding or changing an operation or the host channel, follow `rules/api.md`.
- When writing TypeScript, follow `rules/typescript.md`.
- When writing Rust, follow `rules/rust.md`.
- When writing or changing a test, follow `rules/tests.md`.
- When committing or opening a pull request, follow `rules/commits-and-prs.md`.
- When writing text a user reads, docs, an issue or a PR body, follow `rules/writing.md`.

## Commands

- `npm install` installs dependencies. Install `just` too.
- Never run `cargo build`, `cargo test`, `cargo clippy` or `cargo check` locally, including through scripts. Push your branch, let CI run Rust checks in a release profile, and read the results on the pull request.
- The only allowed local Rust build is the release-mode `xtask` generator for `tumpel-api`. Run `just generate` (or `npm run generate`) to regenerate the TypeSpec output under `build/` and the Rust sources. Commit the generated Rust because Cargo git dependencies build from it and CI rejects stale sources.
- `npm run check` runs the TypeScript and repository checks. `npm run fix` formats.
- `npm test` runs the script tests.
- `just pack` (or `npm run pack`) builds the npm tarballs into `dist/`.
- Releases are mechanical; never bump the version in `Cargo.toml`, tag or publish by hand. A merge to `main` that changes a shipped file publishes a GitHub pre-release `vX.Y.Z-rc.N` and `tumpel-api` at that version on crates.io, versioned from the conventional commit types (breaking major, `feat` minor, `fix` and `perf` patch). Only the manual `promote` workflow ships a release candidate as the stable `vX.Y.Z`. A rerun releases the same version.
