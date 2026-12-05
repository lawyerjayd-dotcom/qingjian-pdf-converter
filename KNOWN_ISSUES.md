# Known issues / 待处理问题

## Pages Word automation startup (observed 2026-12-05)

The portable build's Word conversion route was **not** successfully validated in this local smoke test. Pages could import the synthetic DOCX through its native Open dialog, but the app's AppleScript route timed out (`-1712`) or failed to observe an opened document (`-2700`). Activating Pages and coercing the POSIX path to an alias did not establish a successful fix; those unverified changes were not shipped.

An AI working on this next should reproduce with a generated, non-private DOCX and inspect Pages cold-start/template-dialog behavior, AppleEvents permissions, document identity matching and bounded process timeouts. Verify actual exported PDF text/pages before claiming the Word route passes. Do not close a user's existing documents. No private sample document is included.

Word currently requires Pages. A user may try opening the file in Pages first, but that workaround was not verified end to end in this run. The existing original local app was left untouched.

## Other limits

- C8 support covers known subsets, not every encoding. Keep unsupported records explicit.
- EPUB pagination is chapter-based; complex images/tables may require further handling. Some PDF text may use Unicode compatibility glyphs, requiring normalization during extraction comparisons.
- Current installers are for macOS 13+ only. Windows/Linux host UI and Word backend are not implemented.
- Installer signing is ad-hoc; Developer ID signing and notarization are not configured.
- CAJ font compatibility resources are separate third-party assets; source MIT licensing does not grant font redistribution rights.
