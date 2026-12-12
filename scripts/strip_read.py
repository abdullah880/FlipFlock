import re
import sys


def strip_file(src_path: str, dst_path: str) -> int:
    out = []
    with open(src_path, encoding="utf-8") as fh:
        for line in fh.read().split("\n"):
            m = re.match(r"^\s*\d+\u2192(.*)$", line)
            if m is not None:
                out.append(m.group(1))
            elif line == "":
                continue  # trailing blank artifact of split
            else:
                out.append(line)
    data = "\n".join(out)
    if not data.endswith("\n"):
        data += "\n"
    with open(dst_path, "w", encoding="utf-8", newline="") as fh:
        fh.write(data)
    return len(data.split("\n"))


if __name__ == "__main__":
    src, dst, target = sys.argv[1], sys.argv[2], sys.argv[3]
    lines = strip_file(src, dst)
    with open(dst, "rb") as a, open(target, "rb") as b:
        same = a.read() == b.read()
    print(f"stripped {dst}: {lines} lines; byte-identical to {target}: {same}")
