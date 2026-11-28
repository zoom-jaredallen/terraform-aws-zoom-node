# US East 1 Lab Cluster

See [`RUNBOOK.md`](RUNBOOK.md) for the resource-by-resource Terraform procedure, bootstrap replacement workflow, and verification commands.

This configuration defines a temporary eleven-node Zoom Node lab in `us-east-1`. It creates two Meetings Hybrid nodes, two Hybrid Recording nodes, three Kubernetes masters, three private Kubernetes workers, one private On-Demand AI Services GPU worker, a new VPC, one NAT Gateway, and an encrypted S3 bucket.

All nodes use `us-east-1b`, currently the recommended Availability Zone for an On-Demand `g6.12xlarge` launch. Public nodes use `10.40.0.0/24`; CPU and GPU workers share the private `10.40.1.0/24` subnet. The Kubernetes masters use the development image channel; Meetings Hybrid, workers, and AI Services use production. Both channels resolve from [`../aws-ami-catalog.json`](../aws-ami-catalog.json). Wait for both copied AMIs to become `available` before planning:

## Node Names

| Role | FQDN | Configured node IP |
| --- | --- | --- |
| Meetings Hybrid 1 | `us-east1-zmh-node1.zoomdemos.com` | `10.40.0.10-14` |
| Meetings Hybrid 2 | `us-east1-zmh-node2.zoomdemos.com` | `10.40.0.50-54` |
| Hybrid Recording 1 | `use1lab-zhr-node1.zoomdemos.com` | `10.40.0.110-114` |
| Hybrid Recording 2 | `use1lab-zhr-node2.zoomdemos.com` | `10.40.0.120-124` |
| Kubernetes master 1 | `us-east1-cluster-master1.zoomdemos.com` | `10.40.0.20` |
| Kubernetes master 2 | `us-east1-cluster-master2.zoomdemos.com` | `10.40.0.30` |
| Kubernetes master 3 | `us-east1-cluster-master3.zoomdemos.com` | `10.40.0.40` |
| Kubernetes worker 1 | `us-east1-cluster-worker1.zoomdemos.com` | `10.40.1.60` |
| Kubernetes worker 2 | `us-east1-cluster-worker2.zoomdemos.com` | `10.40.1.70` |
| Kubernetes worker 3 | `us-east1-cluster-worker3.zoomdemos.com` | `10.40.1.80` |
| Kubernetes GPU worker 1 | `us-east1-cluster-gpuworker1.zoomdemos.com` | `10.40.1.110` |

The control-plane virtual IP `10.40.0.250` is assigned as an additional address on master 1 and is not part of its hostname.

## Hybrid Recording Minimum Footprint

The standard `workloads.hybrid_recording` input enables capacity 30 and lets the module enforce its two-node minimum. Each node uses `m6i.8xlarge` (32 vCPUs, 128 GiB RAM), an encrypted 200 GiB gp3 root volume, five ordered private IPs, one EIP, and the regional production AMI. The catalog's `m6i.6xlarge` is not a valid EC2 type; this deployment overrides it with an offered type meeting the catalog's 24-vCPU/96-GiB requirement, and explicitly selects guest NIC `ens5`. The generated names use the existing environment prefix `use1lab`; the nine explicit-node names and addresses remain unchanged.

Recording reuses `s3_bucket_name` through a `use_existing` storage-access entry and receives a separate `HybridRecording` IAM role/profile with access scoped to that bucket and its objects. The original `kubernetes` entry retains bucket ownership; no additional S3 bucket, VPC, subnet, NAT Gateway, or Redis service is created. Terraform provisions the appliance infrastructure, not Zoom service modules or application-level storage configuration.

Put the fresh activation code in ignored `local.auto.tfvars`. Existing instance user data is preserved; adding Recording does not require replacing the other nodes. Review a saved plan before apply and check for unrelated drift or replacement actions.

```bash
aws ec2 describe-images \
  --region us-east-1 \
  --image-ids ami-012f8220608dbc5fb ami-084ef071e238208e7 \
  --query 'Images[].{ImageId:ImageId,State:State}' \
  --output table
```

