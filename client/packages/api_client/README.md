# api_client

Generated Dart client for the LifeOS Rust API (OpenAPI 3.1, Doc 07 §1.10).
**Never hand-edit `lib/`** — it is regenerated from the contract.

## Regenerate

```bash
# 1. Export the OpenAPI 3.1 document from the Rust handlers (utoipa).
cargo run -q -p lifeos_interface --bin export_openapi \
  > client/packages/api_client/openapi.json

# 2. Generate the Dart package body (requires a JDK).
JAVA_HOME=/opt/homebrew/opt/openjdk@21 \
  npx --yes @openapitools/openapi-generator-cli@2.20.0 generate \
  -i client/packages/api_client/openapi.json \
  -g dart \
  -o /tmp/lifeos-dart-client \
  --additional-properties=pubName=api_client,pubVersion=0.1.0

# 3. Replace lib/ with the generated sources (keep this README, pubspec and
#    analysis_options.yaml from the repo).
cp -R /tmp/lifeos-dart-client/lib/. client/packages/api_client/lib/
```

`openapi.json` is the contract artifact; CI Gate 4 compares it once the root
`openapi/lifeos.openapi.json` path is wired (follow-up).
