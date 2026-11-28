#!/usr/bin/env bash
set -euo pipefail

for module in network node storage-access; do
  test -f "modules/${module}/main.tf" || {
    echo "Missing modules/${module}/main.tf" >&2
    exit 1
  }
done

required_moves=(
  'aws_vpc.this module.network.aws_vpc.this'
  'aws_internet_gateway.this module.network.aws_internet_gateway.this'
  'aws_subnet.zoom_node module.network.aws_subnet.zoom_node'
  'aws_subnet.private module.network.aws_subnet.private'
  'aws_route_table.public module.network.aws_route_table.public'
  'aws_route_table_association.public module.network.aws_route_table_association.public'
  'aws_eip.nat module.network.aws_eip.nat'
  'aws_nat_gateway.this module.network.aws_nat_gateway.this'
  'aws_route_table.private module.network.aws_route_table.private'
  'aws_route_table_association.private module.network.aws_route_table_association.private'
  'aws_security_group.zoom_node module.node.aws_security_group.zoom_node'
  'aws_vpc_security_group_ingress_rule.zoom_node module.node.aws_vpc_security_group_ingress_rule.zoom_node'
  'aws_vpc_security_group_egress_rule.zoom_node module.node.aws_vpc_security_group_egress_rule.zoom_node'
  'aws_network_interface.zoom_node module.node.aws_network_interface.zoom_node'
  'aws_cloudwatch_log_group.zoom_node module.node.aws_cloudwatch_log_group.zoom_node'
  'aws_instance.zoom_node module.node.aws_instance.zoom_node'
  'aws_eip.zoom_node module.node.aws_eip.zoom_node'
  'aws_eip_association.zoom_node module.node.aws_eip_association.zoom_node'
  'aws_s3_bucket.hybrid_recording module.storage_access.aws_s3_bucket.hybrid_recording'
  'aws_s3_bucket_public_access_block.hybrid_recording module.storage_access.aws_s3_bucket_public_access_block.hybrid_recording'
  'aws_s3_bucket_server_side_encryption_configuration.hybrid_recording module.storage_access.aws_s3_bucket_server_side_encryption_configuration.hybrid_recording'
  'aws_s3_bucket_versioning.hybrid_recording module.storage_access.aws_s3_bucket_versioning.hybrid_recording'
  'aws_s3_bucket_lifecycle_configuration.hybrid_recording module.storage_access.aws_s3_bucket_lifecycle_configuration.hybrid_recording'
  'aws_s3_bucket.node_group module.storage_access.aws_s3_bucket.node_group'
  'aws_s3_bucket_public_access_block.node_group module.storage_access.aws_s3_bucket_public_access_block.node_group'
  'aws_s3_bucket_server_side_encryption_configuration.node_group module.storage_access.aws_s3_bucket_server_side_encryption_configuration.node_group'
  'aws_s3_bucket_versioning.node_group module.storage_access.aws_s3_bucket_versioning.node_group'
  'aws_s3_bucket_lifecycle_configuration.node_group module.storage_access.aws_s3_bucket_lifecycle_configuration.node_group'
  'aws_iam_role.zoom_node module.storage_access.aws_iam_role.zoom_node'
  'aws_iam_instance_profile.zoom_node module.storage_access.aws_iam_instance_profile.zoom_node'
  'aws_iam_role_policy.hybrid_recording_s3 module.storage_access.aws_iam_role_policy.hybrid_recording_s3'
  'aws_iam_role_policy.node_group_s3 module.storage_access.aws_iam_role_policy.node_group_s3'
)

for move in "${required_moves[@]}"; do
  read -r from to <<<"${move}"
  (rg -F -q "from = ${from}" moved.tf && rg -F -q "to   = ${to}" moved.tf) || {
    echo "Missing moved block: ${from} -> ${to}" >&2
    exit 1
  }
done

rg -F -q 'private_ip_list_enabled = true' modules/node/main.tf || {
  echo "Node ENIs must enable ordered private-IP list management." >&2
  exit 1
}

rg -F -q 'private_ip_list         = var.node_private_ips[each.key]' modules/node/main.tf || {
  echo "Node ENIs must preserve the configured private-IP order." >&2
  exit 1
}

if rg -q '^[[:space:]]*private_ips[[:space:]]*=' modules/node/main.tf; then
  echo "Node ENIs must not use the unordered private_ips argument." >&2
  exit 1
fi

rg -F -q 'network_interface_id = aws_network_interface.zoom_node[each.value.node_key].id' modules/node/main.tf || {
  echo "EIP associations must target standalone ENIs before EC2 instances boot." >&2
  exit 1
}

echo "Module extraction contract passed."