Set `ai_services_ami_id` when the GPU appliance requires an image different from the standard production image. The explicit AI Services AMI takes precedence over the production catalog; leaving it `null` preserves the catalog fallback. Terraform validates that the selected image is visible, available in `us-east-1`, and uses `x86_64` architecture.

The deployment currently consumes the in-repository module because it requires the managed-EIP quota fix added after `v0.4.1`. Pin it to the next immutable release after that release is committed, tagged, and published. The deployment creates a new environment and must not be used to infer ownership of unrelated infrastructure.

## Before Planning

The topology needs 140 Standard On-Demand vCPUs, 48 On-Demand G/VT vCPUs, and 16 Elastic IPs: ten for Meetings Hybrid, two for Hybrid Recording, three for the masters, and one for the NAT Gateway. Check the account quotas:

```bash
aws service-quotas get-service-quota --region us-east-1 --service-code ec2 --quota-code L-1216C47A
aws service-quotas get-service-quota --region us-east-1 --service-code ec2 --quota-code L-DB2E81BA
aws service-quotas get-service-quota --region us-east-1 --service-code ec2 --quota-code L-0263D0A3
aws ec2 describe-addresses --region us-east-1
```

The account-qualified S3 bucket name is intended to avoid global naming collisions. Change `s3_bucket_name` before apply if the name is already owned elsewhere.

The AWS provider allows only account `626657815993` by default. From this deployment directory, run `set -a; source ../../.env; set +a` and verify `aws sts get-caller-identity` before every plan or apply. An unsourced shell may otherwise use credentials from another AWS profile.

## Capacity Check

Capacity checking does not need a live registration code. Create a disposable plan with a format-valid placeholder, run the optional preflight, and never apply this plan:

```bash
cd deployments/us-east-1-labcluster
terraform init -upgrade
TF_VAR_registration_code=ABCDEFGHIJKLMNOP terraform plan -out=capacity.tfplan
../../scripts/check-ec2-capacity.sh \
  --terraform-plan capacity.tfplan \
  --capacity-manager-region us-west-2
```

The Capacity Manager preflight is optional and does not reserve capacity. `g6.12xlarge` supportability can change quickly even after a high score. If AWS returns `InsufficientInstanceCapacity`, create a fresh plan for another supported Availability Zone or retry later.

## Final Plan And Apply

Create the ignored local variables file. Obtain a fresh registration code only when you are ready to create and apply the final plan:

```bash
cd deployments/us-east-1-labcluster
cp terraform.tfvars.example local.auto.tfvars
# Edit local.auto.tfvars and replace registration_code.
terraform plan -out=tfplan
# Review promptly, then apply while the registration code is still valid.
../../scripts/apply-with-diagnostics.sh \
  --terraform-plan tfplan \
  --capacity-manager-region us-west-2
```

The guarded apply blocks a below-threshold capacity score before creating resources and explains common AWS launch failures. Use `--allow-low-capacity` to attempt the reviewed plan despite a low score, or `--skip-capacity-check` to retain runtime diagnostics without Capacity Manager. Neither option changes placement automatically.

Never apply `capacity.tfplan`; it contains a placeholder registration code. If the real registration code expires before apply, obtain a new code and create a new final plan rather than applying the old saved plan.

The node password is generated automatically. Retrieve it after apply with:

```bash
terraform output -raw generated_node_password
```

`local.auto.tfvars`, state, and saved plans are ignored because registration data and rendered user data are sensitive. Authenticate with AWS SSO, a profile, or environment variables rather than placing AWS credentials in Terraform variables.

## Lab Limitations

This topology is intentionally temporary and is not highly available. The three masters have independent public EIPs but all nodes share `us-east-1b`. Workers and AI Services have no EIPs and use the NAT Gateway for outbound traffic. Terraform does not configure Kubernetes, kube-vip, or application routing inside the appliances.

The S3 bucket deliberately has `force_destroy = false`. Before destroying the temporary environment, preserve any required data and empty the bucket so Terraform can delete it:

```bash
aws s3 rm s3://zoomnode-use1-labcluster-626657815993 --recursive
terraform destroy
```
