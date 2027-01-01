# NothingOS 2.0.x Port for Nokia 6.1 (`PL2`)

CI-driven ROM porting repository for **Nokia 6.1 (`PL2` / `PL2_sprout`, SDM630/SDM660, Kernel 4.19 `Arrow-419`, A/B)** running **NothingOS 2.0.x (Android 13 / SDK 33)** over a **PixelExperience 13** vendor/boot base.

## Base Components
- **`boot.img` & `vendor.img` & `system.zip`**: Hosted on the [`base` release](https://github.com/Nokia-Playground/nos.port.plate.two/releases/tag/base) (`base-assets.sha256` verified in CI)
- **`PrebuiltGmsCoreSc.apk`**: Hosted on the [`gmscore-base` release](https://github.com/Nokia-Playground/nos.port.plate.two/releases/tag/gmscore-base)
- **Prebuilt Kernel `boot.img`**: Downloaded in CI from `BOOT_IMG_URL` in [`.github/workflows/build.yml`](.github/workflows/build.yml) (`arrow-419-pl2-run24/arrow_boot_24.img`, `os_patch_level=2024-01`)

## Repository Layout
- `device/pl2/config.json` — Partition budgets (`system`: 3.00 GiB, `vendor`: 1.00 GiB, `boot`: 40 MiB)
- `device/pl2/system.prop`, `vendor.prop` — Device properties merged into `build.prop`
- `device/pl2/init/`, `sepolicy/`, `overlays/` — Device-specific `.rc` scripts, `.cil` SELinux rules, and overlays
- `patches/system/`, `patches/vendor/` — Declarative file overlays + `delete.txt` removal lists
- `scripts/build_port.py` — Unpack, patch, verify (`e2fsck`), and repack pipeline
- `.github/workflows/build.yml` — Automated CI build and GitHub Release publishing

## Triggering a CI Build
1. Commit and push changes to `patches/` or `device/pl2/`.
2. Run **Actions → Build NothingOS PL2 Port → Run workflow** (or push a `v*` tag).
3. CI outputs `NothingOS-2.0.x-PL2-<version>-fastboot.zip` + `.sha256` on the GitHub Releases page.
