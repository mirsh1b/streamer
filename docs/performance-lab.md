# FTL Performance Lab

The launcher exposes an opt-in, local benchmark for the exact installed game build. No game career or save is loaded. It verifies the executable before starting a separate headless process; the capability flag is supplied only by the game export workflow and copied into the published manifest. Older releases do not advertise this protocol.

## Method
Each backend replays 64 independent deterministic FACEIT and DM native input fixtures. For each workload: 2 s warm-up, followed by 12 s measurement; CPU and CUDA total 56 s of load plus startup, hashing and hardware probe. The game uses its existing scheduler and reserves one logical CPU when possible. CUDA uses the real production admission, shadow parity, deadlines and fallback mechanisms, not a bypass or a synthetic GPU score.

CPU here means the native CPU kernel baseline (including native DM); it is not a measurement of every old script-based gameplay path. FACEIT reports completed rounds/s; DM reports simulated combat events/s. p95 is sampled wall-clock latency of a 64-job wave, not a frame-time estimate. Reference traces and RNG states are compared on each wave, with a SHA-256 reference digest compared across processes. CUDA may accept no jobs, especially on fast CPUs; this is reported, not treated as acceleration. The summary combines equally weighted throughput ratios geometrically. Recommend CUDA only if no detected mismatches/quarantine, at least one accepted GPU job, aggregate gain >=8%, and neither workload is >5% slower.

The tests are sequential, not concurrent; temperature, power limits and other workloads may affect results. Results are hardware/build-specific and cannot establish full game FPS, generation time, UI smoothness, or parity across every possible game input. No mode is automatically changed. Cancellation or timeout terminates the dedicated process, and the launcher blocks installation/launch while benchmarking. Reports are stored locally under the launcher user directory benchmarks/; the last completed result is restored only for the matching installed revision and detected adapter.

## Manual validation
Update both launcher and game to a build advertising compute_benchmark_v1, open the mode chooser, click Benchmark. On incompatible hardware only the CPU phase runs. Verify cancellation, error reporting, read-only career behavior, and measured GPU acceptance on physical NVIDIA hardware. No benchmark is automatically run during CI or normal launch.
