# Terraform Upgrade Guide

## Semantic versioning

Published Zoom Node Terraform module releases follow Semantic versioning. Pin production consumers to an immutable tag. Patch releases contain compatible fixes, minor releases add backward-compatible capabilities, and major releases may require configuration or state migration.

The following are compatibility guarantees within a major release:

- Existing input names, defaults, output names, and documented resource addresses remain compatible.
- Stable node keys, such as `meetings_hybrid-01`, remain the identity of stateful per-node resources.
- Once added, moved blocks are retained for the lifetime of the major release. Removing a moved block is treated as a breaking change.
- New security, encryption, retention, and lifecycle controls remain opt-in unless a security issue requires a documented breaking change.

Always read `CHANGELOG.md`, back up remote state, run `terraform init -upgrade`, and review a saved plan before applying a module upgrade.

## Customer-owned AMIs

The reusable module no longer embeds private Zoom AMI IDs. Before upgrading to the first release containing the `image_ids` input, configure an AMI that is visible in the target AWS account and region:

```hcl
image_ids = {
  prod = {
    us-west-2 = "ami-0123456789abcdef0"
  }
}
```

Existing `aws.image_id`, `aws.image_ids`, workload, group, explicit-node, and `node_image_ids` overrides remain compatible. Adding `image_ids` with the same AMI already used by the deployment produces no instance change. Selecting a different AMI replaces affected instances and requires a fresh Zoom registration code.

The AWS identity running Terraform must be able to call `ec2:DescribeImages` and see the selected AMI. For shared encrypted AMIs, ensure the customer account also has permission to use the backing KMS key. AMIs copied across accounts or regions receive new IDs.

## Capacity handling upgrade

The capacity-handling release adds exact-AZ instance offering checks, a default EC2 create timeout of `10m`, and a nonsensitive `capacity_preflight_requests` output. These additions do not change resource addresses or replace existing instances. Timeout-only changes affect future create operations.

Provider retry policy remains owned by each executable root because child modules cannot configure a caller's AWS provider. Maintained roots use five retries in standard mode. Existing callers may adopt the same provider settings or the equivalent `AWS_MAX_ATTEMPTS` and `AWS_RETRY_MODE` environment variables without changing Terraform state.

Before applying an upgrade, generate and review a saved plan. When the upgrade creates or replaces Spot, GPU-backed, unusually large, multi-node, or single-AZ capacity, you may optionally run `scripts/check-ec2-capacity.sh --terraform-plan tfplan`. The preflight is not required for an upgrade. The plan file itself remains sensitive and must be protected even though the script extracts only the five-field capacity manifest. Capacity Manager scores do not reserve capacity and must not be treated as a replacement for reviewing the Terraform plan.

## v0.2 deprecation period

The `v0.2.x` line keeps the following compatibility inputs functional while emitting non-blocking Terraform check warnings. Migrate maintained configurations before upgrading to `v1.0.0`.

| Deprecated configuration | Replacement |
|---|---|
| `enable_least_privilege_egress` | `aws.security_group_egress_profiles` |
| `aws.subnet_cidrs` | `aws.public_subnet_cidrs` |
| `aws.network_interface_names_by_instance_family` | `instance-catalog.json` or `aws.network_interface_names_by_instance_type` |
| `aws.enable_public_ipv4_on_boot` | Remove it; Zoom Nodes use explicit ENIs and Elastic IP associations |
| Dedicated `hybrid_recording_s3_*` inputs | `aws.s3_bucket_access["hybrid_recording"]` with `iam_profile_keys = ["HybridRecording"]` |
| `hybrid_recording_s3_bucket_name` output | `s3_bucket_names["hybrid_recording"]` |

Do not set both the generic and dedicated Hybrid Recording storage inputs. The module rejects ambiguous ownership rather than selecting one silently. Existing dedicated resources retain their historical Terraform addresses during the warning period; migrating their resource state to generic addresses is a separate, reviewed state operation.

## Standalone security-group rules

The module now manages rules with standalone security-group rules instead of inline blocks on `aws_security_group.zoom_node`. The security groups retain their existing state addresses and EC2 attachments.

Terraform cannot move an inline nested block into a standalone resource address. On the first apply after upgrading, Terraform therefore removes the inline rules and creates equivalent standalone rules. This can cause a brief traffic interruption while AWS reconciles the rules. Schedule the first apply in a maintenance window, verify that only rule resources change, and avoid combining this migration with unrelated node changes.

After the migration, each rule has a stable key derived from its security profile, protocol, port range, and CIDR. Description-only changes do not change rule identity.

## Replacement triggers

Review every plan for the `-/+` replacement marker. Common changes have these expected effects:

