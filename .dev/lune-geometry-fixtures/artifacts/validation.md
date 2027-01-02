# Run 1942 validation evidence

Commands run from the topic checkout with `$HOME/.nvm/versions/node/v24.14.1/bin:$HOME/.rokit/bin` first on PATH. Node reported `v24.14.1` and Lune reported `0.11.2`. No dependencies were installed.

| Command, in execution order | Exit | Observed output |
| --- | ---: | --- |
| `npm test` | 0 | No dependency violations across 46 modules and 97 dependencies. Lunit passed 11, failed 0, skipped 0. |
| `npm run build` | 0 | `Built project to grow-a-farm.rbxl` |
| `npm run test:place` | 0 | `PASS production entry points, Flamework and test isolation` |
| `lune run tools/build/test-place-audit.luau dist/grow-a-farm.rbxl dist/coa5-1942-contract "$(git rev-parse HEAD)"` | 0 | `PASS focused offline place audit contract` |
| `lune run tools/build/test-mixed-geometry.luau dist/grow-a-farm.rbxl dist/coa5-1942-mixed "$(git rev-parse HEAD)"` | 1 | Raw readback failed the authored CFrame equality assertion, before calling the validator. Component inspection measured about `7.75e-7` rotation quantization. |
| `lune run tools/build/test-mixed-geometry.luau dist/grow-a-farm.rbxl dist/coa5-1942-mixed-retry "$(git rev-parse HEAD)"` | 0 | Four fixture checks passed after accounting for serialization precision in the authored transform assertions. |

The final fixture printed:

```text
PASS one exact scenery mapping; two protected crops, prompts and colliders survive serialized apply
PASS assertion controls catch wrong report path, protected mesh and retargeted reference
PASS audit/apply normalized place and repeated apply reports agree
PASS transformed and truncated inputs exit 1, preserve the final, and allow a clean retry
```

The accepted reports counted one candidate and one accepted mapping. The transformed-copy rejection had `validation.input = passed` and `validation.eligibility = failed`, with reason `input already uses the replacement asset`. The 40-byte raw truncation had `validation.input = failed`, `validation.eligibility = not_run` and zero candidates. Both separate CLI calls exited 1, emitted fresh rejected reports bound to their respective input bytes, left publication at `not_run` and preserved the final byte-for-byte. The retry published a current success report.

The successful audit, repeat apply and recovery reports all recorded normalized SHA-256 `7fb33afe218b90486215118bc2e3fa0021f622d76aacca88d77542506a3e8f39`. The normalized place digest covers the complete reopened place serialized to pinned Lune XML. The repeated apply report comparison covers every field except encoding-dependent `after.sha256` and `after.bytes`; each apply checks those fields against its own final. This run also observed matching binary SHA-256 `8a0a52df4cd2b38a84d30e0f4e557137e91a544e3226f8dd9fa03d2cd0ccd949` and size (109,800 bytes). Audit and apply compare their proposed normalized place digest, with their distinct publication statuses checked separately.

Verbose logs and the transform diagnostic are under `dist/coa5-1942-validation/`. The contract and final mixed run retain their generated inputs and reports under `dist/coa5-1942-contract/` and `dist/coa5-1942-mixed-retry/`. These directories are ignored. No Studio, gameplay, asset access, rendering or budget-device checks were run.
