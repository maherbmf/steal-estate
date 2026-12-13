"""Reads the logs of one network test: results, script errors and state-hash agreement."""
import pathlib
import re
import sys


def main(folder: str) -> int:
    hashes: dict[int, dict[str, str]] = {}
    failed = False
    for log in sorted(pathlib.Path(folder).glob("*.log")):
        text = log.read_text(encoding="utf-8", errors="replace")
        result = re.search(r"^RESULT (.*)$", text, re.M)
        summary = re.search(r"SUMMARY (.*)$", text, re.M)
        print(f"  {log.stem}: {result.group(1) if result else 'no result'}  [{summary.group(1) if summary else ''}]")
        failed |= result is None or result.group(1) != "ok"
        # ENet prints this when a message is queued for a peer that has just hung up: harmless.
        errors = [line for line in text.splitlines() if re.match(r"\s*(SCRIPT ERROR|ERROR)\b", line)
                  and "Unable to send packet on channel 0, max channels: 0" not in line]
        for line in errors[:5]:
            print("     " + line.strip())
        failed |= bool(errors)
        for rev, value in re.findall(r"HASH (\d+) (\d+)", text):
            hashes.setdefault(int(rev), {})[log.stem] = value
    compared = [rev for rev, seen in hashes.items() if len(seen) > 1]
    different = [rev for rev in compared if len(set(hashes[rev].values())) > 1]
    print(f"  state versions compared: {len(compared)}, different: {len(different)}")
    if different:
        print(f"     first mismatch at version {min(different)}: {hashes[min(different)]}")
    return 1 if failed or different else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