| Change | Expected behavior |
|---|---|
| AMI ID or image channel | Replaces the EC2 instance. A fresh Zoom registration code is required. |
| Primary subnet or ENI topology | Replaces the ENI and can replace the instance. |
| Node key rename, node-count reduction, or group removal | Destroys resources under the old stable key. Use a moved block for intentional renames. |
| Root-volume KMS key | Can replace the instance/root volume. Treat as a maintenance event. |
| Root-volume size increase | Normally modifies the volume in place; shrinking is unsupported. |
| Instance type | Normally stops and starts the instance, but confirm the provider plan and NIC mapping. |
| Security-group rules or egress profile | Updates rules without replacing EC2 instances. |
| CloudWatch log retention or KMS key | Updates or replaces the log group only, according to the provider plan. |
| S3 versioning or lifecycle policy | Updates bucket controls without replacing nodes. |
| Registration code, password, or rendered user data | Existing instance bootstrap data is intentionally ignored after creation. |
| Source/destination check | Updates the primary ENI in place; disable it only for nodes that require routing behavior such as kube-vip. |
| Add or change `control_plane_virtual_ip` | The bootstrap address remains the ENI primary address and the VIP is managed as an ordered secondary address. Review whether the provider proposes an in-place ENI update or replacement. |

### Ordered ENI private-IP migration

The module manages every node ENI with `private_ip_list`, where the first configured node address is the AWS primary address and all remaining addresses are ordered secondaries. This prevents AWS from selecting an arbitrary primary address from an unordered set, which can break EC2 reachability checks and public-IP mappings on multi-address nodes.

Upgrading an existing deployment from unordered ENI management can replace an ENI when its current AWS primary address differs from the first configured address. An attached EC2 instance is also replaced in that case. Supply a fresh registration code, schedule a maintenance window, save the plan, and verify every proposed replacement before applying. Meetings Hybrid and other multi-address workloads may be included alongside a control-plane VIP owner.

For a targeted legacy repair, use replacement options only after confirming the configured first address is the intended primary:

```bash
terraform plan \
  -replace='module.zoom_node.module.node.aws_instance.zoom_node["kubernetes_master-01"]' \
  -replace='module.zoom_node.module.node.aws_network_interface.zoom_node["kubernetes_master-01"]' \
  -out=tfplan

terraform apply tfplan
```

The replacement ENI receives the normal bootstrap address first and the VIP second. Cloud-init receives only the bootstrap address. Once a deployment has migrated to ordered lists, adding or changing only a secondary address can normally be reconciled without changing which address is primary; always follow the saved plan rather than assuming an in-place update.

## State moves

### Flat implementation-module migration

The root module now delegates AWS resource ownership to private `network`, `node`, and `storage-access` modules. The public variables, outputs, stable node keys, and generated-password state address are unchanged. Retained `moved` blocks migrate existing state from root resource addresses to the child modules during the first plan after upgrade.

Expect the plan to show messages such as `aws_instance.zoom_node["meetings_hybrid-01"] has moved to module.node.aws_instance.zoom_node["meetings_hybrid-01"]`. A pure internal migration must not show destruction or replacement for those resources. Back up state and stop if the plan proposes `-/+` changes that are not explained by other configuration changes.

When a configuration rename changes a Terraform address but not the real infrastructure, add a declarative `moved` block to the calling root or module instead of using destructive recreation. Commit the block with the change and retain it for downstream consumers that may skip intermediate releases.

```hcl
moved {
  from = module.zoom_node.aws_instance.zoom_node["old-key"]
  to   = module.zoom_node.aws_instance.zoom_node["new-key"]
}
```

Do not use a moved block when the underlying node must be rebuilt, such as an AMI replacement requiring a fresh registration code.

## Import existing resources

Import existing resources only after configuring the module so its stable keys, VPC/subnet selection, names, and IP allocation match the deployed infrastructure. Back up state and use declarative import blocks so the operation can be reviewed.

```hcl
import {
  to = module.zoom_node.module.node.aws_instance.zoom_node["meetings_hybrid-01"]
  id = "i-0123456789abcdef0"
}

import {
  to = module.zoom_node.module.node.aws_network_interface.zoom_node["meetings_hybrid-01"]
  id = "eni-0123456789abcdef0"
}

import {
  to = module.zoom_node.module.node.aws_security_group.zoom_node["MeetingsHybrid"]
  id = "sg-0123456789abcdef0"
}
```

Standalone ingress and egress rules can be imported using their AWS security-group rule IDs (`sgr-...`) and the exact deterministic address shown by a speculative plan. Existing module-managed inline rules normally migrate during apply and do not need manual import.

Network resources import under `module.zoom_node.module.network`, and S3/IAM resources import under `module.zoom_node.module.storage_access`. Always use the address shown by the current module version rather than an address copied from an older release.

Run `terraform plan` after each import batch. Resolve every unexpected update or replacement before applying; import records state ownership but does not make the configuration match the remote object.

## Customer-managed KMS keys

KMS inputs reference keys owned outside this module. The caller must ensure each key policy permits the deployment principal, CloudWatch Logs service where applicable, and the instance role that accesses encrypted S3 objects. Removing or disabling a referenced key can make logs, volumes, or objects unreadable.

S3 lifecycle settings are managed only for buckets created by the module. Existing buckets remain under their existing owner's versioning, lifecycle, and encryption controls.
