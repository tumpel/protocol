# tumpel protocol

The TypeSpec for the tumpel API, the supervisor API between a host and the control plane, the internal contracts, and the release manifests. Every client, schema and type that speaks to tumpel is generated from it.

## Artifacts

Each stable release `vX.Y.Z` publishes four artifacts at the same version:

- `@tumpel/schemas`: zod schemas, as an npm tarball on the GitHub release.
- `@tumpel/openapi`: `openapi.json` and the `paths` types for the public API, as an npm tarball on the GitHub release.
- `@tumpel/supervisor-api`: `openapi.json` and the `paths` types for the supervisor API, as an npm tarball on the GitHub release.
- `@tumpel/internal`: zod schemas and types for Tumpel's internal contracts, as an npm tarball on the GitHub release.

Pin each exactly.

```json
"@tumpel/schemas": "https://github.com/tumpel/protocol/releases/download/v0.1.0/tumpel-schemas-0.1.0.tgz"
```

## Releases

Only a change to the TypeSpec makes a new version. Docs, tests and CI never do. The conventional commits that changed those files since the latest stable tag pick the next version: a breaking change bumps major, `feat` bumps minor, and `fix` or `perf` bumps patch. Other types ride along with the next release.

- Release candidate: a push to `main` with such a change publishes the GitHub pre-release `vX.Y.Z-rc.N` with the four npm tarballs, where `N` counts the commits since the latest stable tag. A consumer pins a release candidate's tarball to try it.
- Stable release: a person runs the `promote` workflow and names one release candidate. It tags that commit `vX.Y.Z` and publishes the GitHub release as Latest. To ship several changes together, merge them and promote the last release candidate.

A failed run is rerun as it is and releases the same version: the stable tag is pushed first, a rerun finishes a draft release, and a published release is never overwritten.

## The wire check

`npm run wire:check` downloads `openapi.json` from the newest published release and runs [oasdiff](https://github.com/oasdiff/oasdiff) over the host contracts and the Tenant API. It refuses a breaking change unless `ChannelProtocolVersion` or `TenantApiVersion` went up since that release. A new optional field, a new operation and a description edit pass. CI runs it on every pull request; it needs `gh` signed in.

## Development

Install [just](https://github.com/casey/just) and [jq](https://jqlang.org). Compile the TypeSpec, run Biome and check the wire locally.

```sh
npm install
npm run check
npm run wire:check
```

## Licence

Apache-2.0. See `LICENSE` and `NOTICE`.
