# AI Agent Starter

This is the smallest conventional Terraform root intended for an AI agent to adapt into a customer-owned Zoom Node deployment. It creates a new VPC and one public Meetings Hybrid workload, uses a customer-accessible production AMI, and generates the Zoom Node password.

Read [`../../docs/ai-agent-configuration.md`](../../docs/ai-agent-configuration.md) before changing this example. Keep the call to the repository root module; do not call modules under `modules/` directly or copy module-owned cloud-init, NIC mapping, IP allocation, firewall, IAM, or password logic into the caller.

## Adapt

1. Copy this directory outside the module source or cache.
2. Change `source = "../.."` to an immutable Git release or Registry version.
3. Gather the target account, Region, network, workloads, AMIs, management CIDRs, and optional AWS service requirements.
4. Add only the variables and module inputs required by that deployment.
5. Copy `terraform.tfvars.example` to the ignored `local.auto.tfvars` and replace every placeholder.

Do not edit an installed copy under `.terraform/modules`; Terraform can replace that cache during initialization.

## Validate

```bash
terraform fmt -recursive
terraform init
terraform validate
terraform plan -out=tfplan
```

Confirm the active AWS account and Region before planning. Review every replacement, management rule, AMI, instance type, disk, ENI, private IP, Elastic IP, NAT Gateway, IAM policy, and S3 resource in the saved plan. Applying this example creates billable AWS resources.

The optional capacity preflight is useful for Spot, GPU, large, multi-node, and constrained single-AZ deployments:

```bash
../../scripts/check-ec2-capacity.sh --terraform-plan tfplan
```

Stop after reporting the plan unless the user explicitly approves `terraform apply tfplan`. Obtain separate approval before destroy. Terraform state and saved plans contain sensitive bootstrap data and require encrypted, access-controlled storage.
