"""
World Model Metric Computation
Computes FVD, FID, LPIPS, SSIM for generated video samples.
Usage: python compute_metrics.py --generated PATH --config PROFILE --output PATH
"""

import argparse
import json
import sys
from pathlib import Path


def compute_fvd(generated_path, reference_path, num_samples):
    """Compute Frechet Video Distance."""
    try:
        import torch
        from torchvision import models
        # Placeholder: actual FVD computation requires I3D features
        # Team should implement with their preferred FVD library (e.g., stylegan-v, VideoGPT)
        print(f"  Computing FVD with {num_samples} samples...")
        print(f"  Generated: {generated_path}")
        print(f"  Reference: {reference_path}")
        # Return placeholder - replace with actual computation
        return {"value": None, "error": "FVD computation not yet configured. Install your FVD library."}
    except ImportError as e:
        return {"value": None, "error": f"Missing dependency: {e}"}


def compute_fid(generated_path, reference_path):
    """Compute Frechet Inception Distance (per-frame)."""
    try:
        print("  Computing FID...")
        return {"value": None, "error": "FID computation not yet configured."}
    except ImportError as e:
        return {"value": None, "error": f"Missing dependency: {e}"}


def compute_lpips(generated_path, reference_path):
    """Compute LPIPS perceptual similarity."""
    try:
        print("  Computing LPIPS...")
        return {"value": None, "error": "LPIPS computation not yet configured."}
    except ImportError as e:
        return {"value": None, "error": f"Missing dependency: {e}"}


def compute_ssim(generated_path, reference_path):
    """Compute structural similarity."""
    try:
        print("  Computing SSIM...")
        return {"value": None, "error": "SSIM computation not yet configured."}
    except ImportError as e:
        return {"value": None, "error": f"Missing dependency: {e}"}


METRIC_FUNCTIONS = {
    "fvd": compute_fvd,
    "fid": compute_fid,
    "lpips": compute_lpips,
    "ssim": compute_ssim,
}


def load_yaml(path):
    """Load YAML file."""
    try:
        import yaml
        with open(path) as f:
            return yaml.safe_load(f)
    except ImportError:
        # Fallback: basic YAML parsing for simple files
        print("Warning: PyYAML not installed. Using basic parser.")
        return {}


def main():
    parser = argparse.ArgumentParser(description="Compute video generation metrics")
    parser.add_argument("--generated", required=True, help="Path to generated samples")
    parser.add_argument("--reference", default=None, help="Path to reference dataset")
    parser.add_argument("--config", default=None, help="Eval profile YAML")
    parser.add_argument("--team-config", default=None, help="Team defaults YAML")
    parser.add_argument("--metrics", default="fvd,fid,lpips,ssim", help="Comma-separated metrics to compute")
    parser.add_argument("--num-samples", type=int, default=None, help="Override sample count")
    parser.add_argument("--output", required=True, help="Output JSON path")
    parser.add_argument("--compare", default=None, help="Baseline results JSON for comparison")
    args = parser.parse_args()

    # Determine which metrics to run
    if args.config:
        profile = load_yaml(args.config)
        # Extract metrics from profile's video-quality skill config
        metrics_to_run = args.metrics.split(",")
    else:
        metrics_to_run = args.metrics.split(",")

    # Get reference path
    reference_path = args.reference
    if not reference_path and args.team_config:
        team_cfg = load_yaml(args.team_config)
        reference_path = team_cfg.get("data", {}).get("reference_path")

    num_samples = args.num_samples or 256

    print(f"Computing metrics: {metrics_to_run}")
    print(f"Generated samples: {args.generated}")
    print(f"Reference dataset: {reference_path}")
    print()

    results = {
        "generated_path": args.generated,
        "reference_path": reference_path,
        "num_samples": num_samples,
        "metrics": {},
    }

    for metric_name in metrics_to_run:
        metric_name = metric_name.strip()
        if metric_name in METRIC_FUNCTIONS:
            if metric_name == "fvd":
                result = METRIC_FUNCTIONS[metric_name](args.generated, reference_path, num_samples)
            else:
                result = METRIC_FUNCTIONS[metric_name](args.generated, reference_path)
            results["metrics"][metric_name] = result
        else:
            print(f"  Warning: Unknown metric '{metric_name}', skipping")

    # Comparison with baseline
    if args.compare and Path(args.compare).exists():
        with open(args.compare) as f:
            baseline = json.load(f)
        results["comparison"] = {}
        for metric, value in results["metrics"].items():
            if value.get("value") is not None and metric in baseline.get("metrics", {}):
                baseline_val = baseline["metrics"][metric].get("value")
                if baseline_val is not None:
                    delta = value["value"] - baseline_val
                    results["comparison"][metric] = {
                        "baseline": baseline_val,
                        "current": value["value"],
                        "delta": delta,
                        "delta_pct": f"{delta/baseline_val*100:.1f}%",
                    }

    # Write output
    output_path = Path(args.output)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    with open(output_path, "w") as f:
        json.dump(results, f, indent=2, ensure_ascii=False)

    print(f"\nResults written to: {args.output}")

    # Print summary
    print("\n=== Metric Summary ===")
    for metric, value in results["metrics"].items():
        if value.get("error"):
            print(f"  {metric}: {value['error']}")
        else:
            print(f"  {metric}: {value['value']}")


if __name__ == "__main__":
    main()
