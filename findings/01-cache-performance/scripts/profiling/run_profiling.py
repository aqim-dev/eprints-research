import csv
import json
import math
import os
import random
import subprocess
import hashlib
import signal
from pathlib import Path
from itertools import product

ROOT = Path("/workspaces/eprints3.5")
RESULTS = Path("/workspaces/eprints-benchmark-results")
OUT = RESULTS / "profiling"
SOURCE = ROOT / "perl_lib/EPrints/Database/mysql.pm"

os.chdir(ROOT)

def command(args, **kwargs):
    return subprocess.check_output(
        args, text=True, **kwargs
    ).strip()

def sha256(data):
    return hashlib.sha256(data).hexdigest()

def interrupted(signum, frame):
    raise KeyboardInterrupt

signal.signal(signal.SIGTERM, interrupted)

assert not command(["git", "status", "--porcelain"]), \
    "Git working tree is not clean"

original = SOURCE.read_bytes()

expected_hash = (
    RESULTS / "optimized_sha256.txt"
).read_text().split()[0]

assert sha256(original) == expected_hash

baseline_commit = (
    RESULTS / "baseline_commit.txt"
).read_text().strip()

baseline = subprocess.check_output([
    "git", "show",
    f"{baseline_commit}:perl_lib/EPrints/Database/mysql.pm"
])

old = b"my $batch_size = 500;"

assert original.count(old) == 1

experimental = original.replace(
    old,
    b"my $batch_size = "
    b"$ENV{EPRINTS_BENCHMARK_BATCH_SIZE} // 500;"
)

databases = {
    "mariadb": {
        "repo": "epbench",
        "pid": int(command(["pgrep", "-x", "mariadbd"])),
        "perl_args": []
    },
    "mysql84": {
        "repo": "epbench84",
        "pid": int(command([
            "docker", "inspect", "-f",
            "{{.State.Pid}}", "eprints-mysql84"
        ])),
        "perl_args": [
            "-I/workspaces/eprints-mysql84-local",
            "-MBenchmarkTLS"
        ]
    }
}

configs = ["baseline", "1", "500", "1000", "2000"]
sizes = [2834, 10000, 100000]

experiments = list(product(
    databases, configs, sizes, range(1, 6)
))

random.Random(20261214).shuffle(experiments)

if "--pilot" in __import__("sys").argv:
    experiments = [
        ("mariadb", "baseline", 2834, 1),
        ("mariadb", "500", 2834, 1),
        ("mysql84", "baseline", 2834, 1),
        ("mysql84", "2000", 2834, 1)
    ]
    output_dir = OUT / "controller_pilot"
else:
    output_dir = OUT / "full"

output_dir.mkdir(parents=True, exist_ok=False)

def snapshot(pid):
    return json.loads(command([
        "sudo", "-n", "python3",
        str(OUT / "db_snapshot.py"),
        str(pid)
    ]))

def parse_time(path):
    result = {}

    fields = {
        "User time (seconds)": "process_user_cpu_s",
        "System time (seconds)": "process_sys_cpu_s",
        "Maximum resident set size (kbytes)": "process_peak_rss_kb",
        "Voluntary context switches": "process_voluntary_switches",
        "Involuntary context switches": "process_involuntary_switches",
        "Major (requiring I/O) page faults": "process_major_faults",
        "Minor (reclaiming a frame) page faults": "process_minor_faults",
        "File system inputs": "process_fs_inputs",
        "File system outputs": "process_fs_outputs",
        "Swaps": "process_swaps",
        "Exit status": "process_exit_status"
    }

    for line in path.read_text().splitlines():
        key, _, value = line.strip().partition(":")

        if key in fields:
            result[fields[key]] = float(value.strip())

    assert len(result) == len(fields)
    assert result["process_exit_status"] == 0

    return result

try:
    with (output_dir / "results.csv").open("w") as csvfile:
        writer = None

        for index, (db, config, size, run) in enumerate(
            experiments, 1
        ):
            info = databases[db]

            if config == "baseline":
                SOURCE.write_bytes(baseline)
            elif config == "500":
                SOURCE.write_bytes(original)
            else:
                SOURCE.write_bytes(experimental)

            env = os.environ.copy()
            env["IGNORE_UNKNOWN_ARCHIVE"] = "1"
            env["BENCHMARK_REPO"] = info["repo"]
            env["LC_ALL"] = "C"

            env.pop("EPRINTS_BENCHMARK_BATCH_SIZE", None)

            if config != "baseline":
                env["EPRINTS_BENCHMARK_BATCH_SIZE"] = config

            name = f"{db}_{config}_{size}_{run}"

            timefile = output_dir / f"{name}.time.txt"
            stderrfile = output_dir / f"{name}.stderr.txt"

            before = snapshot(info["pid"])

            with stderrfile.open("w") as err:
                proc = subprocess.run([
                    "/usr/bin/time", "-v",
                    "-o", str(timefile),
                    "perl", "-Iperl_lib",
                    *info["perl_args"],
                    str(OUT / "profile_cache.pl"),
                    str(size)
                ],
                    env=env,
                    text=True,
                    stdout=subprocess.PIPE,
                    stderr=err,
                    stdin=subprocess.DEVNULL,
                    check=True
                )

            after = snapshot(info["pid"])

            assert before["starttime_ticks"] == \
                   after["starttime_ticks"], \
                   "Database process restarted"

            result = json.loads(proc.stdout)

            expected_inserts = (
                size if config == "baseline"
                else math.ceil(size / int(config))
            )

            assert result["verified"] == "PASS"
            assert result["records"] == size
            assert result["repository"] == info["repo"]
            assert result["inserts"] == expected_inserts

            result.update({
                "database": db,
                "configuration": config,
                "run": run,
                "execution_order": index,
                "source_sha256": sha256(SOURCE.read_bytes())
            })

            result.update(parse_time(timefile))

            for key in [
                "user_cpu_seconds",
                "sys_cpu_seconds",
                "read_bytes",
                "write_bytes",
                "cancelled_write_bytes",
                "syscr",
                "syscw",
                "minor_faults",
                "major_faults"
            ]:
                result[f"db_delta_{key}"] = \
                    after[key] - before[key]

            result["db_rss_before_kb"] = before["VmRSS"]
            result["db_rss_after_kb"] = after["VmRSS"]

            result["db_hwm_before_kb"] = before["VmHWM"]
            result["db_hwm_after_kb"] = after["VmHWM"]

            result["db_measurement_window_s"] = (
                after["timestamp_ns"] -
                before["timestamp_ns"]
            ) / 1e9

            raw = {
                "result": result,
                "database_before": before,
                "database_after": after
            }

            (output_dir / f"{name}.json").write_text(
                json.dumps(raw, indent=2)
            )

            if writer is None:
                writer = csv.DictWriter(
                    csvfile, fieldnames=list(result)
                )
                writer.writeheader()

            writer.writerow(result)
            csvfile.flush()

            print(
                f"[{index}/{len(experiments)}] "
                f"{db:8} config={config:8} "
                f"records={size:6} run={run} "
                f"time={result['elapsed_seconds']:.6f}s "
                f"PASS",
                flush=True
            )

finally:
    SOURCE.write_bytes(original)

    assert sha256(SOURCE.read_bytes()) == expected_hash

    print("Optimized source restored and verified.")

print("All profiling experiments completed.")
