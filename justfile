generate: generate-ts generate-rust

generate-ts:
    rm -rf build/schemas build/openapi build/api build/json-schema
    typespec/node_modules/.bin/tsp compile typespec
    node typespec/npm-scripts/whole-numbers.mjs
    node typespec/npm-scripts/enum-names.mjs
    node typespec/npm-scripts/collection-bounds.mjs
    node typespec/npm-scripts/closed-objects.mjs
    node typespec/npm-scripts/channel-wire.mjs
    node typespec/npm-scripts/tenant-api-wire.mjs
    typespec/node_modules/.bin/openapi-typescript build/openapi/openapi.json -o build/openapi/paths.ts
    node typespec/npm-scripts/packages.mjs

generate-rust: generate-ts
    rm -rf crates/tumpel-api/generated
    cargo run --release --quiet -p xtask -- generate-api
    cp build/json-schema/TenantConfig.json build/json-schema/PrebuildCustomization.json crates/tumpel-api/generated/
    cargo fmt -p tumpel-api

pack: generate-ts
    rm -rf dist
    mkdir -p dist
    cp packages/api/*.ts build/api/
    node_modules/.bin/tsc -p tsconfig.json
    npm pack ./build/schemas ./build/openapi ./build/api --pack-destination dist
    cd dist && for tarball in *.tgz; do sha256sum "$tarball" > "$tarball.sha256"; done
