# Final Practice -- Notes

## Task 5: Monitoring signal

The AvailableReplicas CloudWatch metric would have identified insufficient available Kubernetes replicas during the broken deployment in Task 2.
The alarm triggers when fewer than two replicas are available for two consecutive 60-second periods because the application requires two replicas and brief rollout transitions should not generate unnecessary alerts.
