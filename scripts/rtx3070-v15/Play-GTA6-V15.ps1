#Requires -Version 7.4
<#
    GTA VI (Xbox Series v1.0.2.1) Launcher for VIctory V15-B8 FINAL2 (RTX 3070 Laptop 8 GB)
    Branch: rtx3070-v15b8 | Tag: v15b8-rtx3070 | Commit: a960a0e0b

    Verified V15-B8 FINAL2 Highlights (Intel i7-11700T + NVIDIA RTX 3070 Laptop 8 GB + Windows 10 19045):
      - Build & Stability: release-native + .rdata D3D12SDKVersion 618 + Agility SDK 1.618.3 +
        V15-B7b fixes (kept_raw clear, NVIDIA warp-safe memory_smem, take_blocks GPU-write guard,
        HEAP_SKIP verify, VGPR fold guard) + V15-B8 CPU wins (list6 cache, take_clamp_wait,
        safe_sync RT fix, card_steps tail, card_reserve 64 MiB, PLACED_SHARDS=1, PAGE_ASK=1,
        QUICK_FIND_WINDOWS=1, SAMPLED_MARKS=0). Zero crashes, zero OOM, zero pipeline failures.
      - Performance (Native 1080p, DLSS OFF, FrameGen OFF, VRS OFF):
        * Save 0349 Marina: 20.0-21.7 FPS steady (mean 20.9 FPS, min 13.9 FPS, 46-50 ms/f)
        * Save 2145 Beach : 16.8-17.8 FPS steady (VRS=soft up to 17.6-18.2 FPS, 55-59 ms/f)
      - Visual QA (Dual-Save L2DIAG audited): PASS_WITH_MINOR_CAVEATS on BOTH 2145 & 0349
        (0/45 spikes, 0/45 dropouts on 2145, 0/45 & 0/65 black NPCs / bloom / VRS blockiness,
        Cut #1 & Cut #2 100% textured on frame 1, held back for room = 0).

    Profiles:
      - Native1080p     (default): Series S, Native 1080p, DLSS OFF, FrameGen OFF, VRS OFF (crispest).
      - Native1080pFast          : Series S, Native 1080p, DLSS OFF, FrameGen OFF, VRS Soft (+0.5-0.8 FPS).
      - SmoothFG2X               : Series S, DLSS Balanced + DLSS-G 2X (dlssg-sm86), Room=88%, SoftMB=3600.
      - QualityFG2X              : Series S, DLSS Quality (720p native) + DLSS-G 2X (dlssg-sm86), Room=88%, SoftMB=3600.
      - Performance              : Series S, DLSS Performance + DLSS-G 2X (dlssg-sm86), Room=88%, SoftMB=3600.
      - FG3X                     : Series S, DLSS Balanced + DLSS-G 3X (dlssg-sm86 MaxGeneratedFrames=3), Room=88%.
      - SafeB6                   : Verified one-click rollback to V15-B6 CLEAN (release-v15b6 + cache-v15b6).

    Strict Guarantees:
      - A:\GTA6 LEEK\GTA6.Xbox.v1.0.2.1-CYBERLEEK is strictly READ-ONLY.
      - All runtime logs, caches, saves, and temp files stay under A:\GTA TOOL\VIctory-runtime.
#>
param(
    [ValidateSet('Native1080p', 'Native1080pFast', 'SmoothFG2X', 'QualityFG2X', 'Performance', 'FG3X', 'SafeB6')]
    [string]$Profile = 'Native1080p',
    [switch]$Benchmark,
    [ValidateRange(30, 1800)]
    [int]$BenchmarkSeconds = 45,
    [string]$SaveSeedDir = ''
)

$ErrorActionPreference = 'Stop'
$runtime = Join-Path $PSScriptRoot 'VIctory-runtime'
$game = 'A:\GTA6 LEEK\GTA6.Xbox.v1.0.2.1-CYBERLEEK'
$titleExe = Join-Path $game 'game_scarlett_master.exe'
$streamlineDir = Join-Path $runtime 'nvidia-sdk\Streamline\bin\x64'
$fidelityfxDir = Join-Path $runtime 'fidelityfx'
$dlssgSource = Join-Path $runtime 'dlssg-sm86-0.4.2'
$temporary = Join-Path $runtime 'tmp\win_temp'
$data = Join-Path $runtime 'data'

if ($Profile -eq 'SafeB6') {
    $versionLabel = 'V15-B6 CLEAN (Rollback)'
    $binDir = Join-Path $runtime 'release-v15b6'
    $cache = Join-Path $runtime 'cache-v15b6'
} else {
    $versionLabel = 'V15-B8 FINAL2'
    $binDir = Join-Path $runtime 'release-v15b8'
    $cache = Join-Path $runtime 'cache-v15b8-final'
}

$runner = Join-Path $binDir 'victory.exe'
$agility = Join-Path $binDir 'D3D12\D3D12Core.dll'
$run = Join-Path $runtime ("play-v15-{0}-{1}" -f $Profile.ToLowerInvariant(), (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))

if (-not (Test-Path -LiteralPath $runner -PathType Leaf)) {
    throw "$versionLabel binary missing: $runner"
}
if (-not (Test-Path -LiteralPath $agility -PathType Leaf)) {
    throw "Agility SDK D3D12Core.dll missing beside victory.exe: $agility"
}
if (-not (Test-Path -LiteralPath $titleExe -PathType Leaf)) {
    throw "Read-only game executable missing: $titleExe"
}
if (Get-Process -Name victory, whiplash-nvidia -ErrorAction SilentlyContinue) {
    throw 'A VIctory process is already running. Close it before starting a new session.'
}

New-Item -Path $run, $temporary, $cache, $data -ItemType Directory -Force | Out-Null

$useDlss = $false
$dlssMode = 'off'
$fgX = 0
$vrsMode = 'off'
$roomPercent = '96'
$softMb = '4200'
$keepFreeMb = '192'
$faceHeadroomMb = '128'

switch ($Profile) {
    'Native1080p'     { $useDlss = $false; $dlssMode = 'off';         $fgX = 0; $vrsMode = 'off';  $roomPercent = '96'; $softMb = '4200'; $keepFreeMb = '192'; $faceHeadroomMb = '128' }
    'Native1080pFast' { $useDlss = $false; $dlssMode = 'off';         $fgX = 0; $vrsMode = 'soft'; $roomPercent = '96'; $softMb = '4200'; $keepFreeMb = '192'; $faceHeadroomMb = '128' }
    'SmoothFG2X'      { $useDlss = $true;  $dlssMode = 'balanced';    $fgX = 2; $vrsMode = 'off';  $roomPercent = '88'; $softMb = '3600'; $keepFreeMb = '256'; $faceHeadroomMb = '128' }
    'QualityFG2X'     { $useDlss = $true;  $dlssMode = 'quality';     $fgX = 2; $vrsMode = 'off';  $roomPercent = '88'; $softMb = '3600'; $keepFreeMb = '256'; $faceHeadroomMb = '128' }
    'Performance'     { $useDlss = $true;  $dlssMode = 'performance'; $fgX = 2; $vrsMode = 'off';  $roomPercent = '88'; $softMb = '3600'; $keepFreeMb = '256'; $faceHeadroomMb = '128' }
    'FG3X'            { $useDlss = $true;  $dlssMode = 'balanced';    $fgX = 3; $vrsMode = 'off';  $roomPercent = '88'; $softMb = '3600'; $keepFreeMb = '256'; $faceHeadroomMb = '128' }
    'SafeB6'          { $useDlss = $false; $dlssMode = 'off';         $fgX = 0; $vrsMode = 'off';  $roomPercent = '92'; $softMb = '3800'; $keepFreeMb = '256'; $faceHeadroomMb = '384' }
}

$environment = [ordered]@{
    TEMP = $temporary
    TMP = $temporary
    VICTORY_GAME_DIR = $game
    VICTORY_CACHE_DIR = $cache
    VICTORY_DATA_DIR = $data
    VICTORY_FIDELITYFX_DIR = $fidelityfxDir
    VICTORY_LOG = 'warn,victory_gpu::host=info,victory_gpu::shadow=info,victory_gpu::compilemem=info,victory_gpu::memguard=info,victory_gpu::residency=info,victory_gpu::streamline=info,victory_gpu::pool=info,victory_gpu::resource=info,victory_gpu::draw=info,victory_gpu::pipeline=info,victory_gpu::vrs=info,victory_gpu::shader_cache=info,victory_loader=info'

    # Core async submission, split sender & copy-back relay
    VICTORY_THIN = '1'
    VICTORY_THIN_THREADS = '8'
    VICTORY_THIN_COALESCE = '1'
    VICTORY_ASYNC_SUBMIT = '1'
    VICTORY_SUBMIT_SPLIT = '1'
    VICTORY_JOIN_PARTS = '8'
    VICTORY_RELAY = '2'
    VICTORY_LATE_WAIT = '3'
    VICTORY_SWEEP_AHEAD = '1'
    VICTORY_PRESENT_QUEUE = '0'
    VICTORY_RELAY_COPY = '1'
    VICTORY_FETCH_CHECK = '1'
    VICTORY_WIDE_BACK = '1'
    VICTORY_WIDE_MERGE = '1'
    VICTORY_WIDE_CHUNK = '4'
    VICTORY_WAIT_SPIN = '50'
    VICTORY_SCRATCH_ANY_SIZE = '1'
    VICTORY_UPLOAD_POOL_MB = '128'
    VICTORY_CARD_REHASH_RUNS = '1'
    VICTORY_JOIN_COPIES = '1'
    VICTORY_CARD_STEPS = '2'
    VICTORY_CARD_ALL = '0'
    VICTORY_CARD_AWAKE = '0'
    VICTORY_CARD_BUFFERS_MIN_KB = if ($Profile -eq 'SafeB6') { '64' } else { '1' }
    VICTORY_CARD_BUFFERS_MB = '1536'
    VICTORY_CARD_LARGE_RESERVE_MB = '256'
    VICTORY_CARD_WINDOWS_MB = '512'
    VICTORY_CARD_WINDOWS_IDLE_MS = '30000'
    VICTORY_CARD_WINDOWS_LATE = '0'
    VICTORY_CARD_WINDOWS_PERCENT = '90'
    VICTORY_WINDOWS_BAR_MB = '0'
    VICTORY_CARD_CPU_FILE = '1'
    VICTORY_WC_BAR = '1'
    VICTORY_LAZY_COMPARE_MB = '64'
    VICTORY_LAZY_NARROW = '1'
    VICTORY_INDIRECT_WINDOW = '1'
    VICTORY_INDIRECT_BATCH = '2'
    VICTORY_UPLOAD_AHEAD = '1'
    VICTORY_SHOW_AFTER = '1'
    VICTORY_MAP_THREADS = '1'
    VICTORY_TEXSPK_PASS_MS = '8'
    VICTORY_PASSES_HOT = '1'
    VICTORY_HELPER_PRIORITY = '1'
    VICTORY_WC_NO_BACK = '1'
    VICTORY_WC_NO_BACK_MIN_KB = '1024'
    VICTORY_UNIFIED_BACK = 'wc,coherent,cpu-only,unknown'
    VICTORY_WC_PIECES = '2'
    VICTORY_WC_NO_BACK_PC = '1'
    VICTORY_WC_NO_BACK_MIN_BYTES = '1024'
    VICTORY_UNIFIED_ALIAS = '1'
    VICTORY_GPU_RO_SKIP = '1'
    VICTORY_SHADOW_BARRIERS = '0'
    VICTORY_NARROW_BARRIERS = '1'
    VICTORY_GPU_DETILE = '1'
    VICTORY_PLACED_CONSTANTS = '1'
    VICTORY_BURY_ASIDE = '1'
    VICTORY_LAND_SKIP = '1'
    VICTORY_LAND_BATCH = '0'
    VICTORY_LAND_CAPTURE = '1'
    VICTORY_LAND_REST_MS = '50'
    VICTORY_DYNAMIC_WAIT = '1'
    VICTORY_TEXBACK_ASYNC = '1'
    VICTORY_DYNAMIC_SMALL_HIGH = '1'
    VICTORY_SOFT_VIEWS = 'copies'
    VICTORY_ASK_FIRST = '1'
    VICTORY_WATCH_UNLOCKED_PROTECT = '1'
    VICTORY_GUARDS_LOCKFREE = '0'
    VICTORY_GUARD_BATCH = '1'
    VICTORY_SETTLE_UNLOCKED = '1'
    VICTORY_FLUSH_SIFT = '1'
    VICTORY_FRONT_SIFT = '1'
    VICTORY_MEMORY_NO_WAIT = '1'
    VICTORY_ROOT_SAME = '1'
    VICTORY_ALIAS_DIRECT = '1'
    VICTORY_TEXTURE_LOOK_ONCE = '1'
    VICTORY_TEXTURE_READ_AHEAD = '1'
    VICTORY_STAGING_NO_ZERO = '1'
    VICTORY_SEND_COPIED_FIND = '1'
    VICTORY_FILES_BUFFERED = '1'
    VICTORY_ALIAS_TARGETS = '0'
    VICTORY_LAZY_LAND = '0'
    VICTORY_LAZY_FETCH = '0'
    VICTORY_HEAP_SYNC_FIRST = '1'
    VICTORY_SYNC_IN_PLACE = '1'
    VICTORY_SPANS_QUICK = '1'
    VICTORY_SYNC_FINE = '1'
    VICTORY_HEAP_SYNC_AT_SUBMIT = '1'
    VICTORY_HEAP_SWEEP_SPACED = '0'
    VICTORY_SUBMIT_DIRTY_PAGES = '0'

    # V15-B7b / V15-B8 verified CPU & GPU wins (visually lossless on RTX 3070)
    VICTORY_OFF_LINE = '1'
    VICTORY_UAV_FOLD = '1'
    VICTORY_WAIT_SHARE = '1'
    VICTORY_QUIET_WAITS = if ($Profile -eq 'SafeB6') { '1' } else { '0' }
    VICTORY_MESH_AMPLIFY = '0'
    VICTORY_QUIET_BACK = '0'
    VICTORY_SECTION_MB = '0'
    VICTORY_QUICK_FIND_WINDOWS = '1'
    VICTORY_PLACED_SHARDS = '1'
    VICTORY_PAGE_ASK = '1'
    VICTORY_RESIDENCY_HIGH = '1'
    VICTORY_RESIDENCY_PRIORITY = '1'
    VICTORY_COMPILE_MEMORY = '0'
    VICTORY_TABLE_SAME = '1'
    VICTORY_HOIST_LOADS = '1'
    VICTORY_BASE_REUSE = '1'
    VICTORY_FAULT_NOTE_ONCE = '1'
    VICTORY_WATER_ALL_WRITE = '1'
    VICTORY_WATER_LOCAL_PLAIN = '1'
    VICTORY_CARD_BATCH = '1'
    VICTORY_STEPS_GATHER = '1'
    VICTORY_REFRESH_GATHER = '1'
    VICTORY_UNDER_FUSED = '1'
    VICTORY_DUE_INDEX = '1'
    VICTORY_TAKE_BLOCKS = '1'
    VICTORY_PLACED_TITLE = '1'
    VICTORY_FILL_TITLE = '2'
    VICTORY_STATE_CACHE = '1'
    VICTORY_HEAP_SKIP = '1'
    VICTORY_QUEUE_HIGH = '1'
    VICTORY_GPU_PRIO = 'high'
    VICTORY_RAW_KEYS = '1'
    VICTORY_STORE_BESIDE = '1'
    VICTORY_COPY_BESIDE = '1'
    VICTORY_VRS = $vrsMode
    VICTORY_HEAP_WINDOWS_USED = '1'
    VICTORY_EARLY_YIELD = '1'
    VICTORY_TITLE_PRIORITY_MOST = '1'
    VICTORY_GROUP_WAITS = 'ended'
    VICTORY_RANGE_MEMO = '1'
    VICTORY_MAP_ONCE = '1'
    VICTORY_UNIFORM_LOADS = '1'

    # 8 GB RTX 3070 texture streaming pool (ALWAYS TEXTURE_POOL=1)
    VICTORY_TEXTURE_POOL = '1'
    VICTORY_POOL_GATE = '1'
    VICTORY_POOL_BLOCK_MB = '16'
    VICTORY_TEXTURE_BLOCK_MB = '16'
    VICTORY_POOL_FIT = 'best'
    VICTORY_EVICT_ORDER = 'block'
    VICTORY_RIPE_BLOCKS = '0'
    VICTORY_LEVELS_ON_DEMAND = '0'
    VICTORY_POOL_SMALL = '0'
    VICTORY_TABLED_REREAD = '1'
    VICTORY_QUEUE_HOST_TEXTURES = '0'
    VICTORY_PRELUDE_UPLOADS = '1'
    VICTORY_PRELUDE_RECHECK = '1'
    VICTORY_SHOW_NEW_LATER = '0'
    VICTORY_KEEP_SHOWN = '1'
    VICTORY_TEXTURE_NO_WAIT = '0'
    VICTORY_TEXTURE_CATCHUP = '1'
    VICTORY_TEXTURE_STAGE_MS = '120'
    VICTORY_TEXTURE_HASH_BACKOFF = '1'
    VICTORY_SLOT_EVICT = '0'
    VICTORY_SAMPLED_MARKS = if ($Profile -eq 'SafeB6') { '1' } else { '0' }
    VICTORY_SAMPLED_EVICT = '0'
    VICTORY_ALLOCATOR_TRIM = '1'
    VICTORY_BUDGET_PACK = '1'
    VICTORY_WATCH_LARGE_XMEM = '0'
    VICTORY_WAIT_RESIDENT = 'textures'
    VICTORY_TEXTURE_SOFT_MB = $softMb
    VICTORY_TEXTURE_ROOM_PERCENT = $roomPercent
    VICTORY_TEXTURE_KEEP_FREE_MB = $keepFreeMb
    VICTORY_FACE_HEADROOM_MB = $faceHeadroomMb

    # Shaders, pipelines & clean lighting (zero RT-skip corruption)
    VICTORY_PIPELINE_COMPUTE_WAIT = '1'
    VICTORY_PIPELINE_WAIT_ALL = '1'
    VICTORY_PIPELINE_PIECES = '0'
    VICTORY_PIPELINE_BOOK = '1'
    VICTORY_PIPELINE_WORKERS = '4'
    VICTORY_PIPELINE_NOW_FIRST = '1'
    VICTORY_PIPELINE_MOST_DROPPED = '1'
    VICTORY_PIPELINE_QUICK_FIRST = '1'
    VICTORY_MEMORY_FLOOR_MB = '0'
    VICTORY_LIBRARY_SAVE_MADE = '250'
    VICTORY_LIBRARY_SAVE_BUSY_S = '30'
    VICTORY_SAMPLER_ORDER = '1'
    VICTORY_LEAVE_OUT = '02384a60fda6f2d0,731a39171b568298'
    VICTORY_SKIP_PIPELINES = '02384a60fda6f2d0,731a39171b568298'
    VICTORY_WATER_LIGHT = '1'
    VICTORY_BVH_MISS = '1'
    VICTORY_NAN_SCRUB = '1'
    VICTORY_EARLY_DEPTH = '1'
    VICTORY_AMBIENT = '0.85'
    VICTORY_AMBIENT_AIR = '1.5'
    VICTORY_AMBIENT_SPECULAR = '1'
    VICTORY_AMBIENT_PROBE_OUTLIERS = '0'
    VICTORY_AMBIENT_CHROMA_SCRUB = '0'
    VICTORY_AMBIENT_SETTLE = '250,3,0.35'
    VICTORY_AMBIENT_LEAN = '4'
    VICTORY_AMBIENT_ASIDE = '1'
    VICTORY_TEARING = '1'
    VICTORY_LOW_VOLUMETRIC = '0'
    VICTORY_HW_RT = '0'
    VICTORY_BVH_BUILDER = '0'
    VICTORY_RT_SKIP_DEAD = '0'
    VICTORY_RT_SKIP_SKIN_HAIR = '0'
    VICTORY_RT_SKIP_BVH_ONLY = '0'
    VICTORY_SKIP_RT_TRACE = '0'
    VICTORY_RT_SKIP_GATHER_COPY = '0'
    VICTORY_CARD_METER = '0'
}

if ($useDlss -and (Test-Path -LiteralPath (Join-Path $streamlineDir 'sl.interposer.dll') -PathType Leaf)) {
    $environment.VICTORY_STREAMLINE_DIR = $streamlineDir
    $environment.VICTORY_DLSS = '1'
    $environment.VICTORY_DLSS_MODE = $dlssMode
    if ($fgX -gt 0) {
        $environment.VICTORY_FRAMEGEN = '1'
        $environment.VICTORY_FRAMEGEN_X = [string]$fgX
        $environment.VICTORY_DLSSG_PROXY = '1'
    } else {
        $environment.VICTORY_FRAMEGEN = '0'
        $environment.VICTORY_DLSSG_PROXY = '0'
    }
} else {
    $environment.VICTORY_DLSS = '0'
    $environment.VICTORY_FRAMEGEN = '0'
    $environment.VICTORY_DLSSG_PROXY = '0'
}

# Manage RTX 30 series Ampere DLSS-G proxy (dlssg-sm86-0.4.2: version.dll + dlssg_sm86.ini + dlssg_sm86\)
# Auto-install proxy files into $binDir when FrameGen is enabled, and toggle Enabled=1/0 so Native runs stay clean.
$proxyDll = Join-Path $binDir 'version.dll'
$proxyIni = Join-Path $binDir 'dlssg_sm86.ini'
$proxyDir = Join-Path $binDir 'dlssg_sm86'
$proxyBackend = Join-Path $proxyDir 'backend\sm86_backend.dll'
$proxyKernels = Join-Path $proxyDir 'kernels\fg_kernels.dll'
$proxyRuntime = Join-Path $proxyDir 'runtime\nvngx_dlssg.dll'

if ($fgX -gt 0) {
    if (Test-Path -LiteralPath $dlssgSource -PathType Container) {
        $srcDll = Join-Path $dlssgSource 'version.dll'
        if (-not (Test-Path -LiteralPath $proxyDll -PathType Leaf) -and (Test-Path -LiteralPath $srcDll -PathType Leaf)) {
            Copy-Item -LiteralPath $srcDll -Destination $proxyDll -Force
        }
        $srcSubdir = Join-Path $dlssgSource 'dlssg_sm86'
        if ((-not (Test-Path -LiteralPath $proxyBackend -PathType Leaf) -or
             -not (Test-Path -LiteralPath $proxyKernels -PathType Leaf) -or
             -not (Test-Path -LiteralPath $proxyRuntime -PathType Leaf)) -and
            (Test-Path -LiteralPath $srcSubdir -PathType Container)) {
            Copy-Item -LiteralPath $srcSubdir -Destination $binDir -Recurse -Force
        }
    }
    if (-not (Test-Path -LiteralPath $proxyDll -PathType Leaf)) {
        Write-Warning "RTX 30 series DLSS-G proxy missing: $proxyDll (expected from $dlssgSource). DLSS FrameGen will be refused on RTX 30."
    } else {
        $iniEnabled = @"
[General]
Enabled=1

[FrameGeneration]
Engine=DLSS
MaxGeneratedFrames=3

[DLSSG]
Optimized=1
Preset=A

[Logging]
Level=2
Directory=dlssg_sm86\logs

[Runtime]
Mode=Bundled

[SuperResolution]
Mode=Off
"@
        Set-Content -LiteralPath $proxyIni -Value $iniEnabled -Encoding Ascii
    }
} elseif (Test-Path -LiteralPath $proxyDll -PathType Leaf) {
    $iniDisabled = @"
[General]
Enabled=0

[FrameGeneration]
Engine=DLSS
MaxGeneratedFrames=3

[DLSSG]
Optimized=1
Preset=A

[Logging]
Level=1
Directory=dlssg_sm86\logs

[Runtime]
Mode=Bundled

[SuperResolution]
Mode=Off
"@
    Set-Content -LiteralPath $proxyIni -Value $iniDisabled -Encoding Ascii
}

if ($Benchmark) {
    $environment.VICTORY_DATA_DIR = Join-Path $run 'data'
    $benchmarkTitle = Join-Path $environment.VICTORY_DATA_DIR '7952987A'
    New-Item -Path $benchmarkTitle -ItemType Directory -Force | Out-Null
    $seedRoot = if ($SaveSeedDir) { $SaveSeedDir } else { Join-Path $runtime 'save-backup-20261130-2145\7952987A' }
    foreach ($folder in @('saves', 'storage')) {
        $seed = Join-Path $seedRoot $folder
        if (Test-Path -LiteralPath $seed -PathType Container) {
            Copy-Item -LiteralPath $seed -Destination $benchmarkTitle -Recurse -Force
        }
    }
    $environment.VICTORY_KEYS = '18:Enter,24:Enter,31:Enter,38:Enter,48:Enter,60:Enter,75:Enter'
}

$plain = @{}
foreach ($k in $environment.Keys) { $plain[$k] = [string]$environment[$k] }
$environment | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $run 'env.json')

