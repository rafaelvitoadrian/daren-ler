//! Compiles D3D12 Memory Allocator and the layer's two C functions over it (`d3d12ma/`), for
//! `src/texheap.rs`. Only a Windows target has D3D12.

fn main() {
    println!("cargo:rerun-if-changed=d3d12ma");
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("windows") {
        return;
    }
    let mut build = cc::Build::new();
    build
        .cpp(true)
        .std("c++17")
        .include("d3d12ma")
        .file("d3d12ma/D3D12MemAlloc.cpp")
        .file("d3d12ma/shim.cpp")
        .warnings(false);
    let target_env = std::env::var("CARGO_CFG_TARGET_ENV").unwrap_or_default();
    if target_env == "msvc" && std::env::var("OPT_LEVEL").as_deref() != Ok("0") {
        build.flag("/arch:AVX2");
    } else if target_env == "gnu" {
        // Older MinGW d3d12.h lacks these three Windows 10 SDK heap flag constants
        // referenced by D3D12MemAlloc.cpp's JSON stats dumper.
        build
            .define("D3D12_HEAP_FLAG_HARDWARE_PROTECTED", "D3D12_HEAP_FLAGS(256)")
            .define("D3D12_HEAP_FLAG_ALLOW_WRITE_WATCH", "D3D12_HEAP_FLAGS(512)")
            .define("D3D12_HEAP_FLAG_ALLOW_SHADER_ATOMICS", "D3D12_HEAP_FLAGS(1024)");
    }
    build.compile("larp_d3d12ma");
    if target_env == "gnu" {
        println!("cargo:rustc-link-lib=uuid");
    }
}
