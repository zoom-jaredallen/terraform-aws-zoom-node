mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { region = "us-east-1" }
  }
  mock_data "aws_availability_zones" {
    defaults = { names = ["us-east-1a", "us-east-1b"] }
  }
  mock_data "aws_servicequotas_service_quota" {
    defaults = { value = 150 }
  }
  mock_data "aws_eips" {
    defaults = { public_ips = [] }
  }
  mock_data "aws_ec2_instance_type_offerings" {
    defaults = { instance_types = ["mocked-instance-type"] }
  }
  mock_data "aws_ami" {
    defaults = { architecture = "x86_64", state = "available" }
  }
}

mock_provider "random" {}

variables {
  registration_code = "ABCDEFGHIJKLMNOP"
}

run "add_minimum_hybrid_recording_without_changing_existing_inventory" {
  command = plan

  assert {
    condition     = length(module.zoom_node.instance_ids) == 11 && length(local.nodes) == 9
    error_message = "Add exactly two Hybrid Recording nodes while retaining the nine explicit nodes."
  }

  assert {
    condition = alltrue([
      for key in ["hybrid_recording-01", "hybrid_recording-02"] :
      try(module.zoom_node.node_roles[key] == "HybridRecording", false)
    ])
    error_message = "Both new nodes must use the standard Hybrid Recording workload and security profile."
  }

  assert {
    condition = (
      try(tolist(module.zoom_node.node_private_ips["hybrid_recording-01"]) == tolist(["10.40.0.110", "10.40.0.111", "10.40.0.112", "10.40.0.113", "10.40.0.114"]), false) &&
      try(tolist(module.zoom_node.node_private_ips["hybrid_recording-02"]) == tolist(["10.40.0.120", "10.40.0.121", "10.40.0.122", "10.40.0.123", "10.40.0.124"]), false)
    )
    error_message = "Recording nodes must use five ordered, non-conflicting private addresses each."
  }

  assert {
    condition = alltrue([
      for key in ["hybrid_recording-01", "hybrid_recording-02"] :
      try(length(module.zoom_node.node_public_ips[key]) == 1, false)
    ])
    error_message = "Each Recording node must receive one EIP."
  }

  assert {
    condition     = anytrue([for request in module.zoom_node.capacity_preflight_requests : request.instance_type == "m6i.8xlarge" && request.instance_count == 2 && request.market_type == "on-demand" && request.availability_zone == "us-east-1b"])
    error_message = "Minimum Recording footprint must use two 32-vCPU, 128-GiB On-Demand instances in the existing AZ."
  }

  assert {
    condition     = try(module.zoom_node.s3_bucket_names["hybrid_recording"] == var.s3_bucket_name, false) && contains(keys(module.zoom_node.iam_instance_profile_names), "HybridRecording")
    error_message = "Recording must reuse the lab bucket with a separate workload IAM profile."
  }
}
