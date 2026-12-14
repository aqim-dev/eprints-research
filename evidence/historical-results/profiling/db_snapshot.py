import json
import os
import sys
import time
from pathlib import Path

pid = int(sys.argv[1])
proc = Path(f"/proc/{pid}")

# Correctly handle process names enclosed in parentheses.
stat = (proc / "stat").read_text()
fields = stat[stat.rfind(")") + 2:].split()

ticks = os.sysconf("SC_CLK_TCK")

result = {
    "pid": pid,
    "timestamp_ns": time.monotonic_ns(),
    "starttime_ticks": int(fields[19]),
    "user_cpu_seconds": int(fields[11]) / ticks,
    "sys_cpu_seconds": int(fields[12]) / ticks,
    "minor_faults": int(fields[7]),
    "major_faults": int(fields[9]),
}

for line in (proc / "status").read_text().splitlines():
    key, _, value = line.partition(":")

    if key in (
        "VmRSS",
        "VmHWM",
        "VmSize",
        "Threads",
        "voluntary_ctxt_switches",
        "nonvoluntary_ctxt_switches",
    ):
        result[key] = int(value.split()[0])

for line in (proc / "io").read_text().splitlines():
    key, value = line.split(":", 1)
    result[key] = int(value.strip())

print(json.dumps(result, sort_keys=True, indent=2))
