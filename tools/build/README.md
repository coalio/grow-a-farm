# Offline place audit

Run from the repository root on Linux with the pinned Lune 0.11.2 and existing GNU coreutils. The standalone CLI accepts a raw binary Rojo place, a distinct final path, a JSON report path, a manifest, a catalog, and a caller-supplied source revision. Input files and output directories must exist. Both output paths must resolve inside this checkout’s ignored `dist/` directory. For example, after the existing build has compiled the project:

```sh
mkdir -p dist/raw dist/coa4
rojo build default.project.json -o dist/raw/grow-a-farm.rbxl
lune run tools/build/place-audit.luau audit dist/raw/grow-a-farm.rbxl dist/coa4/grow-a-farm.rbxl dist/coa4/audit.json tools/build/static-manifest.tsv tools/build/asset-catalog.tsv "$(git rev-parse HEAD)"
lune run tools/build/place-audit.luau apply dist/raw/grow-a-farm.rbxl dist/coa4/grow-a-farm.rbxl dist/coa4/apply.json tools/build/static-manifest.tsv tools/build/asset-catalog.tsv "$(git rev-parse HEAD)"
lune run tools/build/test-place-audit.luau dist/raw/grow-a-farm.rbxl dist/coa4-contract "$(git rev-parse HEAD)"
```

The test command takes a fresh evidence directory. Existing npm and release invocations still use the raw pipeline. Use a separate output directory while that pipeline also writes `dist/grow-a-farm.rbxl`.

Audit checks the proposed output in memory and writes a report. Apply serializes to a temporary file beside the final path, reads and reopens the temporary file, and renames it to the final path after validation. Both modes report `no_candidates` and explicit zero counts for the empty repository configuration. Apply still produces a separate place on that path.

Run with one writer per path and stable input files and directories for the duration of the invocation. Aliased output paths, output symlinks, and multiply linked existing outputs are refused. A failed validation preserves an existing final. An interruption can leave an adjacent temporary file. Use the raw input to rerun either mode. A substituted place already using its declared replacement asset is rejected as input.

The JSON and place are published by **separate renames**. Even when the JSON says publication passed, consumers must require the current apply command to exit 0, require a success result and validation statuses, and verify the SHA-256 of the final place against `after.sha256` before using it. For example, interruption after the report rename can leave a new report beside an older final. A rejected run can also record failure details beside a prior final. If any check fails, rerun using the raw input. Audit reports describe the in-memory candidate bytes.

## Version 1 inputs

The first line identifies the table and its version. Data rows use tabs as field separators, LF line endings, and a terminating newline. IDs contain lowercase ASCII letters, digits and hyphens, begin with a letter or digit, and have at most 64 characters. Asset references use `rbxassetid://` followed by a positive decimal ID without leading zeroes. Files and rows with duplicate source IDs, chunk IDs, or catalog IDs are invalid.

| File and header | Columns in order |
| --- | --- |
| `static-manifest.tsv` with `static-visual-manifest-v1` | Stable source ID, stable chunk ID, expected source mesh URI, replacement catalog ID |
| `asset-catalog.tsv` with `static-visual-catalog-v1` | Replacement catalog ID, expected replacement mesh URI, local binary model basename |

Catalog models live beside the catalog. Their basenames use lowercase letters, digits and hyphens with a `.rbxm` extension. The manifest must cover each opted-in instance exactly once. Add the `BatchableStatic` tag and the matching string attributes `StaticVisualSourceId` and `StaticVisualChunkId` to opt in. The tool rejects orphan declarations, ambiguous source paths, extra source metadata, and missing catalog IDs. It inspects a referenced catalog model before using its contents.

Version 1 permits one visual per chunk. A source must be an anchored, childless `MeshPart` under an unmarked Folder directly under Workspace. It must have interaction flags disabled, including touch, query, collision, audio collision and fluid forces. The asset model must contain one compatible `MeshPart` authored at the origin. Both leaves must satisfy the small static authoring contract, including a maximum of 64 studs on each axis, compatible size, texture, material and rendering settings, no unsupported serialized properties, and no skinned mesh or joint offsets. Serialized references to a source block substitution. Only `MeshContent` is copied from the checked model. The source instance retains its identity, name, hierarchy, placement and physical settings. Separate proxies retain their existing properties and metadata.

Opt-in is an author assertion that no runtime code, lookup by name, interaction or dynamic state depends on the candidate visual. The pass verifies compiled mounts and scripts, test isolation, Workspace streaming, and serialized structure. It compares the reopened place with the expected place and compares it again with the original after restoring the declared source mesh values in memory. This checks the paths, classes, scripts, transforms, tags, attributes, collision/query/proxy settings and streaming settings visible to pinned Lune. Runtime-created farm state is outside the serialized comparison.

## Report and acceptance

Report version 1 includes the supplied source revision, Lune and stage versions, raw SHA-256 and size, input table hashes, before/after instance and mesh/texture inventories, normalized serialized XML digests, candidate decisions and asset mappings, validation statuses, and candidate file size and SHA-256 where available. `candidates` is always an object keyed by string ordinals in sorted record order. `before.uniqueMeshAndTextureRefs` and `after.uniqueMeshAndTextureRefs` are always objects keyed by asset URI with value `true`. These objects are empty when their counts are zero. Run-level failures before candidate eligibility can have zero candidate records. Path and invocation failures can exit before a report is safe to write.

A catalog entry records the author's asset choice. The offline tool verifies references and serialization. Asset ownership, permission for the experience to load the asset, geometry and UV compatibility, and renderer, physics, streaming and budget-device acceptance require separate verification. The test model uses local synthetic asset IDs to demonstrate serialization. Offline instance counts and byte sizes provide no render timing or geometry measurements.

For repeated scenery, shared mesh and material references can preserve engine instancing and culling with less content maintenance than unique replacements. Version 1 keeps the instance and streaming topology unchanged. Larger grouping or geometry batching requires a separate authoring contract and engine/device evidence.
