# Third-party notices

Original project code and branding are All Rights Reserved, copyright 2026 Lividhatter. The following notices apply independently to third-party material; the original-work notice does not replace or restrict their authors' permissions.

## BetterBags adaptations

Source: https://github.com/Cidan/BetterBags (reviewed 0.9.5 presentation contract, with compatibility updates for 0.9.7).

Owned passive adaptations include OfflineClassic, OfflineCompat, OfflineExotic, OfflineLayout, OfflineModel, OfflineMotion, OfflineNext, OfflineNextPrimitives, OfflineSearch, OfflineStyle, OfflineTransitions and OfflineUI. Upstream areas include Sonata paint/elements/decoration, classic frames and sections, Next panel/content/tabs/pixel/fill/frameart/ornaments/glass/controls/effects, render/flow, util/query, util/sort and window transitions. Inline notices are preserved. The complete original license is reproduced in [licenses/BetterBags-MIT.txt](licenses/BetterBags-MIT.txt); this covers substantial adapted portions, not an invented license for independent original code.

## CallbackHandler-1.0

Original publisher: https://www.wowace.com/projects/ace3

The bundled `BankInfo/Libs/CallbackHandler-1.0/LICENSE.txt` is retained verbatim. This is integrated addon use, not a standalone library distribution. Retain its copyright, conditions and disclaimer.

## LibStub

Original publisher: https://www.wowace.com/projects/libstub

`LibStub.lua` expressly dedicates LibStub to the public domain and credits Kaelten, Cladhaire, ckknight, Mikk, Ammo, Nevcairiel and joshborke. Its TOC public-domain declaration and existing bundled LICENSE file are both retained unchanged; neither is removed or rewritten.

## LibDBIcon-1.0

Original publisher: https://www.wowace.com/projects/libdbicon-1-0

The full applicable publisher notice at https://www.wowace.com/project/15552/license is Ace3 Style BSD, copyright (c) 2007 Ace3 Development Team. The complete notice is reproduced without changed wording in [licenses/LibDBIcon-Ace3-BSD.txt](licenses/LibDBIcon-Ace3-BSD.txt). The copied library Lua and XML are unmodified. This is integrated addon use, not a standalone library distribution. No GPL/LGPL/MIT license is guessed from unrelated copies or mirrors.

## LibDataBroker-1.1 — pinned upstream source and unmodified addon embedding

Original publisher: https://github.com/tekkub/libdatabroker-1-1

Pinned submodule commit: `1a63ede0248c11aa1ee415187c1f9c9489ce3e02`.

The parent repository contains only an HTTPS upstream reference and Git commit pointer, **not** copies of LibDataBroker Lua/README blobs. A recursive clone obtains those files directly from the publisher. Release archives include those exact unmodified files as an integrated addon library. The publisher's listing at https://www.curseforge.com/wow/addons/libdatabroker-1-1 labels the project All Rights Reserved but expressly recommends addon hard-embedding and a tools-used relationship. This release follows that specific guidance; it does not infer a general MIT/BSD/public-domain grant or permission for arbitrary standalone redistribution or modification. Publisher: Tekkub; preserve the upstream identity and pinned source above. Inclusion does not relicense their work.

## External interfaces and client resources

Syndicator is an external dependency accessed through its API/schema; its implementation is not copied. BetterBags is optional and not bundled in full. Blizzard texture/font identifiers in Lua refer to resources supplied by the client; no raw client UI source, media or font files are distributed. MBB is optional and not bundled.
