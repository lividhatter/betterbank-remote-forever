# Source provenance

The product source is the reviewed installed BankInfo snapshot, published as release 0.1.3. Original code and original branding are published with the owner's authorization under All Rights Reserved, copyright 2026 Lividhatter. Third-party notices apply independently to their respective portions.

The 31-file runtime snapshot is preserved after recursively obtaining LibDataBroker from its publisher. The only product-source differences are Title (`BetterBank` → `BetterBank Remote Forever`) Author (`Livid` → `Lividhatter`) and release Version (`0.1.2` → `0.1.3`) in `BankInfo.toc` and `BankInfo_Camelot.toc`. All Lua/XML and remaining runtime bytes are unchanged. No prior development history or private test/configuration evidence is included.

## Upstream reference

`BankInfo/Libs/LibDataBroker-1.1` points to the official HTTPS repository `https://github.com/tekkub/libdatabroker-1-1.git`, pinned at `1a63ede0248c11aa1ee415187c1f9c9489ce3e02`. Both upstream files exactly match the reviewed expected sizes and SHA-256 values:

| File | Bytes | SHA-256 |
|---|---:|---|
| LibDataBroker-1.1.lua | 3139 | `f3d4758f2060215492c9764b1d7dc2a336826d4cd253cd54ff9ff7c6d78f04e2` |
| README.textile | 1037 | `1824b7091f7535e822d3fc0138013e0370eb894efcf7cc2ef1babb81f7997fcf` |

The parent Git history stores no copies of those blobs. Automatic GitHub ZIP downloads omit the dependency; use a recursive clone. Separately built release archives materialize these exact unmodified files under the publisher's express addon hard-embedding guidance and retain the corresponding attribution/relationship. Full third-party notices accompany the integrated addon.

## Copied dependencies and adaptations

- CallbackHandler: retained bundled Ace3 notice.
- LibStub: retained inline public-domain dedication, TOC declaration and bundled notice.
- LibDBIcon: retained exact reviewed Lua/XML, with the complete publisher Ace3 Style BSD notice reproduced in `licenses/LibDBIcon-Ace3-BSD.txt`. The full notice was verified against the publisher's project-specific license page, not merely a license label or third-party mirror. No submodule is needed for this dependency because the applicable notice has been resolved.
- BetterBags: passive adaptations retain inline notices and the complete original MIT license in `licenses/BetterBags-MIT.txt`. No full BetterBags tree, Syndicator implementation, Blizzard source/media/fonts or private fixture data is bundled.
- `assets/`: original project logo/wordmark SVG/PNG assets only. No rendering tools or external asset bundles are included.

See `THIRD-PARTY-NOTICES.md` for component scope and original publisher references. The owner confirmed cached browsing and the cyan `$` shortcut for the installed source; source/hash verification is separate evidence and does not establish complete pixel/lifecycle/performance parity.
