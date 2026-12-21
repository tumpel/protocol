generate: generate-ts

generate-ts:
    rm -rf build/schemas build/openapi build/json-schema
    typespec/node_modules/.bin/tsp compile typespec
    node typespec/npm-scripts/whole-numbers.mjs
    node typespec/npm-scripts/enum-names.mjs
    node typespec/npm-scripts/collection-bounds.mjs
    node typespec/npm-scripts/closed-objects.mjs
    typespec/node_modules/.bin/openapi-typescript build/openapi/openapi.json -o build/openapi/paths.ts
    jq --slurpfile root package.json '{name, version: $root[0].version} + .' typespec/packages/schemas/package.json > build/schemas/package.json
    jq --slurpfile root package.json '{name, version: $root[0].version} + .' typespec/packages/openapi/package.json > build/openapi/package.json

wire-check: generate-ts
    #!/usr/bin/env bash
    set -euo pipefail
    tag=$(gh release list --repo tumpel/protocol --exclude-drafts --limit 1 --json tagName --jq '.[0].tagName')
    rm -rf .tmp/wire && mkdir -p .tmp/wire
    gh release download "$tag" --repo tumpel/protocol --pattern "tumpel-openapi-${tag#v}.tgz" --output - | tar -xzO package/openapi.json > .tmp/wire/released.json
    roots='.components.schemas as $all | [$all | keys[] | select(startswith($prefix))] as $names
      | $names - [$all[$names[]] | .. | objects | .["$ref"] // empty | ltrimstr("#/components/schemas/")]'
    view='def body($name): {content: {"application/json": {schema: {"$ref": "#/components/schemas/\($name)"}}}};
      def response($name): {responses: {"200": (body($name) + {description: ""})}};
      def operation($name): if $request == "*" then {requestBody: body($name)} + response($name)
        elif $name == $request then {requestBody: body($name), responses: {"204": {description: ""}}}
        else response($name) end;
      .components.schemas as $all
      | .paths = ($roots | map(select($all[.] != null) | {key: "/\(.)", value: {post: operation(.)}}) | from_entries)'
    base=$(git merge-base HEAD origin/main)
    for wire in Channel.ChannelProtocol.ChannelProtocolVersion.* TenantApi.TenantApiProtocol.TenantApiVersion.TenantRequest; do
      IFS=. read -r name scalar constant request <<<"$wire"
      [ "$request" = "*" ] || request="$name.$request"
      released=$(jq ".components.schemas.$scalar.maximum" .tmp/wire/released.json)
      current=$(jq ".components.schemas.$scalar.maximum" build/openapi/openapi.json)
      onmain=$(git grep -h -o -P "^const $constant = \K\d+" "$base" -- typespec/lib)
      if [ "$current" -gt "$released" ] && [ "$current" -gt "$onmain" ]; then
        echo "wire-check: $scalar went from $released to $current since $tag, so its breaking changes pass"
        continue
      fi
      wireroots=$(jq -n -c --arg prefix "$name." "[inputs | $roots] | add | unique" .tmp/wire/released.json build/openapi/openapi.json)
      for side in released:.tmp/wire/released.json revision:build/openapi/openapi.json; do
        jq --arg request "$request" --argjson roots "$wireroots" "$view" "${side#*:}" > ".tmp/wire/${side%%:*}-$name.json"
      done
      node_modules/.bin/oasdiff breaking --fail-on WARN ".tmp/wire/released-$name.json" ".tmp/wire/revision-$name.json" ||
        { echo "wire-check: a breaking $name change against $tag needs $constant raised above $onmain; when main already raised it, run again once its release is published" >&2; exit 1; }
    done

pack: generate-ts
    rm -rf dist
    mkdir -p dist
    node_modules/.bin/tsc -p tsconfig.json
    npm pack ./build/schemas ./build/openapi --pack-destination dist
    cd dist && for tarball in *.tgz; do sha256sum "$tarball" > "$tarball.sha256"; done
