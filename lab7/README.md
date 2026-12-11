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

### 4. Why a GitHub-hosted runner cannot reach the cluster

The kind Kubernetes API is exposed on the EC2 workstation
through a loopback address (127.0.0.1). It has no publicly
reachable API endpoint or inbound network path from GitHub-hosted
runners. Providing a token does not solve this network
reachability problem.

The self-hosted runner runs directly on the workstation and
can access the local Kubernetes API and Docker. The CI validation
workflow can use ubuntu-latest because it only validates files
and does not need access to the running cluster.

### 5. Self-hosted runner security and residual risk

A self-hosted runner executes workflow commands on the
workstation as ec2-user. An untrusted pull request could
potentially execute malicious commands and access workstation
resources, Docker and AWS instance profile credentials.

Security controls:

- Deployment workflow is restricted to main.
- No pull_request trigger for the deployment workflow.
- Pull request validation uses a GitHub-hosted runner.
- A dedicated lab7 runner label is used.
- Kubernetes deployment uses a namespace-scoped ServiceAccount.
- GitHub workflow permissions are restricted to contents: read.
- The deployer token is short-lived.
- The runner will be deregistered after the lab.

Residual risk: A malicious or compromised commit merged into
main could still execute commands on the workstation and access
Docker, local credentials or the AWS instance profile.
Kubernetes RBAC does not eliminate host-level security risks.

## RBAC verification

| Permission | Result |
|---|---|
| Patch deployments | Yes |
| Delete deployments | No |
| Read secrets | No |
| Create namespaces | No |
| Delete nodes | No |

## Deployment and rollback results

The initial deployment succeeded through pull request #17.

Pull request #18 deliberately changed the readiness probe to
/not-a-real-path. Manifest validation passed, but the deployment
workflow failed at the rollout gate after 120 seconds with exit
code 1.

The two original pods remained ready while the new pod was
running but not ready. The application health endpoint continued
to return status ok.

The restricted deployer successfully rolled back to revision 8.
The readiness probe returned to /healthz and the Deployment
recovered to 2/2 ready replicas.

Rollback changed the running cluster but did not change Git.
Pull request #19 restored the correct readiness probe in the
repository, and the subsequent deployment completed successfully.

## Workflow evidence

- Successful deployment: https://github.com/Inder783/acs730-coursework/actions/runs/48870725430
- Failed deployment: https://github.com/Inder783/acs730-coursework/actions/runs/48871800028
- Recovery deployment: https://github.com/Inder783/acs730-coursework/actions/runs/48872908758

