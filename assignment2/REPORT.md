# ACS730 – Assignment 2
## Automated Configuration and Golden AMI Deployment

### 1. Introduction

The objective of this assignment is to compare two approaches to deploying a web server on AWS: configuring an EC2 instance after provisioning using Terraform and Ansible, and launching an EC2 instance using a Golden AMI created with Packer. Both approaches use the same Ansible role to achieve the same final configuration.

### 2. Dynamic Inventory

The `amazon.aws.aws_ec2` inventory plugin automatically discovers running EC2 instances using AWS tags.

- Lab: assignment2
- Role: web
- Region: us-east-1

This removes the requirement to manually maintain IP addresses or instance IDs in the inventory configuration.

Evidence: `inventory-graph.txt`

### 3. Ansible Role

The webserver role was created using Ansible Galaxy. It contains tasks, defaults, handlers and Jinja2 templates.

The role performs the following operations:

- Installs the required packages.
- Creates an unprivileged service account.
- Creates the application directory.
- Generates the HTML landing page using a Jinja2 template.
- Creates the systemd service.
- Enables and starts the web server on port 80.

Default variables allow the configuration to be reused without modifying individual tasks. Handlers restart the service when its configuration changes.

Evidence: `role-tree.txt` and `template-rendered.txt`

### 4. Idempotency

The same Ansible playbook was executed twice against two EC2 instances without modifying the configuration between executions.

| Measurement | First Run | Second Run |
|---|---:|---:|
| Hosts | 2 | 2 |
| Successful tasks per host | 8 | 7 |
| Changed tasks per host | 6 | 0 |
| Unreachable hosts | 0 | 0 |
| Failed tasks | 0 | 0 |

The second execution resulted in zero changes on both instances, demonstrating idempotency.

Evidence: `idempotency-run1.txt` and `idempotency-run2.txt`

### 5. GitHub Actions Integration

The deployment workflow integrates Terraform and Ansible into a single pipeline. Terraform provisions the infrastructure, and Ansible configures the instances immediately after Terraform apply.

Option A, AWS Systems Manager Session Manager, was selected because it allows Ansible to connect without opening inbound SSH port 22 or storing a permanent SSH private key in GitHub.

Temporary AWS credentials are configured through environment-scoped GitHub secrets. An S3 bucket is used for Ansible file transfers over SSM.

During testing, a security group description change caused Terraform to attempt a replacement while EC2 instances were still attached. The workflow was cancelled, the stale state lock was released, and the original description was restored.

The corrected workflow completed successfully in 1 minute and 36 seconds.

Evidence: `pipeline-run.png`

### 6. Golden AMI

Packer was used to create a Golden AMI based on Amazon Linux 2023. The same Ansible webserver role was used during the image build.

The web server was installed, configured and enabled before the AMI was created. Therefore, new instances launched from this AMI do not require an additional Ansible configuration step.

The successful Packer build took 5 minutes and 16 seconds.

During testing, an SCP compatibility issue was resolved by configuring Ansible to use the legacy SCP protocol.

Evidence: `packer-build.txt`, `ami-describe.json` and `golden-ami.png`

### 7. Performance Comparison

Both experiments used t3.micro EC2 instances in us-east-1. The measurement started from the EC2 LaunchTime and ended when the timing script first observed a successful HTTP response.

| Measurement | Terraform + Ansible | Golden AMI |
|---|---:|---:|
| Launch time (UTC) | 18:27:33 | 18:30:42 |
| Ready time (UTC) | 18:29:42 | 18:31:05 |
| Boot-to-ready time | 129 seconds | 23 seconds |
| Configuration after launch | Required | Not required |

The Golden AMI reduced the observed startup time by 106 seconds, approximately 82.2%.

Both instances returned identical HTML content.

The Packer image build required 316 seconds, which is a separate upfront cost rather than a cost incurred during every instance launch.

Limitations:

- Only one timing trial was performed for each approach.
- Different Amazon Linux 2023 base AMI versions were used.
- The Terraform and Ansible measurement included manual orchestration and SSM readiness delays.
- HTTP polling introduces a small measurement delay.

Therefore, these results represent the observed experiment rather than a guaranteed performance improvement.

Evidence: `boot-to-ready-ansible.txt` and `boot-to-ready-golden.txt`

### 8. Deployment Strategy Comparison
**Team deploying dozens of times per day**

For a team deploying multiple times per day, I would recommend the Golden AMI approach. In my testing, the Golden AMI took only 23 seconds to become ready, while Terraform and Ansible took 129 seconds. This saved 106 seconds per instance and reduced the deployment time by approximately 82.2%.

The Golden AMI is also useful for Auto Scaling because new instances already have the required packages, application configuration and web service installed. This provides consistent configuration across instances and reduces dependency on external package repositories during deployment.

However, creating the Golden AMI took 316 seconds. This is an upfront cost that can be shared across multiple deployments. When security patches or application updates are required, the team can update the Ansible role, build a new AMI, test it and gradually replace the existing instances.

**Team deploying once per month**

For a team deploying once per month, I would recommend Terraform and Ansible. Since deployments are not frequent, the additional 106 seconds may not have a significant impact on the team.

Ansible provides flexibility because configuration changes and security patches can be applied directly to existing instances without rebuilding an AMI every time. This also reduces the effort required to maintain multiple AMI versions.

However, this approach depends on package repositories and configuration tasks during deployment, which may increase deployment time or introduce failures if external services are unavailable.

Both approaches have advantages, and the decision depends on deployment frequency, startup requirements and maintenance effort.

### 9. Conclusion

Through this assignment, I learned how Terraform, Ansible, GitHub Actions and Packer can work together to automate infrastructure provisioning and application configuration.

The dynamic inventory automatically discovered EC2 instances using tags, while the Ansible role provided consistent and repeatable configuration. The second Ansible execution resulted in zero changes, demonstrating idempotency.

Both deployment approaches produced identical web pages. However, the Golden AMI became ready in 23 seconds compared to 129 seconds for Terraform and Ansible.

Based on these results, I would choose the Golden AMI for frequent deployments and Auto Scaling environments, while Terraform and Ansible would be more practical for infrequent deployments that require configuration flexibility.

The results are based on one measurement for each approach, so actual deployment times may vary.

### 10. Resource Cleanup

After completing the deployment, performance testing and evidence collection, all resources created for Assignment 2 were removed.

Terminated the Golden AMI test instance.

Destroyed three Terraform-managed EC2 instances and one security group.

Verified that the Terraform state was empty.

Deregistered the Golden AMI.

Deleted the underlying EBS snapshot.

Executed the cleanup verification script.

The cleanup verification confirmed that no owned AMIs, snapshots or unattached EBS volumes remained. Only the course workstation remained running.

Security groups from previous lab activities and the shared Terraform state bucket were retained because they were not created for this assignment.

Cleanup evidence:

evidence/destroy-complete.txt

evidence/cleanup-check.txt
