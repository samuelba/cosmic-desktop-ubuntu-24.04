# COSMIC desktop for Ubuntu 24.04 (noble)

Builds the latest [COSMIC Epoch](https://github.com/pop-os/cosmic-epoch) release for Ubuntu 24.04 and publishes it to
[ppa:samuel-bachmann/cosmic-epoch](https://launchpad.net/~samuel-bachmann/+archive/ubuntu/cosmic-epoch).

## Install (users)

```bash
sudo add-apt-repository ppa:samuel-bachmann/cosmic-epoch
sudo apt install cosmic-desktop
```

Pick **COSMIC** on the login screen. The installer asks whether `gdm3` or `cosmic-greeter` should be the display
manager; either works.

## How it works

- Each component is the pop-os upstream repo at the commit pinned by the `cosmic-epoch` release tag
  (`components.tsv`), packaged with its own `debian/` directory: Pop!_OS 24.04 is noble-based.
- `extras.tsv` pins Pop packages that noble lacks: a newer `just` (justfiles need >= 1.42), `adw-gtk3`,
  `pop-fonts`, `pop-sound-theme` (from `pop-gtk-theme`), `cosmic-theme-bundles`, `appstream-data-pop`;
  plus the local `cosmic-desktop` metapackage (`packages/`).
- `scripts/noble-patch.sh` adapts each `debian/`:
  - Rust build-deps become `rustc-1.97`/`cargo-1.97` (noble-updates), with `/usr/lib/rust-1.97/bin` on `PATH`.
  - `just` build-dep becomes `just (>= 1.42)`, served by this PPA.
  - Vendoring keys on `vendor.tar` instead of `ischroot`, so Launchpad's offline builders never fetch crates.
  - The `pop-os` cargo feature (Pop system updater) is dropped.
  - Changelog entry `<version>+noble<N>` for `noble`.
  - `patches/<component>.sh`, when present, runs in the source tree for package-specific fixes
    (e.g. `cosmic-session` defaults the cursor to Adwaita, since Ubuntu has no Pop cursor theme;
    `cosmic-comp` applies unreleased upstream fixes from `patches/cosmic-comp/*.patch`;
    `cosmic-applets` makes the network applet read and save VPN passwords in the keyring).
- Source packages carry `vendor.tar` with all crates; binary builds run `cargo --frozen --offline`.

## Build

Requires Docker. Everything runs in the `cosmic-noble-builder` image (`docker/Dockerfile`).

```bash
docker build -t cosmic-noble-builder docker
scripts/gen-components.sh                 # components.tsv from the cosmic-epoch tag
scripts/build-all.sh                      # fetch, patch, source packages, offline test builds
scripts/build-all.sh cosmic-comp          # or a subset
cat work/logs/summary.txt
scripts/install-test.sh                   # apt install cosmic-desktop from work/repo in pristine ubuntu:24.04
```

Single steps: `fetch.sh`, `noble-patch.sh`, `build-source.sh` (needs network: vendors crates),
`test-build.sh` (fresh container, build-deps installed, then network disconnected; built debs go to the local
apt repo `work/repo` so later packages can build-depend on them).

## Upload

Signs with key `B0A649ABCFFBC8DE22AFD4B0FFEACF098909669F` through the host gpg-agent (passphrase prompt on the host).

```bash
scripts/upload.sh --dry-run just          # sign + dput --simulate
scripts/upload.sh just                    # upload just first: everything else build-depends on it
scripts/upload.sh cosmic-randr            # cosmic-osd build-depends on it
scripts/upload.sh <the rest>
```

## New COSMIC release

```bash
EPOCH_TAG=epoch-1.13.0 scripts/gen-components.sh
EPOCH_TAG=epoch-1.13.0 scripts/build-all.sh
EPOCH_TAG=epoch-1.13.0 scripts/upload.sh <components>
```

Rebuild of the same release (packaging fix): bump `NOBLE_REV` above the version in the PPA on
`build-all.sh` (or the single steps for one component) and `upload.sh`.
Keep `EPOCH_TAG` set for every step: it defaults to the release in `scripts/lib.sh`, so update that default too.
