# Agent rules

Always follow `rules/errors.md` and `rules/coding-standards.md`.

- When editing TypeSpec, follow `rules/typespec.md`.
- When adding or changing an operation or the host channel, follow `rules/api.md`.
- When writing TypeScript, follow `rules/typescript.md`.
- When writing or changing a test, follow `rules/tests.md`.
- When committing or opening a pull request, follow `rules/commits-and-prs.md`.
- When writing text a user reads, docs, an issue or a PR body, follow `rules/writing.md`.

## Commands

- `npm install` installs dependencies. Install `just` and `jq` too.
- Run `just generate` (or `npm run generate`) to regenerate the TypeSpec output under `build/`.
- `npm run check` compiles the TypeSpec and runs Biome. `npm run fix` formats.
- `npm run wire:check` runs oasdiff against the newest release and refuses a breaking host channel or Tenant API change without a raised protocol version.
- `just pack` (or `npm run pack`) builds the npm tarballs into `dist/`.
- Releases are mechanical; never bump the version in `package.json`, tag or publish by hand. A merge to `main` that changes a shipped file publishes a GitHub pre-release `vX.Y.Z-rc.N`, versioned from the conventional commit types (breaking major, `feat` minor, `fix` and `perf` patch). Only the manual `promote` workflow ships a release candidate as the stable `vX.Y.Z`. A rerun releases the same version.