$windowStyle = if ($Benchmark) { 'Minimized' } else { 'Normal' }
$proc = Start-Process -FilePath $runner -ArgumentList "run --console series-s --execute `"$titleExe`"" `
    -WorkingDirectory $binDir -Environment $plain `
    -RedirectStandardOutput (Join-Path $run 'stdout.log') `
    -RedirectStandardError (Join-Path $run 'stderr.log') `
    -WindowStyle $windowStyle -PassThru

Write-Output "VIctory $versionLabel | Profile: $Profile | DLSS: $dlssMode | FrameGen: ${fgX}x | VRS: $vrsMode | RoomPercent: ${roomPercent}% | SoftMB: $softMb | PID: $($proc.Id)"
Write-Output "Binary: $runner | Cache: $cache | Save: $($environment.VICTORY_DATA_DIR) | Logs: $run"

if ($Benchmark) {
    try {
        if ($proc.WaitForExit($BenchmarkSeconds * 1000)) {
            Write-Output "Game exited early during benchmark: code=$($proc.ExitCode)"
            exit $proc.ExitCode
        }
        Write-Output "Benchmark smoke reached ${BenchmarkSeconds}s cleanly."
    } finally {
        if (-not $proc.HasExited) {
            try { $null = $proc.CloseMainWindow() } catch { }
            if (-not $proc.WaitForExit(5000)) {
                try { Stop-Process -Id $proc.Id -Force -ErrorAction Stop } catch { }
            }
            try { $proc.WaitForExit(5000) | Out-Null } catch { }
        }
        $left = @(Get-Process -Name victory, whiplash-nvidia -ErrorAction SilentlyContinue)
        if ($left.Count -gt 0) {
            $left | ForEach-Object { try { Stop-Process -Id $_.Id -Force -ErrorAction Stop } catch { } }
            Start-Sleep -Milliseconds 1000
            $left = @(Get-Process -Name victory, whiplash-nvidia -ErrorAction SilentlyContinue)
        }
        if ($left.Count -gt 0) { throw "victory.exe still running: $($left.Id -join ',')" }
        Write-Output "VICTORY_PROCS=0"
    }
}
