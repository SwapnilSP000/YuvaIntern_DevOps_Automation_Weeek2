#!/usr/bin/env python3
# deploy_app.py
# Purpose: Apply Kubernetes manifests and check pod status. Logs to deploy_log.txt.
import subprocess, logging, sys, time

LOGFILE = "deploy_log.txt"
logging.basicConfig(filename=LOGFILE, level=logging.INFO,
                    format='%(asctime)s %(levelname)s %(message)s')
console = logging.StreamHandler(sys.stdout)
console.setLevel(logging.INFO)
logging.getLogger('').addHandler(console)

def run(cmd):
    logging.info("RUN: %s", cmd)
    try:
        out = subprocess.check_output(cmd, shell=True, stderr=subprocess.STDOUT, text=True)
        logging.info(out)
        return out
    except subprocess.CalledProcessError as e:
        logging.error("Command failed (exit %s): %s", e.returncode, e.output)
        raise

def main():
    logging.info("Starting deployment process")
    try:
        # Ensure cluster is ready (if Minikube)
        run("kubectl version --client=true")
        run("kubectl apply -f deployment.yaml")
        logging.info("Manifest applied. Waiting for pods to be ready (max 120s)...")
        for i in range(12):
            out = run("kubectl get pods -l app=web-demo --no-headers -o custom-columns=NAME:.metadata.name,STATUS:.status.phase")
            if "Running" in out and "1/1" in out or "2/2" in out:
                logging.info("Pods appear to be running:\n%s", out)
                break
            time.sleep(10)
        else:
            logging.warning("Pods did not reach Running state in time, check kubectl get pods")
        svc = run("kubectl get svc web-demo-service -o wide")
        logging.info("Service details:\n%s", svc)
        logging.info("Deployment completed successfully")
    except Exception as e:
        logging.exception("Deployment failed: %s", e)
        sys.exit(1)

if __name__ == "__main__":
    main()
