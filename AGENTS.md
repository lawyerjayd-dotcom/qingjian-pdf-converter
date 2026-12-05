# AI development handoff

## Product and scope
- Product name: 轻简pdf转换器 (LightPDF). Local macOS Word/EPUB/CAJ-to-PDF app.
- Preserve user inputs. Never upload documents or claim universal CAJ support.
- Keep build intermediates in temporary/cache directories; deliver only usable artifacts.

## Architecture
- `Sources/main.swift`: AppKit UI, Pages automation, WebKit/PDFKit pagination, output validation.
- `Resources/caj.mjs`: strict CAJ adapter; rejects omitted pages or substituted glyphs.
- `Resources/epub.mjs`: bounded ZIP extraction, XML spine order, traversal protection.
- `Resources/prepare-fonts.mjs`: opt-in, checksum-verified third-party resource download.
- `patches/c8-compatibility.patch`: MIT-only local extension against pinned upstream commit.
- `scripts/build.py`: reproducible macOS arm64/x86_64 bundle builder, bundled Node runtime.
- `.github/workflows/build.yml`: Node tests, native C8 tests, architecture-specific app artifacts.

## Known blockers
Read `KNOWN_ISSUES.md` before promising Word conversion. The local Pages automation smoke test did not pass; unverified startup patches were reverted.

## Required checks
1. `npm ci --ignore-scripts --no-audit --no-fund && npm test`.
2. `python3 scripts/build.py --arch arm64 --test-engine` on a Mac with the documented toolchain.
3. For Swift or pagination changes, run an authorized synthetic Word/EPUB sample through the actual bundle and check output pages/text. Never overwrite existing results. Set `LIGHTPDF_OUTPUT_DIR` to a temporary directory for smoke tests.
4. For decoding changes, do not bypass unknown records or drop glyphs/pages. Retain rejection boundaries and meaningful regression tests. Validate authorized real samples separately; distinguish skipped tests from passes.
5. Never change the fixed engine revision without reviewing its license, font notices and API compatibility. Keep upstream copyright notices.
6. Never commit `node_modules`, fonts, WASM binaries, user files, secret tokens, local conversation logs, or absolute personal paths.
7. Public app artifacts must exclude proprietary font packs. First-use download is explicit; retain integrity checks and explain applicable third-party terms.

## Porting
The Swift UI and Pages Word route are macOS-only. Windows/Linux require a new host UI, Office conversion backend and packaging. Do not advertise those targets based solely on portable Node/WASM code.

## Release honesty
Artifacts are ad-hoc signed, not Developer-ID signed or notarized. Do not describe a local build as a passing GitHub workflow until remote checks are observed. The recovered UI source was restored from this app's original development history; deployment adjustments are tracked in this repository.
