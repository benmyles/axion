#!/usr/bin/env python3
"""Fast 512x512 Multi-Seed A/B Science Harness for Axion Genesis.

Runs rapid (~60-90s) multi-seed experiments in isolated /var/tmp directories
(never touching journal/) to measure:
  1. Closed-mass ecological equilibrium stability (alive, births, morphs, layers, tech)
  2. Honest 7-arm physical ablation sweep (frozen, no_apical, zero_delay, no_neuromod, blind, deaf, drift)
  3. Full non-LLM cognitive probe battery
"""
import argparse
import math
import os
import re
import statistics
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AXION = str(ROOT / "axion")


def parse_kv(line: str) -> dict[str, str]:
    return dict(re.findall(r'([^\s=]+)=("[^"]*"|\S+)', line))


def run_cmd(args: list[str], jdir: Path) -> str:
    env = dict(os.environ, AXION_JOURNAL_DIR=str(jdir))
    proc = subprocess.run([AXION, *args, "--metrics-only"], cwd=ROOT, env=env, capture_output=True, text=True, check=True)
    return proc.stdout


def fmt_ms(vals: list[float], suffix: str = "", prec: int = 1) -> str:
    if not vals:
        return "n/a"
    if len(vals) == 1:
        return f"{vals[0]:.{prec}f}{suffix}"
    m = statistics.mean(vals)
    sd = statistics.pstdev(vals)
    return f"{m:.{prec}f}±{sd:.{prec}f}{suffix}"


