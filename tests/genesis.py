#!/usr/bin/env python3
"""Automated verification suite for Axion Genesis (Blackwell SM 12.0 embodied ALife & CA-DNA SNN)."""
import json
import os
import re
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AXION = str(ROOT / "axion")


def parse_kv(line: str) -> dict[str, str]:
    return dict(re.findall(r'([^\s=]+)=("[^"]*"|\S+)', line))


def run_axion(args: list[str], journal_dir: Path) -> str:
    env = dict(os.environ, AXION_JOURNAL_DIR=str(journal_dir))
    proc = subprocess.run([AXION, *args], cwd=ROOT, env=env, capture_output=True, text=True, check=True)
    return proc.stdout


def check_somatic_differentiation(checkpoint: Path, workdir: Path) -> None:
    # Keep the evolved division and budding rules. Make every differentiation rule
    # produce structural tissue, then redevelop the population through the public CLI.
    data = bytearray(checkpoint.read_bytes())
    header = struct.Struct("<8sIII")
    magic, population, _, _ = header.unpack_from(data)
    assert magic == b"AXGEN016"
    genome_bytes, rule_bytes, max_rules = 1568, 16, 96
    for i in range(population):
        start = header.size + i * genome_bytes
        for offset in range(start, start + rule_bytes * max_rules, rule_bytes):
            if data[offset + 6] == 2:  # CARule.opcode == OP_DIFF
                data[offset + 8] = 2  # CARule.arg_a = TK_STRUCT
    fixture = workdir / "structural.gen"
    fixture.write_bytes(data)
    output = run_axion(["genesis", "inspect", "--load", str(fixture)], workdir / "structural-journal")
    row = next(parse_kv(line) for line in output.splitlines() if line.startswith("genesis_inspect="))
    assert int(row["max_areas"]) > 1, f"interior somatic tissue was discarded: {row}"
    assert float(row["mean_neurons"]) == 0.0, f"non-neural DNA produced neurons: {row}"


def check_checkpoint_errors(checkpoint: Path, workdir: Path) -> None:
    data = checkpoint.read_bytes()
    _, pop, _, _ = struct.unpack_from("<8sIII", data)
    truncated = workdir / "truncated.gen"
    truncated.write_bytes(data[:-1])
    dead = workdir / "extinct.gen"
    end_of_genomes = 20 + pop * 1568
    dead.write_bytes(data[:end_of_genomes] + bytes(len(data) - end_of_genomes))
    cases = [(["inspect", "--load", str(truncated)], "checkpoint length"),
             (["evolve", "--world", "257"], "--world must be"),
             (["evolve", "--ticks", "1000001", "--load", str(dead)], "no living founders"),
             (["probe", "--load", str(dead)], "no living"),
             (["converse", "--load", str(dead)], "no living")]
    journal = workdir / "metrics-only-journal"
    for args, message in cases:
        proc = subprocess.run([AXION, "genesis", *args, "--metrics-only"], capture_output=True, text=True,
                              env=dict(os.environ, AXION_JOURNAL_DIR=str(journal)))
        assert proc.returncode != 0 and message in proc.stderr, (args, proc.stderr)
    result = run_axion(["genesis", "inspect", "--load", str(dead), "--metrics-only"], journal)
    row = next(parse_kv(line) for line in result.splitlines() if line.startswith("genesis_inspect="))
    assert int(row["alive"]) == 0 and float(row["mean_areas"]) == 0.0, row
    assert not journal.exists(), "metrics-only mode wrote a journal"


def check_growth_cone_compartment(checkpoint: Path, workdir: Path) -> None:
    data = bytearray(checkpoint.read_bytes())
    _, pop, _, _ = struct.unpack_from("<8sIII", data)
    for i in range(pop):
        start = 20 + i * 1568
        for rule in range(start, start + 16 * 96, 16):
            if data[rule + 6] == 3:  # OP_GROWTH_CONE
                data[rule + 9] |= 0x20  # Every projection requests the apical compartment.
                data[rule + 14:rule + 16] = b"\0\0"  # No affinity restriction in this fixture.
    fixture = workdir / "apical.gen"
    fixture.write_bytes(data)
    out = run_axion(["genesis", "inspect", "--load", str(fixture)], workdir / "projection-journal")
    stats = next(parse_kv(line) for line in out.splitlines() if line.startswith("genesis_brain_stats="))
    assert int(stats["apical_syn"]) > 0 and int(stats["basal_syn"]) == 0, stats


