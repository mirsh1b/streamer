#!/usr/bin/env python3
"""Derive device functions from the current CPU source; fail closed on ABI drift."""
import re
import sys
from pathlib import Path

def section(s, a, b):
    if s.count(a) != 1 or s.count(b) != 1:
        raise SystemExit(f"CUDA source anchor changed: {a} / {b}")
    x = s.index(a)
    y = s.index(b, x)
    return s[x:y]

def main():
    source, output, validation = map(Path, sys.argv[1:])
    face = (source / "native_round.cpp").read_text(encoding="utf-8")
    dm = (source / "dm_combat.inc").read_text(encoding="utf-8")
    constants = section(face, "constexpr int HEADER=", "struct RoundRng {")
    if "HEADER=114, STRIDE=82" not in constants or "ROUND_TRACE_MAX_VALUES=384" not in constants:
        raise SystemExit("FACEIT ABI changed")
    helpers = section(face, "bool approx_one(", "// Each duel resolves one elimination.")
    trace = section(face, "struct RoundTrace {", "void simulate(")
    combat = section(face, "void simulate(", '#include "trace_validation.inc"')
    dm_body = section(dm, "namespace nr_dm {", "void call_dm_slice(")
    if "MAX_N=64, ROW=8, OUT=5, HEAD=4" not in dm_body:
        raise SystemExit("DM ABI changed")
    # Keep validation on host: use the same bounds and input predicates as CPU.
    helpers = helpers.replace("nr_cpu::bounded(p,static_cast<size_t>(n),1e9)", "bounded(p,static_cast<size_t>(n),1e9)")
    dm_body = dm_body.replace("constexpr double ODDS", "__device__ __constant__ double ODDS").replace("constexpr double WEIGHTS", "__device__ __constant__ double WEIGHTS")
    # Keep the CPU source unchanged. CUDA's directional pair cache lives
    # in a reusable per-job VRAM segment rather than a 32 KiB local array
    # in every device thread. Preserve initialization and first-use order.
    replacements = (
        ("void simulate_slice(const double*p,const RoundRng&r,double*out){",
         "void simulate_slice(const double*p,const RoundRng&r,uint32_t*out,double*cache,const double*probabilities){"),
        ("    std::array<double,MAX_N*MAX_N> cache;\n", ""),
        ("std::fill_n(cache.data(),n*n,-1.0);", "std::fill_n(cache,n*n,-1.0);"),
        # All DM output cells are nonnegative integers. The existing input
        # validator bounds streak/worst to 1e9 and events to 1e6. uint32_t
        # represents every intermediate counter exactly; probabilities stay FP64.
        ("double*w=out+winner*OUT,*l=out+loser*OUT;",
         "uint32_t*w=out+winner*OUT,*l=out+loser*OUT;"),
        ("out[i*OUT+3]=q[6];out[i*OUT+4]=q[7];",
         "out[i*OUT+3]=uint32_t(q[6]);out[i*OUT+4]=uint32_t(q[7]);"),
        ("w[0]+=1;l[1]+=1;", "++w[0];++l[1];"),
        # Both directional chances are evaluated independently. The combat
        # loop still chooses the original first-seen direction and stores
        # the opposite as 1-prob, exactly as the CPU cache does.
        ("            prob=chance(power[a],power[b],contested,weapon[a],weapon[b]);",
         "            prob=probabilities?probabilities[pair]:chance(power[a],power[b],contested,weapon[a],weapon[b]);"),
        ("    const double contested=lerp(0.45,0.55,std::clamp(double(n-2)/18.0,0.0,1.0));",
         "    const double contested=contested_for(n);"),
    )
    for old, new in replacements:
        if dm_body.count(old) != 1:
            raise SystemExit(f"DM scratch anchor changed: {old}")
        dm_body = dm_body.replace(old, new)
    # Reuse the CPU expression for both the original loop and the parallel
    # table kernel. Exact anchors ensure a changed CPU rule fails closed.
    contest = "    const double contested=lerp(0.45,0.55,std::clamp(double(n-2)/18.0,0.0,1.0));"
    expression = contest.split("contested=", 1)[1]
    helper = "__device__ double contested_for(int n){return " + expression + "}\n"
    position = dm_body.index("void simulate_slice(")
    dm_body = dm_body[:position] + helper + dm_body[position:]
    s = constants + helpers + trace + combat + dm_body
    # std::array and algorithms are not guaranteed device-callable in MSVC/libstdc++.
    s = s.replace("std::array", "LocalArray").replace("std::clamp", "clamp_value").replace("std::max", "max_value").replace("std::min", "min_value")
    s = s.replace("std::abs", "fabs").replace("std::exp", "exp").replace("std::isfinite", "isfinite").replace("std::copy_n", "copy_values").replace("std::fill_n", "fill_values")
    s = s.replace("std::upper_bound", "upper_bound_values").replace("std::numeric_limits<double>::infinity()", "CUDART_INF")
    for signature in ("bool has(", "void remove(", "bool approx_one(", "int pick(", "double duel(", "double power(", "void event(", "void simulate(", "double lerp(", "double chance(", "int upper(", "void simulate_slice("):
        if s.count(signature) != 1:
            raise SystemExit(f"CUDA function anchor changed: {signature}")
        s = s.replace(signature, "__device__ " + signature)
    # Host validation functions intentionally stay host-only.
    output.write_text("// Generated; do not edit. CPU combat sources are authoritative.\n" + s, encoding="utf-8")
    checked = (source / "trace_validation.inc").read_text(encoding="utf-8")
    host_trace = section(checked, "bool trace_valid(", "void call_validate(")
    # The CPU uses runtime SIMD; CUDA host validation must remain portable
    # and must not pull x86 intrinsics into the generated device translation unit.
    old_check = "nr_cpu::integral(v,static_cast<size_t>(n),-1.0,100.0)"
    if host_trace.count(old_check) != 1:
        raise SystemExit("CUDA trace validation anchor changed")
    host_trace = host_trace.replace(old_check, "integral(v,static_cast<size_t>(n),-1.0,100.0)")
    validation.write_text(host_trace, encoding="utf-8")

if __name__ == "__main__":
    main()
