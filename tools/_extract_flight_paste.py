#!/usr/bin/env python3
import json
from pathlib import Path

path = Path(
    "/mnt/c/Users/USER/.cursor/projects/c-Users-logan-CubeSAT-radsat-linux/"
    "agent-transcripts/b5b4f6f1-8b36-4be0-885c-980c240d6f7a/"
    "b5b4f6f1-8b36-4be0-885c-980c240d6f7a.jsonl"
)
out = Path("/mnt/c/Users/USER/CubeSAT/radsat-linux/package/kubos/_flight_paste.toml")

needle = "uplink_aes_key = "
with path.open(encoding="utf-8", errors="replace") as f:
    for i, line in enumerate(f, 1):
        if "REMOVED" not in line:
            continue
        if '"role":"user"' not in line and '"role": "user"' not in line:
            # still try
            pass
        obj = json.loads(line)
        content = obj.get("message", {}).get("content", [])
        texts = []
        for c in content:
            if isinstance(c, dict) and c.get("type") == "text":
                texts.append(c.get("text", ""))
            elif isinstance(c, str):
                texts.append(c)
        text = "\n".join(texts)
        if needle not in text or "[analog-ic-service]" not in text:
            continue
        idx = text.find("[analog-ic-service]")
        # Prefer ending at closing user_query if present, else take a large chunk
        end = text.find("</user_query>", idx)
        chunk = text[idx : end if end > 0 else None]
        # If assistant echoed it, skip; want the full paste
        if "nmp_user_key" not in chunk and "nmp_radio_key" not in chunk:
            # maybe truncated in search - keep looking
            if len(chunk) < 500:
                continue
        out.write_text(chunk, encoding="utf-8", newline="\n")
        print(f"wrote {out} from jsonl line {i}, bytes={out.stat().st_size}")
        print("---HEAD---")
        print(chunk[:600])
        print("---AES/NMP---")
        for ln in chunk.splitlines():
            if any(k in ln for k in ("uplink_crypto", "uplink_aes", "nmp_")):
                print(ln)
        print("---TAIL---")
        print("\n".join(chunk.splitlines()[-30:]))
        break
else:
    raise SystemExit("flight paste not found")