def check_extinction_horizon(workdir: Path) -> None:
    # A single founder with neutral morphogen rules exhausts its reserve in this ocean.
    genome = bytearray(1568)
    for rule in range(8):
        genome[rule * 16 + 6] = 1  # OP_SIGNAL with zero secretion
    genome[1562] = 15  # Highest inherited reproduction reserve
    genome[1564:] = bytes([8, 1, 8, 2])
    fixture = workdir / "single-cell.gen"
    fixture.write_bytes(struct.pack("<8sIII", b"AXGEN016", 1, 0, 77) + genome)
    checkpoint = workdir / "extinct-endpoint.gen"
    journal = workdir / "extinction-journal"
    args = ["genesis", "evolve", "--world", "256", "--pop", "64", "--ticks", "4096", "--seed", "77", "--load", str(fixture)]
    def summary(output):
        return next(parse_kv(line) for line in output.splitlines() if line.startswith("genesis_summary="))
    early = run_axion([*args, "--stop-on-extinction", "--controls", "--save", str(checkpoint)], journal)
    selected = summary(early)
    completed = int(selected["ticks"])
    assert 0 < completed < 4096 and int(selected["requested_ticks"]) == 4096 and int(selected["alive"]) == 0
    assert int(selected["founders"]) + int(selected["births"]) == int(selected["deaths"])
    assert struct.unpack_from("<8sIII", checkpoint.read_bytes())[2] == completed
    assert max(int(parse_kv(l)["genesis_tick"]) for l in early.splitlines() if l.startswith("genesis_tick=")) == completed
    drift = next(parse_kv(l) for l in early.splitlines() if l.startswith("genesis_drift="))
    if int(drift["ticks"]) < 4096:
        assert int(drift["alive"]) == 0
    brief = json.loads(next((journal / "runs").glob("*/summary.json")).read_text())
    assert brief["family"] == "Living organisms" and "4,096 requested ticks" in brief["subtitle"]
    full = summary(run_axion([*args, "--metrics-only"], journal))
    assert int(full["ticks"]) == 4096 and full["alive"] == selected["alive"] and full["deaths"] == selected["deaths"]
    rescued = summary(run_axion([*args, "--stop-on-extinction", "--rescue", "--metrics-only"], journal))
    assert int(rescued["ticks"]) == 4096 and int(rescued["rescues"]) > 0
    scout = subprocess.check_output(
        [sys.executable, str(ROOT / "tools/genesis_ab.py"), "--load", str(fixture), "--world", "256", "--pop", "64",
         "--ticks", "32", "--seeds", "77", "--skip-controls"], cwd=ROOT, text=True)
    probe_summary = next(line for line in scout.splitlines() if line.startswith("Probes:"))
    assert "Q&A=n/a/n/a (0 seeds)" in probe_summary and "Peer=n/a" in probe_summary, probe_summary