def main() -> None:
    ap = argparse.ArgumentParser(description="Fast 512x512 multi-seed A/B harness for Axion Genesis")
    ap.add_argument("--load", type=str, default="examples/genesis-v70.3.gen", help="Base checkpoint to load (or 'fresh')")
    ap.add_argument("--seeds", type=str, default="601,602", help="Comma-separated seeds")
    ap.add_argument("--world", type=int, default=512, help="World dimension (256|512|1024)")
    ap.add_argument("--pop", type=int, default=512, help="Population slots")
    ap.add_argument("--ticks", type=int, default=1800, help="Evolution ticks per seed (1800 triggers 1200t controls)")
    ap.add_argument("--challenge", type=int, default=2, help="Challenge tier (0|1|2)")
    ap.add_argument("--skip-probe", action="store_true", help="Skip the 22-assay probe battery")
    ap.add_argument("--skip-controls", action="store_true", help="Skip the held-out physical ablation controls")
    args = ap.parse_args()

    seeds = [int(s.strip()) for s in args.seeds.split(",") if s.strip()]
    t0 = time.monotonic()
    extinct = 0
    probe_runs = 0

    evo_stats: dict[str, list[float]] = {k: [] for k in ("alive", "births", "rescues", "species", "mean_areas", "mean_neurons", "prey", "pods", "tools", "tempered", "shelters", "vocal_mi_bits", "composites", "traps", "beacons", "caches", "kilns", "obs_im")}
    ctrl_gaps: dict[str, list[float]] = {k: [] for k in ("intact_E", "intact_alive", "frozen", "no_apical", "zero_delay", "no_neuromod", "blind", "deaf", "drift")}
    probe_stats: dict[str, list[float]] = {k: [] for k in ("stdp_gain", "bac_gain", "wm_ratio", "qa_hit", "qa_rev", "peer_stu", "ctx13", "c3", "syl2", "cmd16", "syl3", "gen18_v", "gen18_j", "epi19", "trans20", "signal_rms", "obs_imit")}

    with tempfile.TemporaryDirectory(prefix="axion-ab-", dir="/var/tmp") as td:
        tdir = Path(td)
        for sd in seeds:
            jdir = tdir / f"j_{sd}"
            ckpt = tdir / f"evo_{sd}.gen"
            cmd = [
                "genesis", "evolve", "--stop-on-extinction",
                "--pop", str(args.pop),
                "--world", str(args.world),
                "--ticks", str(args.ticks),
                "--seed", str(sd),
                "--challenge", str(args.challenge),
                "--save", str(ckpt),
            ]
            if args.load and args.load != "fresh":
                cmd += ["--load", args.load]
            if not args.skip_controls:
                cmd += ["--controls"]

            ts = time.monotonic()
            out = run_cmd(cmd, jdir)
            dt = time.monotonic() - ts

            s_rows = [parse_kv(l) for l in out.splitlines() if l.startswith("genesis_summary=")]
            c_rows = {parse_kv(l)["genesis_control"]: parse_kv(l) for l in out.splitlines() if l.startswith("genesis_control=")}
            assert s_rows, f"no genesis_summary for seed {sd}"
            sr = s_rows[-1]
            if int(sr["alive"]) == 0:
                extinct += 1
            for k in evo_stats:
                if k in ("mean_areas", "mean_neurons") and int(sr["alive"]) == 0:
                    continue
                if k in sr:
                    evo_stats[k].append(float(sr[k]))

            ctrl_str = ""
            if "evolved_intact" in c_rows and int(c_rows["evolved_intact"]["ticks"]) > 0:
                ie = float(c_rows["evolved_intact"]["energy"])
                ctrl_gaps["intact_E"].append(ie)
                ctrl_gaps["intact_alive"].append(float(c_rows["evolved_intact"]["alive"]))
                parts = []
                for short, full in [
                    ("frozen", "evolved_frozen"),
                    ("no_apical", "evolved_no_apical"),
                    ("zero_delay", "evolved_zero_delay"),
                    ("no_neuromod", "evolved_no_neuromod"),
                    ("blind", "evolved_blind"),
                    ("deaf", "evolved_deaf"),
                    ("drift", "drift_unselected"),
                ]:
                    if full in c_rows and ie > 0 and int(c_rows[full].get("ticks", "0")) > 0:
                        gap = (float(c_rows[full]["energy"]) - ie) / ie * 100.0
                        ctrl_gaps[short].append(gap)
                        parts.append(f"{short}:{gap:+.1f}%")
                ctrl_str = " | " + (" ".join(parts) if ie > 0 else "intact energy=0 ATP, relative gaps undefined")
            elif "evolved_intact" in c_rows:
                ctrl_str = " | extinct, no held-out subjects"

            print(
                f"[seed {sd} {dt:.1f}s] ticks={sr['ticks']}/{args.ticks} alive={sr['alive']}/{args.pop} births={sr['births']} rescues={sr.get('rescues', 'n/a')} "
                f"morphs={sr['species']} L={sr['mean_areas']} neu={sr['mean_neurons']} "
                f"prey={sr['prey']} pods={sr['pods']} mi={sr['vocal_mi_bits']}{ctrl_str}",
                flush=True,
            )

            if not args.skip_probe and int(sr["alive"]) > 0:
                pout = run_cmd(["genesis", "probe", "--load", str(ckpt), "--seed", str(sd + 100)], jdir)
                probe_runs += 1
                pr = {parse_kv(l)["genesis_probe"]: parse_kv(l) for l in pout.splitlines() if l.startswith("genesis_probe=")}
                def addp(k: str, row: str, field: str, scale: float = 1.0) -> None:
                    result = pr.get(row, {})
                    if field not in result or any(int(result.get(n, "1")) == 0 for n in ("eligible", "eligible_pairs", "vocalists", "agents", "observers")):
                        return
                    value = float(result[field]) * scale
                    if math.isfinite(value):
                        probe_stats[k].append(value)
                addp("stdp_gain", "reversal_learning", "stdp_gain_pct")
                addp("bac_gain", "reversal_learning", "bac_gain_pct")
                addp("wm_ratio", "working_memory", "persist_ratio")
                addp("qa_hit", "vocal_qa_grounding", "hit_rate", 100.0)
                addp("qa_rev", "vocal_qa_grounding", "rev_hit", 100.0)
                addp("peer_stu", "cultural_peer_teaching", "post_stu_hit", 100.0)
                addp("ctx13", "context_dependent_dialogue", "post_hit", 100.0)
                addp("c3", "grounded_3concept_naming", "post_hit", 100.0)
                addp("syl2", "compositional_2syl_syntax", "post_seq_hit", 100.0)
                addp("cmd16", "referential_instruction_following", "post_hit", 100.0)
                addp("syl3", "compositional_3syl_syntax", "post_seq_hit", 100.0)
                addp("gen18_v", "compositional_generalization", "post_voc_hit", 100.0)
                addp("gen18_j", "compositional_generalization", "post_joint_hit", 100.0)
                addp("epi19", "episodic_distractor_reasoning", "post_hit", 100.0)
                addp("trans20", "relational_transitive_inference", "post_trans", 100.0)
                addp("signal_rms", "cue_signal_separation", "post_rms")
                addp("obs_imit", "observational_motor_imitation", "post_hit", 100.0)

    wall = time.monotonic() - t0
    print(f"\n=== Axion Genesis A/B Summary ({len(seeds)} seeds, {args.world}x{args.world}, pop={args.pop}, {wall:.1f}s) ===")
    print(f"Extinctions={extinct}/{len(seeds)}. Brain-size means use the {len(seeds) - extinct} surviving populations.")
    print(
        f"Ecology: alive={fmt_ms(evo_stats['alive'], prec=0)}/{args.pop}  births={fmt_ms(evo_stats['births'], prec=0)}  "
        f"rescues={fmt_ms(evo_stats['rescues'], prec=0)}  morphs={fmt_ms(evo_stats['species'], prec=0)}  L={fmt_ms(evo_stats['mean_areas'], prec=2)}  "
        f"neu={fmt_ms(evo_stats['mean_neurons'], prec=0)}  prey={fmt_ms(evo_stats['prey'], prec=0)}  "
        f"pods={fmt_ms(evo_stats['pods'], prec=0)}  MI={fmt_ms(evo_stats['vocal_mi_bits'], 'b', 4)}"
    )
    if evo_stats["composites"]:
        print(
            f"Tech:    comp={fmt_ms(evo_stats['composites'], prec=0)}  traps={fmt_ms(evo_stats['traps'], prec=0)}  "
            f"beacons={fmt_ms(evo_stats['beacons'], prec=0)}  caches={fmt_ms(evo_stats['caches'], prec=0)}  "
            f"kilns={fmt_ms(evo_stats['kilns'], prec=0)}"
        )
    if ctrl_gaps["intact_E"]:
        print(
            f"Controls: Intact={fmt_ms(ctrl_gaps['intact_E'], ' ATP', 0)} ({fmt_ms(ctrl_gaps['intact_alive'], 'a', 0)}) | "
            f"frz={fmt_ms(ctrl_gaps['frozen'], '%')}  noAp={fmt_ms(ctrl_gaps['no_apical'], '%')}  "
            f"zDel={fmt_ms(ctrl_gaps['zero_delay'], '%')}  noNM={fmt_ms(ctrl_gaps['no_neuromod'], '%')}  "
            f"bld={fmt_ms(ctrl_gaps['blind'], '%')}  deaf={fmt_ms(ctrl_gaps['deaf'], '%')}  "
            f"drft={fmt_ms(ctrl_gaps['drift'], '%')}"
        )
    if probe_runs:
        qa_seeds = len(probe_stats["qa_hit"])
        extra = ""
        if probe_stats["signal_rms"]:
            extra += f"  SignalRMS={fmt_ms(probe_stats['signal_rms'], '', 3)}"
        if probe_stats["obs_imit"]:
            extra += f"  ObsIm={fmt_ms(probe_stats['obs_imit'], '%')}"
        print(
            f"Probes:  A1_STDP={fmt_ms(probe_stats['stdp_gain'], '%')}  A1_BAC={fmt_ms(probe_stats['bac_gain'], '%')}  "
            f"Q&A={fmt_ms(probe_stats['qa_hit'], '%')}/{fmt_ms(probe_stats['qa_rev'], '%')} ({qa_seeds} {'seed' if qa_seeds == 1 else 'seeds'})  "
            f"Peer={fmt_ms(probe_stats['peer_stu'], '%')}  Ctx13={fmt_ms(probe_stats['ctx13'], '%')}  "
            f"2Syl={fmt_ms(probe_stats['syl2'], '%')}  3Syl={fmt_ms(probe_stats['syl3'], '%')}  "
            f"Cmd16={fmt_ms(probe_stats['cmd16'], '%')}  Gen18={fmt_ms(probe_stats['gen18_v'], '%')}/{fmt_ms(probe_stats['gen18_j'], '%')}  "
            f"Epi19={fmt_ms(probe_stats['epi19'], '%')}  Trans20={fmt_ms(probe_stats['trans20'], '%')}{extra}"
        )


if __name__ == "__main__":
    main()
