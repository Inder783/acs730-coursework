# Final Practice -- Notes

## Task 5: the monitoring signal

The alert monitors available Deployment replicas using kube_deployment_status_replicas_available, which would have identified insufficient ready replicas during the broken deployment in Task 2.
The threshold is fewer than two available replicas for one minute because the application requires two replicas, while the duration avoids alerts during brief normal transitions.