def check_population_screen(checkpoint: Path, workdir: Path) -> None:
    # The only gland-bearing founder lies beyond both historical screening cutoffs.
    dna = checkpoint.read_bytes()[20:20 + 1568]
    def differentiated(tissue):
        genome = bytearray(dna)
        for offset in range(0, 16 * 96, 16):
            if genome[offset + 6] == 2:
                genome[offset + 8] = tissue
        return bytes(genome)
    rare = workdir / "rare-emitter.gen"
    rare.write_bytes(struct.pack("<8sIII", b"AXGEN016", 513, 0, 77) + differentiated(2) * 512 + differentiated(8))
    report = workdir / "screen-journal"
    probe = run_axion(["genesis", "probe", "--load", str(rare)], report)
    census = next(parse_kv(l) for l in probe.splitlines() if l.startswith("genesis_cohort_screen="))
    assert int(census["founders"]) == 513 and int(census["glands"]) == 1 and int(census["ears_and_glands"]) == 0, census
    qa = next(parse_kv(l) for l in probe.splitlines() if l.startswith("genesis_probe=vocal_qa_grounding "))
    assert int(qa["eligible"]) == 0 and int(qa["vocalists"]) == 1, qa
    brief = json.loads(next((report / "runs").glob("*/summary.json")).read_text())
    assert dict(brief["stats"])["Spoken Q&A"] == "no subjects"
    conversation = run_axion(["genesis", "converse", "--load", str(rare), "--script", "step 1", "--metrics-only"], report)
    choice = next(parse_kv(l) for l in conversation.splitlines() if l.startswith("genesis_converse=ready"))
    assert int(choice["specimen_idx"]) == 512, choice


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="axion-genesis-test-") as td:
        tdir = Path(td)
        jdir = tdir / "journal"
        ckpt = tdir / "colony.gen"

        # 1. Blackwell SM 12.0 Hardware Benchmark: zero register spill, 4 B/synapse, fast throughput
        out_bench = run_axion(["genesis", "bench", "--pop", "512", "--substeps", "128", "--repeats", "3"], jdir)
        b_rows = {parse_kv(l)["genesis_bench"]: parse_kv(l) for l in out_bench.splitlines() if l.startswith("genesis_bench=")}
        for k in ("snn_inference", "snn_plastic", "world_physics", "ca_morphogenesis", "coupled_alife"):
            assert k in b_rows, f"missing benchmark line {k}\n{out_bench}"

        inf = b_rows["snn_inference"]
        pla = b_rows["snn_plastic"]
        wld = b_rows["world_physics"]
        dev = b_rows["ca_morphogenesis"]
        cpl = b_rows["coupled_alife"]

        video_map = b_rows["video_map"]
        assert video_map["viewport"] == "768x768" and int(video_map["host_bytes"]) == 768 * 768 * 4, video_map
        assert float(video_map["render_download_us"]) > 0.0, video_map
        assert int(inf["bytes_per_synapse"]) == 4, f"expected 4 B/synapse, got {inf}"
        assert int(inf["local_B"]) == 0, f"non-zero register spill in SNN inference: {inf}"
        assert int(pla["local_B"]) == 0, f"non-zero register spill in SNN plastic: {pla}"
        assert int(wld["local_B"]) == 0, f"non-zero register spill in world physics: {wld}"
        assert int(dev["local_B"]) == 0, f"non-zero register spill in CA morphogenesis: {dev}"
        assert int(cpl["brain_local_B"]) == 0, f"non-zero register spill in multi-area brain kernel: {cpl}"
        assert float(inf["Gsyn_ops/s"]) > 10.0, f"unexpectedly low SNN inference throughput: {inf}"
        assert float(pla["Gsyn_ops/s"]) > 2.0, f"unexpectedly low plastic SNN throughput: {pla}"
        assert int(pla["edits"]) > 0, f"expected active plastic edits in bench: {pla}"
        assert float(wld["Mcells/s"]) > 20.0, f"unexpectedly slow world physics: {wld}"
        assert float(cpl["ticks/s"]) > 50.0, f"unexpectedly slow coupled ALife: {cpl}"

        # Verify single consolidated infographic output (ONLY runs/<run>/infographic.webp, NO top-level *.webp!)
        runs = sorted((jdir / "runs").glob("*-genesis"))
        assert len(runs) == 1, f"expected 1 genesis journal entry, got {runs}"
        assert (runs[0] / "infographic.webp").stat().st_size > 15000, "bench infographic.webp too small"
        assert not (runs[0] / "plate.webp").exists(), "legacy plate.webp should not be written"
        assert not list(jdir.glob("*.webp")), f"unexpected top-level journal/*.webp files: {list(jdir.glob('*.webp'))}"

        # 2. Embodied Evolution + Paired Drift & Physical Lesion Controls + Checkpoint Save
        out_evo = run_axion(
            ["genesis", "evolve", "--pop", "256", "--ticks", "600", "--seed", "77", "--controls", "--material-budget", "--save", str(ckpt)],
            jdir,
        )
        sum_lines = [parse_kv(l) for l in out_evo.splitlines() if l.startswith("genesis_summary=")]
        assert sum_lines, f"missing genesis_summary\n{out_evo}"
        s = sum_lines[-1]
        stocks = {(row["arm"], row["genesis_material"]): row for row in
                  map(parse_kv, (line for line in out_evo.splitlines() if line.startswith("genesis_material=")))}
        for arm in ("select", "drift"):
            start, hatch, end = (stocks[arm, when] for when in ("initial", "hatched", "end"))
            assert float(start["tissue"]) == 0 and float(hatch["tissue"]) > 0, hatch
            assert abs(float(hatch["delta"])) < 1e-5, hatch
            assert abs(float(end["delta"])) < float(start["total"]) * 2e-7, end
        assert int(s["alive"]) >= 16, f"population collapsed: {s}"
        assert int(s["births"]) >= 20, f"expected real natural births: {s}"
        assert int(s["max_gen"]) >= 2, f"expected multi-generational evolution: {s}"
        assert int(s["species"]) >= 4, f"expected morphological diversity: {s}"
        assert int(s["spikes"]) > 100000, f"expected real spiking activity: {s}"
        assert int(s["edits"]) > 1000, f"expected real within-lifetime STDP edits: {s}"
        assert int(s["founders"]) + int(s["births"]) + int(s["rescues"]) - int(s["deaths"]) == int(s["alive"]), s
        assert any(l.startswith("genesis_map_row=0") for l in out_evo.splitlines()), "missing world map snapshot"
        assert any(l.startswith("genesis_embryo=step0") for l in out_evo.splitlines()), "missing embryogenesis trace"
        assert any(l.startswith("genesis_brain_nodes=") for l in out_evo.splitlines()), "missing brain architecture trace"

        ctrl_rows = {parse_kv(l)["genesis_control"]: parse_kv(l) for l in out_evo.splitlines() if l.startswith("genesis_control=")}
        for arm in ("evolved_intact", "evolved_frozen", "evolved_no_apical", "evolved_zero_delay", "evolved_no_neuromod", "evolved_blind", "evolved_deaf", "drift_unselected"):
            assert arm in ctrl_rows, f"missing control arm {arm}"
        assert int(ctrl_rows["evolved_frozen"]["edits"]) == 0, f"frozen arm must have 0 plastic edits: {ctrl_rows['evolved_frozen']}"
        assert int(ctrl_rows["evolved_intact"]["edits"]) > 0, f"intact arm must have >0 plastic edits: {ctrl_rows['evolved_intact']}"
        assert ckpt.is_file() and ckpt.stat().st_size > 1024, "checkpoint not written"
        check_somatic_differentiation(ckpt, tdir)
        check_growth_cone_compartment(ckpt, tdir)
        check_checkpoint_errors(ckpt, tdir)
        check_extinction_horizon(tdir)
        check_population_screen(ckpt, tdir)

        # 3. Continuous Multi-Epoch --load Resume + Inspect Round-Trip
        ckpt2 = tdir / "colony_epoch2.gen"
        out_res = run_axion(
            ["genesis", "evolve", "--load", str(ckpt), "--pop", "256", "--ticks", "300", "--seed", "79", "--challenge", "1", "--save", str(ckpt2)],
            jdir,
        )
        res_sum = [parse_kv(l) for l in out_res.splitlines() if l.startswith("genesis_summary=")]
        assert res_sum and int(res_sum[-1]["max_gen"]) >= int(s["max_gen"]), f"resume did not advance generations: {res_sum}"

        out_insp = run_axion(["genesis", "inspect", "--load", str(ckpt2)], jdir)
        insp_lines = [parse_kv(l) for l in out_insp.splitlines() if l.startswith("genesis_inspect=")]
        assert insp_lines and int(insp_lines[-1]["alive"]) == int(res_sum[-1]["alive"]), f"inspect mismatch: {insp_lines} vs {res_sum}"
        assert any(l.startswith("genesis_embryo=step9") for l in out_insp.splitlines()), "inspect missing embryo"

        # 4. Non-LLM Grounded Cognitive Probe (10 Assays) & Live 3-Band Compositional Converse Interface
        out_probe = run_axion(["genesis", "probe", "--load", str(ckpt2), "--ticks", "240", "--seed", "101"], jdir)
        prows = {parse_kv(l)["genesis_probe"]: parse_kv(l) for l in out_probe.splitlines() if l.startswith("genesis_probe=")}
        for pk in ("reversal_learning", "working_memory", "agency_language", "acoustic_dialogue_learning", "temporal_sequence_learning", "compositional_3band_binding", "predictive_mmn", "zeroshot_compositional_transfer", "vocal_qa_grounding"):
            assert pk in prows, f"missing probe row {pk}\n{out_probe}"

        out_conv = run_axion(["genesis", "converse", "--load", str(ckpt2), "--group", "2", "--script", "v0,v2,ask_01,teach_qa_01_v2,ask_10,teach_qa_10_v0"], jdir)
        assert any(l.startswith("genesis_converse=ready") for l in out_conv.splitlines()), f"converse not ready:\n{out_conv}"
        assert len([l for l in out_conv.splitlines() if l.startswith("genesis_turn=")]) == 6, f"unexpected converse turns:\n{out_conv}"

        runs = sorted((jdir / "runs").glob("*-genesis"))
        assert len(runs) == 6, f"expected 6 genesis journal entries, got {len(runs)}"
        for rdir in runs:
            assert (rdir / "infographic.webp").stat().st_size > 15000, f"infographic too small in {rdir}"
            assert not (rdir / "plate.webp").exists(), f"unexpected legacy plate.webp in {rdir}"
            assert not (rdir / "creature-card.webp").exists(), f"unexpected creature-card in {rdir}"
        assert not list(jdir.glob("*.webp")), f"unexpected top-level journal/*.webp files: {list(jdir.glob('*.webp'))}"

        print(
            f"OK genesis: infer={inf['Gsyn_ops/s']} GSynOps/s (spill={inf['local_B']}B), "
            f"plastic={pla['Gsyn_ops/s']} GSynOps/s, world={wld['step_us']}us, "
            f"coupled={cpl['ticks/s']} ticks/s, evo_births={s['births']}, max_gen={s['max_gen']}, "
            f"intact_E={ctrl_rows['evolved_intact']['energy']} vs drift_E={ctrl_rows['drift_unselected']['energy']}"
        )


if __name__ == "__main__":
    main()
