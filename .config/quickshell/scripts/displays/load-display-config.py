#!/usr/bin/env python3

import json
import re
import sys
from pathlib import Path

CONFIG_PATH = (
    Path.home()
    / ".config"
    / "niri"
    / "generated-display-config.kdl"
)

TRANSFORM_MAP = {
    "Normal": "normal",
    "90": "90",
    "180": "180",
    "270": "270",
    "Flipped": "flipped",
    "Flipped90": "flipped-90",
    "Flipped180": "flipped-180",
    "Flipped270": "flipped-270",
}

def build_monitor_name(output: dict) -> str:
    # Build niri-formatted monitor name: '<make> <model> <serial>'
    keys = ("make", "model", "serial")
    return " ".join(output.get(k) or "Unknown" for k in keys)


def format_refresh(millihz: int) -> str:
    return f"{millihz / 1000:.3f}".rstrip("0").rstrip(".")
    
def runtime_output_to_config(output):
    logical = output.get("logical")
    current_mode = output.get("current_mode")

    # Output is disabled ('off')
    if logical is None or current_mode is None:
        return {
            "monitorName": build_monitor_name(output),
            "off": True,
        }

    mode = output["modes"][current_mode]
    raw_transform = logical["transform"]
    return {
        "monitorName": build_monitor_name(output),
        "off": False,
        "mode": f'{mode["width"]}x{mode["height"]}@{format_refresh(mode["refresh_rate"])}',
        # for active monitors, build the list of modes
        "modes": [f'{m["width"]}x{m["height"]}@{format_refresh(m["refresh_rate"])}' for m in output["modes"]],
        "scale": logical["scale"],
        "transform": TRANSFORM_MAP.get(raw_transform, raw_transform.lower()),
        "x": logical["x"],
        "y": logical["y"]
    }


def load_existing_config():
    outputs = {}

    if not CONFIG_PATH.exists():
        return outputs

    # read the whole file
    content = CONFIG_PATH.read_text()

    # each output starts with line 'output <monitor name>' and config enclosed in {}
    block_pattern = re.compile(
        r'output\s+"([^"]+)"\s*\{(.*?)\}',
        re.DOTALL
    )

    for match in block_pattern.finditer(content):
        monitor_name = match.group(1)
        body = match.group(2)
        
        is_off = bool(re.search(r"(?m)^\s*off\b", body))
        # add name

        config = {
            "monitorName": monitor_name,
            "off": is_off,
        }

        # add mode (resolution@refreshrate)
        if mode_match := re.search(r'mode\s+"([^"]+)"', body):
            config["mode"] = mode_match.group(1)
        
        # add scale
        if scale_match := re.search(r"scale\s+([\d.]+)", body):
            config["scale"] = float(scale_match.group(1))
        
        # add transform 
        if transform_match := re.search(r'transform\s+"([^"]+)"', body):
            config["transform"] = transform_match.group(1)

        # add position
        if pos_match := re.search(r"(?m)^\s*position\b(.*)$", body):
            pos_line = pos_match.group(1)
            x_match = re.search(r"\bx=(-?\d+)", pos_line)
            y_match = re.search(r"\by=(-?\d+)", pos_line)
            if x_match and y_match:
                config["x"] = int(x_match.group(1))
                config["y"] = int(y_match.group(1))

        outputs[monitor_name] = config

    return outputs

def merge_with_runtime(existing_configs: dict, runtime_outputs: dict) -> dict:
    merged = {
        name: {**cfg, "active": False} # assume all monitors from file are not active
        for name, cfg in existing_configs.items()
    }

    for output in runtime_outputs.values():
        runtime_config = runtime_output_to_config(output)
        monitor_name = runtime_config["monitorName"]

        if monitor_name in merged:
            merged[monitor_name]["active"] = True # if monitor running, make it active but load old config

        else:
            merged[monitor_name] = {**runtime_config, "active": True} # load the new config taken from niri runtime

        # add running monitor modes
        if not runtime_config["off"] and "modes" in runtime_config:
            merged[monitor_name]["modes"] = runtime_config["modes"]

    return merged


def main():
    existing_configs = load_existing_config()

    if len(sys.argv) > 1 and sys.argv[1] == "merge":
        try:
            runtime_outputs = json.load(sys.stdin)
            if not isinstance(runtime_outputs, dict):
                raise ValueError("Expected JSON object keyed by connector name")
        except Exception as e:
            print(
                json.dumps({
                    "error": f"Failed to parse runtime outputs: {e}"
                })
            )
            sys.exit(1)

        merged = merge_with_runtime(
            existing_configs,
            runtime_outputs
        )

        print(json.dumps(merged))
        return

    print(json.dumps(existing_configs))


if __name__ == "__main__":
    main()