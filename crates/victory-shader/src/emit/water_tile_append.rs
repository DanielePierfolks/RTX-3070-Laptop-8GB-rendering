//! Lower the wave-wide allocation of two transmission tile lists on wave32.

use std::ops::Range;

use crate::native::{HwStage, NativeProgram};
use crate::ShaderError;

pub(super) const CONTAINER_ID: [u8; 16] = [
    0xf5, 0xd1, 0x0c, 0xde, 0x74, 0x33, 0x37, 0x82, 0xf3, 0x0f, 0x9b, 0xb5, 0x56, 0xc0, 0x73, 0xd4,
];
const PROGRAM_ID: u64 = 0x377a_8d97_4fb8_631f;
const PROGRAM_BYTES: usize = 2112;

pub(super) fn rewrite(native: &mut NativeProgram) -> Result<(), ShaderError> {
    if native.stage != HwStage::Cs || !native.wave64 || native.code.len() != PROGRAM_BYTES {
        return Err(ShaderError::Malformed("unexpected transmission tile program"));
    }
    let code = &mut native.code;
    let fingerprint = code.iter().fold(0xcbf2_9ce4_8422_2325_u64, |hash, &byte| {
        (hash ^ u64::from(byte)).wrapping_mul(0x0100_0000_01b3)
    });
    if fingerprint != PROGRAM_ID {
        return Err(ShaderError::Malformed("unexpected transmission tile program body"));
    }

    // The incoming EXEC masks already select the two disjoint classes. Keep
    // those masks and the original counters, but reserve one slot per lane.
    // The original v_mov_b32 source is inline constant 0; its low bit makes
    // it inline constant 1. Keep every address, atomic, and wait from the
    // input program. Its branch targets and index reversal stay in place.
    let mut unit_move: [u8; 4] = code[0x6c4..0x6c8].try_into().unwrap();
    unit_move[0] |= 1;
    let nop: [u8; 4] = code[0x6d8..0x6dc].try_into().unwrap();
    inline_append(code, 0x6a8..0x704, unit_move, nop, &[0x6dc..0x6e4, 0x6f0..0x6f4]);
    inline_append(
        code,
        0x70c..0x774,
        unit_move,
        nop,
        &[0x740..0x748, 0x74c..0x754, 0x75c..0x760, 0x770..0x774],
    );
    Ok(())
}

fn inline_append(
    code: &mut [u8],
    body: Range<usize>,
    unit_move: [u8; 4],
    nop: [u8; 4],
    kept: &[Range<usize>],
) {
    let mut append = Vec::with_capacity(body.len());
    append.extend_from_slice(&unit_move);
    for range in kept {
        append.extend_from_slice(&code[range.clone()]);
    }
    let written = append.len();
    let body = &mut code[body];
    body[..written].copy_from_slice(&append);
    for slot in body[written..].chunks_exact_mut(4) {
        slot.copy_from_slice(&nop);
    }
}

/// Whether tiles with local lights are routed to the plain list
/// (`VICTORY_WATER_LOCAL_PLAIN=0`: keep separate local-light list).
///
/// Changes the class test `v_cmpx_eq_u32 exec, 0, v10` at `0x6a0` into
/// `v_cmpx_eq_u32 exec, v10, v10` so every active tile lane enters the plain
/// list instead of a wave32-stalling local-lights dispatch.
pub(super) fn local_plain() -> bool {
    std::env::var_os("VICTORY_WATER_LOCAL_PLAIN").is_none_or(|v| v != "0")
}

pub(super) fn local_to_plain(native: &mut NativeProgram) -> bool {
    const CLASS_TEST: usize = 0x6a0;
    const CLASS_WAS: u32 = 0x7DA4_1480;
    const CLASS_NOW: u32 = 0x7DA4_150A;
    if native.stage != HwStage::Cs || !native.wave64 || native.code.len() != PROGRAM_BYTES {
        return false;
    }
    if u32::from_le_bytes(native.code[CLASS_TEST..CLASS_TEST + 4].try_into().unwrap()) != CLASS_WAS {
        return false;
    }
    native.code[CLASS_TEST..CLASS_TEST + 4].copy_from_slice(&CLASS_NOW.to_le_bytes());
    true
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn local_to_plain_patches_only_matching_class_test() {
        let mut code = vec![0u8; PROGRAM_BYTES];
        code[0x6a0..0x6a4].copy_from_slice(&0x7DA4_1480u32.to_le_bytes());
        let mut native = NativeProgram {
            stage: HwStage::Cs,
            wave64: true,
            vgprs: 32,
            layout: Vec::new(),
            used: Vec::new(),
            io: crate::native::StageIo::Cs(crate::native::ComputeIo {
                rsrc2: 0,
                threads: [8, 8, 1],
            }),
            code,
        };
        assert!(local_to_plain(&mut native));
        assert_eq!(&native.code[0x6a0..0x6a4], &0x7DA4_150Au32.to_le_bytes());
        assert!(!local_to_plain(&mut native));
    }
}
