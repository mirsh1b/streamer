#!/usr/bin/env python3
"""Derive device functions from the current CPU source; fail closed on ABI drift."""
import sys
from pathlib import Path

def section(s, a, b):
    if s.count(a) != 1 or s.count(b) != 1:
        raise SystemExit(f"CUDA source anchor changed: {a} / {b}")
    x = s.index(a)
    y = s.index(b, x)
    return s[x:y]

def generate(source: Path, output: Path, validation: Path):
    face = (source / "native_round.cpp").read_text(encoding="utf-8")
    dm = (source / "dm_combat.inc").read_text(encoding="utf-8")
    constants = section(face, "constexpr int HEADER=", "struct RoundRng {")
    if "HEADER=114, STRIDE=82" not in constants or "ROUND_TRACE_MAX_VALUES=384" not in constants:
        raise SystemExit("FACEIT ABI changed")
    helpers = section(face, "bool approx_one(", "// Each duel resolves one elimination.")
    trace = section(face, "struct RoundTrace {", "void simulate(")
    combat = section(face, "void simulate(", '#include "trace_validation.inc"')
    # Write the existing integral trace straight to the device's byte row.
    # No per-thread double[384], narrowing after a long round, or copy kernel.
    # Keep the original bounds check and validate every field before writing.
    trace_changes = (
        ("std::array<double,ROUND_TRACE_MAX_VALUES> data;", "int8_t* data;"),
        ("if(length+7>data.size()){complete=false;return;}",
         "if(length+7>ROUND_TRACE_MAX_VALUES){complete=false;return;}"),
        ("const double values[]={double(kind),double(a),double(b),double(helper),double(flags),double(damage),double(prev)};",
         "const int values[]={kind,a,b,helper,flags,damage,prev};"),
        ("std::copy_n(values,7,data.data()+length);length+=7;",
         "for(int j=0;j<7;++j)if(values[j]<-1||values[j]>100){complete=false;return;}"
         "for(int j=0;j<7;++j)data[length+j]=int8_t(values[j]);length+=7;"),
    )
    for old, new in trace_changes:
        if trace.count(old) != 1:
            raise SystemExit(f"FACEIT trace storage anchor changed: {old}")
        trace = trace.replace(old, new)
    header = "    out.data[0]=winner;out.data[1]=reason;out.data[2]=planted;out.data[3]=clutch[0];out.data[4]=clutch[1];out.data[5]=plant_step;"
    if combat.count(header) != 1 or combat.count("out.data") != 6:
        raise SystemExit("FACEIT trace header writes changed")
    combat = combat.replace(header,
        "    const int fields[]={winner,reason,int(planted),clutch[0],clutch[1],plant_step};\n"
        "    for(int j=0;j<6;++j)if(fields[j]<-1||fields[j]>100){out.complete=false;return;}\n"
        "    for(int j=0;j<6;++j)out.data[j]=int8_t(fields[j]);")

    dm_body = section(dm, "namespace nr_dm {", "void call_dm_slice(")
    if "MAX_N=64, ROW=8, OUT=5, HEAD=4" not in dm_body:
        raise SystemExit("DM ABI changed")
    # Keep validation on host: use the same bounds and input predicates as CPU.
    old_bounds = "nr_cpu::bounded(p,static_cast<size_t>(n),1e9)"
    if helpers.count(old_bounds) != 1:
        raise SystemExit("CUDA input validation anchor changed")
    helpers = helpers.replace(old_bounds, "bounded(p,static_cast<size_t>(n),1e9)")
    dm_body = dm_body.replace("constexpr double ODDS", "__device__ __constant__ double ODDS").replace("constexpr double WEIGHTS", "__device__ __constant__ double WEIGHTS")
    # Keep the CPU source unchanged. CUDA's directional pair cache lives
    # in a reusable per-job VRAM segment rather than a 32 KiB local array
    # in every device thread. Preserve initialization and first-use order.
    replacements = (
        ("void simulate_slice(const double*p,const RoundRng&r,double*out){",
         "void simulate_slice(const double*p,const RoundRng&r,uint32_t*out,double*cache,uint64_t*seen,const double*probabilities){"),
        ("    std::array<double,MAX_N*MAX_N> cache;\n", ""),
        ("std::fill_n(cache.data(),n*n,-1.0);", "std::fill_n(seen,(n*n+63)/64,uint64_t(0));"),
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
        ("        double prob=cache[pair];\n        if(prob<0.0){\n            prob=chance(power[a],power[b],contested,weapon[a],weapon[b]);\n            cache[pair]=prob;cache[b*n+a]=1.0-prob;\n        }",
         "        // Only the first observed direction is marked. Its exact probability\n        // is either read from the immutable table or stored once in lazy scratch.\n        // The opposite direction retains CPU semantics: 1.0 - first_chance.\n        const int reverse=b*n+a;\n        const uint64_t mask=uint64_t(1)<<(pair&63);\n        const uint64_t reverse_mask=uint64_t(1)<<(reverse&63);\n        double prob;\n        if(seen[pair>>6]&mask){\n            prob=probabilities?probabilities[pair]:cache[pair];\n        }else if(seen[reverse>>6]&reverse_mask){\n            const double first=probabilities?probabilities[reverse]:cache[reverse];\n            prob=1.0-first;\n        }else{\n            prob=probabilities?probabilities[pair]:chance(power[a],power[b],contested,weapon[a],weapon[b]);\n            if(!probabilities)cache[pair]=prob;\n            seen[pair>>6]|=mask;\n        }"),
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
    checked = (source / "trace_validation.inc").read_text(encoding="utf-8")
    host_trace = section(checked, "bool trace_valid(", "void call_validate(")
    # The CPU uses runtime SIMD; CUDA host validation must remain portable
    # and must not pull x86 intrinsics into the generated device translation unit.
    old_check = "nr_cpu::integral(v,static_cast<size_t>(n),-1.0,100.0)"
    if host_trace.count(old_check) != 1:
        raise SystemExit("CUDA trace validation anchor changed")
    host_trace = host_trace.replace(old_check, "integral(v,static_cast<size_t>(n),-1.0,100.0)")
    if "nr_cpu::" in s or "nr_cpu::" in host_trace:
        raise SystemExit("Unsupported native CPU helper in generated CUDA source")
    output.write_text("// Generated; do not edit. CPU combat sources are authoritative.\n" + s, encoding="utf-8", newline="\n")
    validation.write_text(host_trace, encoding="utf-8", newline="\n")

def main():
    if len(sys.argv) != 4:
        raise SystemExit("Usage: generate_combat.py NATIVE_SOURCE COMBAT_OUTPUT VALIDATION_OUTPUT")
    generate(*map(Path, sys.argv[1:]))

if __name__ == "__main__":
    main()
