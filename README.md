# BetterBank Remote Forever

![BetterBank Remote Forever](docs/assets/wordmark.png)

**Author: Lividhatter · version 0.1.4 · interface 16001**

An offline, read-only bank browser for the **current character**, using the bank snapshot supplied by **Syndicator**. It is not remote bank access: you cannot move, withdraw, deposit, split, sell or use cached items. Cached information may be stale or incomplete; visit your bank with Syndicator enabled to update its snapshot.

BetterBags is optional: the addon can use its inspected appearance/settings contracts for owned Classic/Next presentation, with a standalone fallback when those contracts are unavailable. This is not a promise of compatibility with every BetterBags revision. A LibDataBroker/LibDBIcon minimap launcher supports ordinary minimap-button collection such as MBB; no MBB code is bundled. Open with `/betterbank`, `/bankinfo`, the minimap launcher, or the cyan `$` button immediately left of BetterBags’ bag-header controls. The shortcut opens this cached viewer; it does not enable remote bank actions.

Search highlighting uses a BetterBags-style dark overlay instead of fading the whole item cell. Only confirmed matches stay bright. Results that cannot be decided from the cached metadata are also dimmed while retaining their uncertainty warning; this does not invent unavailable tooltip data or promise the same result set as a live bank.

## Source checkout — recursive clone required

```sh
git clone --recurse-submodules https://github.com/lividhatter/betterbank-remote-forever.git
cd betterbank-remote-forever
# For an existing clone:
git submodule update --init --recursive
```

The `BankInfo/Libs/LibDataBroker-1.1` directory is an immutable Git submodule reference to the original publisher. Its source is downloaded **from upstream**, not copied into this repository's history. Its pinned commit is `1a63ede0248c11aa1ee415187c1f9c9489ce3e02`. Do not update the pin casually: both its Lua and README bytes are bound to the reviewed snapshot. A normal GitHub ZIP or non-recursive clone **does not include this required dependency** and is not an installable package.

For a local installation, initialize the submodule first and copy the resulting `BankInfo` directory (excluding Git control files) into `Interface/AddOns/BankInfo`; install Syndicator separately. Preserve the **BankInfo** folder name. BetterBags and MBB are optional and installed separately. No build scripts or automated installers are included.

## Scope and acceptance

This public source snapshot preserves the reviewed Lua/XML and library bytes. Only Title, Author and release Version metadata in the two product TOCs differ from the reviewed installed snapshot. Internal `BankInfo` names, `BankInfoDB`, interface `16001` and the Camelot TOC alias remain unchanged. Some in-game labels still say BetterBank; this is intentional source preservation.

The owner has confirmed that the current installed viewer opens, cached item browsing works, and the cyan `$` shortcut works on the Forever client. This is basic in-game acceptance, not an independent pixel comparison or proof of complete lifecycle/performance parity. Recursive-checkout/hash verification and offline regression tests remain separate evidence. Packaged releases require component-specific redistribution clearance; a submodule reference alone is not an embedding permission grant.

## Licensing and provenance

**Original project code and original branding assets are All Rights Reserved, copyright 2026 Lividhatter.** See [LICENSE](LICENSE). Third-party components retain their own terms; this notice does not replace or restrict permissions granted by their authors. See [third-party notices](docs/THIRD-PARTY-NOTICES.md) and [provenance](docs/PROVENANCE.md).

Syndicator implementation, Blizzard UI source/media/font assets, private fixtures, SavedVariables, user configuration, account inventories and historical development evidence are not included. Client asset paths in Lua are references, not bundled assets. The images in `docs/assets` are original project branding only.
