#!/usr/bin/env python3
"""Offline validation for infra/litellm/config.yaml (T-P1-02).

Asserts the YAML parses, every routed model carries the mandatory
`x-opencode-session` header, and no secret literals are committed. Run from
any directory: `python3 infra/litellm/test_config.py`.
"""

from pathlib import Path
import sys

EXPECTED_MODELS = {
    "subq-savant-1.4-free",
    "deepseek-v4.1-flash",
    "glm-5.3-flash",
    "kimi-k3",
    "qwen3.8-max",
    "glm-5.3",
}
SESSION_HEADER = "x-opencode-session"
SESSION_VALUE = "lifeos-system2"


def main() -> int:
    config_path = Path(__file__).with_name("config.yaml")
    text = config_path.read_text(encoding="utf-8")
    try:
        import yaml
    except ImportError:
        print("PyYAML is required to run this config test", file=sys.stderr)
        return 2

    data = yaml.safe_load(text)
    models = data.get("model_list") or []
    assert len(models) == len(EXPECTED_MODELS), (
        f"expected {len(EXPECTED_MODELS)} models, found {len(models)}"
    )

    seen = set()
    for entry in models:
        name = entry.get("model_name")
        params = entry.get("litellm_params") or {}
        headers = params.get("extra_headers") or {}
        assert headers.get(SESSION_HEADER) == SESSION_VALUE, (
            f"model {name!r} is missing extra_headers.{SESSION_HEADER}={SESSION_VALUE}"
        )
        seen.add(name)
    assert seen == EXPECTED_MODELS, f"unexpected model set: {sorted(seen)}"

    master_key = (data.get("general_settings") or {}).get("master_key")
    assert master_key == "os.environ/LITELLM_MASTER_KEY", (
        "master_key must reference os.environ/LITELLM_MASTER_KEY"
    )
    assert "OPENCODE_GO_API_KEY" in text
    assert "sk-" not in text, "config must not contain secret literals"

    print("infra/litellm/config.yaml valid: all models carry the session header")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
