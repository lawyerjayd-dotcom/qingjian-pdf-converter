# Third-party components

- caj2pdf-rust 0.8.1: MIT source. Upstream https://github.com/rwv/caj2pdf-rust . Build revision pinned in `scripts/build.py`. The local C8 extension is distributed as a source patch, with upstream license in `patches/UPSTREAM-LICENSE`.
- CAJ font programs: separate copyrighted assets, not covered by the converter's MIT license. This repository and generated app artifacts exclude `caj2pdf-fonts-v1.bin`. Its original published notices are retained in `patches/FONT-NOTICES.txt`. Users who choose first-use download obtain the exact pinned npm package resource, subject to applicable third-party terms. Availability on npm is not a representation of permission to redistribute or relicense fonts.
- Node.js 22.21.1: runtime downloaded from https://nodejs.org with SHA-256 verification. The runtime's full LICENSE is included in each app bundle.
- fflate 0.8.2: MIT. fast-xml-parser 5.3.0: MIT. npm dependencies and transitives are locked in `package-lock.json`; notices remain in the packaged `node_modules`.
- App icon: generated for this project; no third-party brand mark is intended.
- Apple frameworks and Pages are provided by the operating system / user installation and are not redistributed by this project.

Source licensing does not replace the licenses of separate runtimes, fonts or user documents.
