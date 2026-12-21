generate: generate-ts

generate-ts:
    rm -rf build/schemas build/openapi build/api build/json-schema
    typespec/node_modules/.bin/tsp compile typespec
    node typespec/npm-scripts/whole-numbers.mjs
    node typespec/npm-scripts/enum-names.mjs
    node typespec/npm-scripts/collection-bounds.mjs
    node typespec/npm-scripts/closed-objects.mjs
    typespec/node_modules/.bin/openapi-typescript build/openapi/openapi.json -o build/openapi/paths.ts
    node typespec/npm-scripts/packages.mjs

wire-check: generate-ts
    #!/usr/bin/env bash
    set -euo pipefail
    tag=$(gh release list --repo tumpel/protocol --exclude-drafts --limit 1 --json tagName --jq '.[0].tagName')
    rm -rf .tmp/wire && mkdir -p .tmp/wire
    gh release download "$tag" --repo tumpel/protocol --pattern "tumpel-openapi-${tag#v}.tgz" --output - | tar -xzO package/openapi.json > .tmp/wire/released.json
    view='def body($name): {content: {"application/json": {schema: {"$ref": "#/components/schemas/\($name)"}}}};
      .components.schemas as $all
      | [$all | keys[] | select(startswith($prefix))] as $names
      | [$all[$names[]] | .. | objects | .["$ref"] // empty | ltrimstr("#/components/schemas/")] as $used
      | .paths = ([$names[] | select(IN($used[]) | not)] | map({key: "/\(.)", value: {post: (if . == $request
          then {requestBody: body(.), responses: {"204": {description: ""}}}
          else {responses: {"200": (body(.) + {description: ""})}} end)}}) | from_entries)'
    for wire in Channel.ChannelProtocol.HostEnvelope TenantApi.TenantApiProtocol.TenantRequest; do
      IFS=. read -r name scalar request <<<"$wire"
      released=$(jq ".components.schemas.$scalar.maximum" .tmp/wire/released.json)
      current=$(jq ".components.schemas.$scalar.maximum" build/openapi/openapi.json)
      if [ "$current" -gt "$released" ]; then
        echo "wire-check: $scalar went from $released to $current since $tag, so its breaking changes pass"
        continue
      fi
      for side in released:.tmp/wire/released.json revision:build/openapi/openapi.json; do
        jq --arg prefix "$name." --arg request "$name.$request" "$view" "${side#*:}" > ".tmp/wire/${side%%:*}-$name.json"
      done
      node_modules/.bin/oasdiff breaking --fail-on ERR ".tmp/wire/released-$name.json" ".tmp/wire/revision-$name.json" ||
        { echo "wire-check: a breaking $name change against $tag needs a raised $scalar maximum" >&2; exit 1; }
    done

pack: generate-ts
    rm -rf dist
    mkdir -p dist
    cp packages/api/*.ts build/api/
    node_modules/.bin/tsc -p tsconfig.json
    npm pack ./build/schemas ./build/openapi ./build/api --pack-destination dist
    cd dist && for tarball in *.tgz; do sha256sum "$tarball" > "$tarball.sha256"; done
