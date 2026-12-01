//! An amplification stage in front of the title's mesh pipelines, which launches an indirect
//! execution of one record itself (`VICTORY_MESH_AMPLIFY=1`; off by default): no clamp pass
//! ahead of the draw.
//!
//! Ported from ProjectLeonida/mandy (`d87ada391`, GPL-3.0). Loads the `as_6_6` DXIL compiled
//! from `amplify.hlsl` via `VICTORY_MESH_AMPLIFY_DXIL`, or from `amplify.cso` beside `victory.exe`.

use std::path::PathBuf;
use std::sync::OnceLock;

/// The register space of the stage's root view (`t0`): one no translated shader uses.
pub(crate) const SPACE: u32 = 2;

/// The switch set (to `1` or any value other than `0`).
pub(crate) fn asked() -> bool {
    static ON: OnceLock<bool> = OnceLock::new();
    *ON.get_or_init(|| std::env::var_os("VICTORY_MESH_AMPLIFY").is_some_and(|v| v != "0"))
}

/// The stage's DXIL bytecode when `VICTORY_MESH_AMPLIFY` is enabled.
/// Reads `VICTORY_MESH_AMPLIFY_DXIL` if set, otherwise `amplify.cso` beside the executable.
pub(crate) fn dxil() -> Option<&'static [u8]> {
    static CODE: OnceLock<Option<Vec<u8>>> = OnceLock::new();
    CODE.get_or_init(|| {
        if !asked() {
            return None;
        }
        let path = std::env::var_os("VICTORY_MESH_AMPLIFY_DXIL")
            .map(PathBuf::from)
            .or_else(|| std::env::current_exe().ok().and_then(|p| p.parent().map(|d| d.join("amplify.cso"))));
        let Some(path) = path else {
            tracing::warn!("VICTORY_MESH_AMPLIFY set but no amplification DXIL path could be resolved");
            return None;
        };
        match std::fs::read(&path) {
            Ok(code) => {
                tracing::info!(
                    path = %path.display(),
                    bytes = code.len(),
                    "mesh pipelines get the amplification stage (VICTORY_MESH_AMPLIFY=1)"
                );
                Some(code)
            }
            Err(e) => {
                tracing::warn!(
                    path = %path.display(),
                    error = %e,
                    "amplification stage DXIL could not be read; falling back to clamp passes"
                );
                None
            }
        }
    })
    .as_deref()
}

/// Whether an indirect mesh execution goes through the stage now.
pub(crate) fn now() -> bool {
    if dxil().is_none() {
        return false;
    }
    #[cfg(any(feature = "diagnostics", feature = "ab"))]
    if let Some(on) = crate::ab::pick("VICTORY_MESH_AMPLIFY") {
        return on;
    }
    true
}

/// Executions launched through the stage since the last frame line.
pub(crate) static RUNS: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);
/// Waits recorded for them where a batch would have opened.
pub(crate) static WAITS: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);

/// For the frame line: the executions through the stage and the waits for them, per frame.
pub(crate) fn line(frames: f64) {
    use std::sync::atomic::Ordering::Relaxed;
    let (runs, waits) = (RUNS.swap(0, Relaxed), WAITS.swap(0, Relaxed));
    if runs > 0 {
        tracing::info!(
            "mesh executions launched by the amplification stage (VICTORY_MESH_AMPLIFY) per frame: {:.0}, with {:.0} waits for earlier writes ahead of them",
            runs as f64 / frames,
            waits as f64 / frames
        );
    }
}
