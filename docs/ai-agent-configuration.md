# AI Agent Configuration Guide

Use this guide when an AI coding agent is creating a Terraform root that consumes the Zoom Node AWS module. The module README, typed variables, outputs, workload catalog, and validated examples remain the authoritative public interface.

## Locate the Module

For a cloned module repository, read this guide and start from `examples/agent-starter`.

For a module installed by `terraform init`, inspect `.terraform/modules/modules.json` to locate the source directory for the module call. Read this guide from that directory, but create and edit the caller configuration in the user's project. Treat `.terraform/modules` as a read-only cache because a later initialization can replace its contents.

Suggested prompt for a cloned repository:

> Read `docs/ai-agent-configuration.md` and `examples/agent-starter`, gather the missing deployment requirements, then create a Terraform caller configuration in a new directory. Stop after a reviewed plan unless I explicitly approve apply.

Suggested prompt for an installed module:

> Inspect `.terraform/modules/modules.json`, locate the Zoom Node module source, and read its `docs/ai-agent-configuration.md`. Create the caller configuration in the current project, not under `.terraform/modules`. Stop after a reviewed plan unless I explicitly approve apply.

## Gather Requirements

Resolve these inputs before generating configuration. Ask only for values that cannot be derived safely from the existing project or AWS read-only queries.

### AWS Target

- AWS account ID and authentication method: SSO profile, named profile, or environment variables.
- AWS Region and required Availability Zones.
- Immutable module source and version. Use a release tag or registry version, not a moving branch.
- Relevant EC2, Elastic IP, and service quotas.

### Deployment Identity

- Environment name and DNS domain.
- Common resource tags and optional EC2-only instance tags.
- Public-cloud or private-cloud deployment mode.

### Network

- `create_new` or `use_existing` network mode.
- For a new network: VPC CIDR, public and private subnet CIDRs or Availability Zones, and whether private nodes need a NAT Gateway.
- For an existing network: VPC ID, ordered subnet IDs, subnet CIDRs, routing, DNS, and available private-IP ranges.
- At least one remote-management CIDR. Confirm every CIDR rather than inferring the operator's public address.
- Separate source CIDRs for Zoom clients, Zoom cloud, internal traffic, NFS, SBC, and secondary management access where applicable.

### Nodes and Workloads

- Workload types, capacities, and node counts.
- Whether standard `workloads`, advanced `node_groups`, or exact `explicit_nodes` best represents the requested topology.
- Instance purchase option, instance types, disk sizes, subnet tier, Elastic IP counts, IMDS hop limits, and source/destination-check overrides.
- Exact hostnames, private IPs, and control-plane virtual IP when explicitly required.

### Images and Bootstrap

- Customer-accessible production and optional development AMI IDs for the selected Region.
- Any per-workload, group, or node AMI override.
- Generated password mode or a supplied compliant node password.
- A fresh Zoom Node registration code only when the final apply is ready. Registration codes and rendered bootstrap data are sensitive.

### Optional AWS Services

- S3 bucket creation or existing-bucket access, IAM profile keys, and least-privilege actions.
- KMS keys, S3 versioning and lifecycle, CloudWatch log retention, and egress profiles.
- Optional Capacity Manager preflight for Spot, GPU, unusually large, multi-node, or constrained single-AZ deployments.

## Generate the Caller Root

Use conventional Terraform files:

- `versions.tf`: Terraform and provider constraints.
- `providers.tf`: AWS Region and bounded retry policy.
- `variables.tf`: typed caller inputs with descriptions and sensitivity markers.
- `locals.tf`: derived values only when they make the caller easier to review.
- `main.tf`: one call to the repository root module.
- `outputs.tf`: operational outputs such as node IDs, FQDNs, private IPs, public IPs, generated password, and capacity requests.
- `terraform.tfvars.example`: placeholders only; no usable credentials, registration code, password, or private customer data.
- `README.md`: prerequisites, commands, costs, verification, and destroy procedure.

Prefer the module's typed inputs over copied implementation logic. Do not reproduce password validation, workload sizing, cloud-init rendering, NIC mappings, IP allocation, security-group rules, or IAM policies in the caller root.

## Secret Handling

- Authenticate through AWS SSO, an AWS profile, the standard shared credentials file, or environment variables. Do not put AWS credentials in Terraform variables or `.env` files committed to Git.
- Put local sensitive Terraform values in ignored `local.auto.tfvars`, environment variables, or an approved secret-delivery mechanism.
- Confirm `.gitignore` excludes `.terraform`, `*.tfstate*`, saved plans, `local.auto.tfvars`, and local environment files.
- Treat Terraform state and saved plans as sensitive because they can contain registration codes, generated passwords, and rendered user data.
- Use an encrypted, access-controlled remote backend with locking for shared or long-lived environments.

## Validate and Plan

Run these commands from the generated caller root:

```bash
terraform fmt -recursive
terraform init
terraform validate
terraform plan -out=tfplan
```

Before planning or applying, verify the active identity and Region:

```bash
aws sts get-caller-identity
aws configure get region
```

Review the saved plan and report:

- Resource additions, updates, replacements, and deletions.
- Every EC2 instance type, AMI, Availability Zone, disk, ENI, private IP, and Elastic IP.
- Internet exposure, management CIDRs, security-group ingress, and egress profile.
- NAT Gateway, S3, IAM, KMS, and CloudWatch resources.
- Account quota requirements and likely cost-bearing resources.
- Whether existing nodes will reboot or be replaced and therefore require a fresh registration code.

Capacity preflight is optional and does not reserve capacity. Use it when current EC2 availability is material:

```bash
../../scripts/check-ec2-capacity.sh --terraform-plan tfplan
```

Never apply a saved plan containing placeholder bootstrap values. Regenerate the plan after inserting the final registration code.

## Approval and Apply

Stop after presenting the plan summary. Run `terraform apply tfplan` only after explicit approval for that reviewed plan. If the plan changes, obtain approval again.

After apply, verify:

- Terraform outputs and a no-change follow-up plan.
- EC2 system, instance, and attached-EBS health checks.
- ENI primary and secondary private-IP ordering and Elastic IP associations.
- Expected IMDS and source/destination-check settings.
- Zoom Node registration through the product interface or appliance logs when available.

Obtain separate explicit approval before `terraform destroy`. Show which instances, volumes, Elastic IPs, buckets, and retained data will be removed, and confirm that protected S3 buckets are empty or intentionally retained.
