"""
Experiment Tracker Integration
Logs evaluation results to W&B or MLflow.
Usage: python log_to_tracker.py --exp-id ID --metrics PATH --config PATH
"""

import argparse
import json
import sys
from pathlib import Path
from datetime import datetime


def load_yaml(path):
    try:
        import yaml
        with open(path) as f:
            return yaml.safe_load(f)
    except ImportError:
        print("Warning: PyYAML not installed.")
        return {}


def log_to_wandb(exp_id, checkpoint, metrics, config):
    """Log results to Weights & Biases."""
    try:
        import wandb

        project = config.get("tracking", {}).get("project", "world-model")
        entity = config.get("tracking", {}).get("entity", None)

        run = wandb.init(
            project=project,
            entity=entity,
            name=exp_id,
            config={"checkpoint": checkpoint},
            tags=["eval"],
        )

        # Log scalar metrics
        log_dict = {}
        for metric_name, metric_data in metrics.get("metrics", {}).items():
            if isinstance(metric_data, dict) and metric_data.get("value") is not None:
                log_dict[f"eval/{metric_name}"] = metric_data["value"]

        if log_dict:
            wandb.log(log_dict)

        # Log full results as artifact
        artifact = wandb.Artifact(f"eval-{exp_id}", type="evaluation")
        artifact.add_file(metrics_path)
        run.log_artifact(artifact)

        run.finish()
        print(f"Logged to W&B: {project}/{exp_id}")
        return True

    except ImportError:
        print("W&B not installed. Run: pip install wandb")
        return False
    except Exception as e:
        print(f"W&B logging failed: {e}")
        return False


def log_to_mlflow(exp_id, checkpoint, metrics, config):
    """Log results to MLflow."""
    try:
        import mlflow

        tracking_uri = config.get("tracking", {}).get("entity", None)
        if tracking_uri:
            mlflow.set_tracking_uri(tracking_uri)

        experiment_name = config.get("tracking", {}).get("project", "world-model")
        mlflow.set_experiment(experiment_name)

        with mlflow.start_run(run_name=exp_id):
            mlflow.log_param("checkpoint", checkpoint)
            mlflow.log_param("timestamp", datetime.now().isoformat())

            for metric_name, metric_data in metrics.get("metrics", {}).items():
                if isinstance(metric_data, dict) and metric_data.get("value") is not None:
                    mlflow.log_metric(f"eval_{metric_name}", metric_data["value"])

            mlflow.log_artifact(metrics_path)

        print(f"Logged to MLflow: {experiment_name}/{exp_id}")
        return True

    except ImportError:
        print("MLflow not installed. Run: pip install mlflow")
        return False
    except Exception as e:
        print(f"MLflow logging failed: {e}")
        return False


def main():
    parser = argparse.ArgumentParser(description="Log evaluation results to experiment tracker")
    parser.add_argument("--exp-id", required=True, help="Experiment ID")
    parser.add_argument("--checkpoint", default="unknown", help="Checkpoint path")
    parser.add_argument("--metrics", required=True, help="Metrics JSON file path")
    parser.add_argument("--config", required=True, help="Team defaults YAML path")
    parser.add_argument("--platform", default=None, help="Override platform (wandb/mlflow)")
    args = parser.parse_args()

    global metrics_path
    metrics_path = args.metrics

    # Load configs
    config = load_yaml(args.config)
    with open(args.metrics) as f:
        metrics = json.load(f)

    # Determine platform
    platform = args.platform or config.get("tracking", {}).get("platform", "wandb")

    print(f"Logging experiment {args.exp_id} to {platform}...")

    if platform == "wandb":
        success = log_to_wandb(args.exp_id, args.checkpoint, metrics, config)
    elif platform == "mlflow":
        success = log_to_mlflow(args.exp_id, args.checkpoint, metrics, config)
    else:
        print(f"Unknown platform: {platform}")
        success = False

    if not success:
        print("Tracker logging failed. Results are still saved locally.")
        print(f"Local results: {args.metrics}")

    sys.exit(0 if success else 1)


if __name__ == "__main__":
    main()
