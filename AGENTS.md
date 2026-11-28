# Repository Guidance

## Consumer Configuration

- For requests to create or modify a Terraform caller configuration, read `docs/ai-agent-configuration.md` before writing files.
- Start from `examples/agent-starter` unless an existing deployment root already owns the infrastructure.
- Create consumer configuration outside `.terraform/modules`; installed module caches are read-only inputs.
- Treat the repository root module as the public interface. Modules below `modules/` are private implementation details.

## Verification

- Run `terraform fmt`, `terraform init`, `terraform validate`, and a reviewed `terraform plan` in the caller root.
- Run `./scripts/check-repository.sh` after changing this module or its examples.
- Preserve stable node keys and inspect every replacement before applying an existing deployment.

## Safety

- Keep AWS credentials, registration codes, passwords, state, saved plans, and `local.auto.tfvars` out of Git.
- Verify the AWS account and Region before planning or applying.
- Obtain explicit user approval before `terraform apply` or `terraform destroy`.
