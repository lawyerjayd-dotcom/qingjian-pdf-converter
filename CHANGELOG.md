# Changelog

## 1.3.0
- Recover the complete UI source from the original development history and make it auditable.
- Bundle an architecture-matched Node runtime; remove machine-specific paths and runtime Python dependency.
- Preserve the C8 title-colon and regular book-title mark source patch against the pinned engine revision.
- Download third-party font compatibility resources only after user confirmation; verify package/resource checksums and cache locally.
- Keep app artifacts free of the proprietary font pack; preserve source/runtime notices.
- Test EPUB spine order, Chinese content, traversal protection and Unicode/symlink CLI invocation.
- Add arm64/x86_64 macOS CI builds and tag-triggered GitHub Releases.

Known limits: macOS 13+ only; Word needs Pages; no Developer ID signature/notarization; not all CAJ/C8 variants are supported. Complex EPUB pagination and font/text normalization may need document-specific review.
