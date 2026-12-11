# ACS730 Lab 7 - Kubernetes and CI/CD

## Week 9 - Kubernetes Fundamentals

### 1. Tool versions and version pinning

- kubectl: v1.31.1
- kind: v0.24.0
- kubeconform: v0.8.0

Pinning versions makes the environment reproducible and reduces
compatibility issues between local execution and CI validation.

### 2. Why kind instead of EKS?

EKS charges approximately $0.10 per hour for a standard-support
control plane, which is approximately $73 per month. This exceeds
the $50 AWS Academy term budget. kind runs Kubernetes inside Docker
on the existing EC2 workstation without an additional managed
control-plane charge. EC2 compute charges still apply.

### 3. Labels and selectors

The Deployment selector matches the labels on its pod template.
The Service independently selects pods using app=acs730-lab4.
A mismatched Service selector results in no matching endpoints,
while a Deployment selector that does not match its pod template
is rejected by Kubernetes.

## Experiments

### Experiment 1 - ConfigMap environment variables

Prediction: Existing pods will retain LOG_LEVEL=info after
the ConfigMap is changed to debug.

Observation: Existing pods continued to report info after the
ConfigMap update. After a rollout restart, the new pods reported
debug because environment variables are loaded at container startup.
The original configuration was restored and verified.

### Experiment 2 - LoadBalancer Service

Prediction: The external IP will remain pending because kind
does not have a cloud load balancer controller.

Observation: The external IP remained pending throughout the
two-minute test. Changing the Service back to NodePort restored
access through localhost:30080.

## Kubernetes validation

- The application returned HTTP 200 OK.
- The Deployment scaled from two replicas to four.
- Kubernetes replaced deleted pods automatically.
- The Deployment was scaled back to two replicas.
- An invalid readiness probe returned HTTP 404 and blocked rollout.
- Restoring the correct readiness probe recovered the Deployment.
- Kubeconform validated all eight resources without errors.

## Rebuild

Run from the repository root:

    ./lab7/scripts/create-cluster.sh v1

## Week 10 - CI/CD

Deployment uses a namespace-scoped ServiceAccount rather than
cluster-admin. The remaining deployment and rollback results
will be documented after the pipeline tests.
