# Darner White-Box (RTX 3060 6GB + 16 GB RAM + Ryzen 7 5800H Edition)

A white-box overhaul built on [larp](https://github.com/rafaelvitoadrian/larp) and
[VIctory](https://github.com/Marvisak/VIctory) that keeps 100% of `larp`'s 85 DXC-compiled
replacement HLSL shaders, visual fidelity, ray tracing, and cache compatibility while
optimizing VRAM management, RAM pressure, CPU thread scheduling, hot-path lookups, and
compiler codegen specifically for **6 GB VRAM / 16 GB RAM / 8C-16T laptops** (such as
NVIDIA RTX 3060 6GB Laptop + Ryzen 7 5800H).

**This repository contains no game files, code or assets.** You need your own
copy of the game. It is not affiliated with or endorsed by the game's
developer or publisher.

## Key Improvements Over Stock `larp`

- **Build & Codegen**: Full Fat LTO (`lto = "fat"`, `codegen-units = 1`), `target-cpu=x86-64-v3` (AVX2/FMA/BMI2), and MSVC `/arch:AVX2` for `D3D12MemAlloc.cpp`.
- **6 GB VRAM Protection (Zero WDDM Paging)**:
  - 512 MiB minimum VRAM headroom margin & 65% placement cap on `< 7.5 GiB` DXGI budget cards (`cardmem.rs`).
  - 32 MiB D3D12MA texture pool blocks instead of 64 MiB (`texheap.rs`), halving pool fragmentation slack.
  - `D3D12_RESIDENCY_PRIORITY_HIGH` on Render Target / Depth Stencil heaps (`d3d12ma/shim.cpp`).
  - 1,024 MiB BAR mapped-window cap (`LARP_WINDOWS_BAR_MB`) & 512 MiB card copy cap (`shadow.rs`).
  - Automatic small-card `stream_budget` scaling (~3,244 MB on RTX 3060 6GB with 100% FULL texture detail matching stock `larp`) when `--stream-budget` is unset (`pager.rs`) + 320 MiB RT position pool (`rt.rs`).
- **8C/16T CPU & 16 GB RAM Optimization**:
  - Discrete GPU DXGI adapter selection preferring RTX 3060 over hybrid laptop iGPUs (`host.rs`, `LARP_ADAPTER` override).
  - `THREAD_PRIORITY_ABOVE_NORMAL` on frame-critical threads (`larp-relay`, `larp-land`, `larp-textures`, `larp-frame-pacer`).
  - `THREAD_PRIORITY_BELOW_NORMAL` + RAM/core-aware caps on background workers: 4 DirectStorage workers (`LARP_DSTORAGE_WORKERS`), 5 pipeline compile workers (`LARP_PIPELINE_WORKERS`), 6 subrender recording workers (`LARP_SUBRENDER_WORKERS`).
  - 64 MiB DirectStorage cache RAM write queue & 32 GiB default disk cap on `<= 20 GiB` RAM systems (100% `FORMAT=1` compatible with existing `larp` caches!).
  - Proactive RAM shadow trimming (`1 s / 2.5 s / 5 s / 10 s`), lock-free atomic fast path in `card_dirty()` (`shadow.rs`), O(log N) stale-entry pruning in `finals::refresh()` (`finals.rs`), O(log N) merged write-watch interval lookups with 16x fewer `BTreeMap` inserts & zero per-call `Vec` alloc (`watch.rs`), and O(1) `HashMap` shadow merge in `relay_land()` (`host.rs`).
- **One-Click RTX 3060 Launcher**: `rtx3060-6gb.cmd` + pre-tuned `options.ini` (`1920x1080`, `60 FPS`, `stream_budget = default`, 100% full textures & shaders identical to `larp`).

## Credits

- **[VIctory](https://github.com/Marvisak/VIctory)** by Marvisak and its
  contributors is the base of everything here. Licensed GPL-3.0-or-later; so
  is this fork.
- **[larp](https://github.com/rafaelvitoadrian/larp)** provides the white-box
  engine hooks, 85 HLSL shader replacements, D3D12MA allocator, and packaging flow.
- **[XCL](https://github.com/ivall/xcl)** by ivall and its contributors
  (GPL-2.0-only) was used as a reference for how the same title behaves under
  another layer. Fixes inspired by it were written anew in VIctory's code.
- **[Darner](https://git.gtahub.st/TrustNo1/Darner)** by TrustNo1 and its
  contributors (GPL-3.0) is the source of the mouse and keyboard support:
  the bindings, the 1:1 look hook and the map and menu hooks were ported
  from its v2026.12.04.01 release.

## Building

Requirements: Windows 10/11 x64, Rust (pinned in `rust-toolchain.toml`), a
C++17 compiler, and `dxc` (the one `DXC` names, else the newest of the Windows
Kits, else `dxc` on the path).

```powershell
$env:RUSTFLAGS = "-C target-cpu=x86-64-v3"
cargo test --workspace -- --nocapture
cargo build --release -p larp
target\release\larp.exe run <game dir>\game_scarlett_master.exe --execute --console series-s --stream-budget 2600
```

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
