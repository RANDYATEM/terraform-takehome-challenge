# terraform-takehome-challenge

A small API (API Gateway HTTP API -> Lambda inside a VPC) that returns a build ID, written in Terraform. It runs locally against MiniStack (a local AWS emulator), and is structured so staging and prod can be deployed from the same code with different settings.

## Layout

```text
code/ Lambda source (Node.js)
modules/
network/ VPC, subnets, NAT gateways, route tables
api/ Lambda, IAM, security group, API Gateway, log groups
environments/
local/ Deploys to MiniStack (the default for development)
staging/ Real AWS, remote state in S3
prod/ Real AWS, remote state in S3, 3 AZs, a NAT gateway per AZ
.github/workflows/ CI: formatting, validation and tests
```

## Local development

Requirements: Docker, Node.js and Terraform 1.15.8 (see `.tool-versions`).

```bash
docker compose up -d
(cd code && npm install)
cd environments/local
terraform init
terraform apply
curl "$(terraform output -raw api_url)"
```

## Tests

The tests use a mocked AWS provider, so they need no Docker and no credentials.

```bash
(cd modules/network && terraform init -backend=false && terraform test)
(cd modules/api && terraform init -backend=false && terraform test)
```

## Environments

| | local | staging | prod |
|---|---|---|---|
| Target | MiniStack | AWS | AWS |
| Availability zones | 2 | 2 | 3 |
| NAT gateways | 1 shared | 1 shared | 1 per AZ |
| Lambda memory | 128 MB | 256 MB | 512 MB |
| Log retention | 7 days | 14 days | 90 days |
| API throttle (rate / burst) | 50 / 100 | 50 / 100 | 200 / 400 |
| VPC CIDR | 10.0.0.0/16 | 10.10.0.0/16 | 10.20.0.0/16 |

Each environment is a thin folder that calls the two modules with its own `terraform.tfvars`. To add an environment, copy a folder, edit `terraform.tfvars` and change the state key in `backend.tf`. `terraform.tfvars` holds settings only. Never put credentials in it.

Staging and prod are validated in CI but not applied from this repo.

## Remote state

Staging and prod keep state in S3 with native locking (`use_lockfile`), so a team shares one state and cannot apply at the same time. Put the real bucket name in `backend.hcl`, then:

```bash
terraform init -backend-config=backend.hcl
```

Local uses a local state file, which is git-ignored.

## Design decisions

- **Modules and environments are separate.** The modules know nothing about which environment they are in. Everything environment-specific comes in through variables.
- **The emulator belongs to the `local` environment.** Only its provider points at MiniStack, so staging or prod code can never be run against `localhost` by accident.
- **Least privilege.** The Lambda role can only write to its own log group, plus the AWS-managed VPC access policy that Lambda needs. The Lambda security group allows no inbound and HTTPS only outbound.
- **Cost versus resilience is a setting.** `single_nat_gateway` and `az_count` trade cost for availability. Local and staging are cheap, prod is resilient.
- **Operations basics are on by default.** Log retention, API access logs and throttling are all set.

## Known gaps and next steps

- `npm install` reports vulnerabilities in the starter Lambda's dependencies. I did not run `npm audit fix`, because that changes the application code.
- Staging and prod were validated, not applied, because no AWS account was used.
- There are no secrets today. If one is needed, read it at runtime from SSM Parameter Store or Secrets Manager, with IAM scoped to that one parameter. Never put it in tfvars or Terraform state.
- CI does not deploy. I would add a GitHub OIDC role per environment, a plan on every pull request and an apply after approval.
- Add security scanning (trivy or checkov), pre-commit hooks, and API authentication or a WAF.

## Versioning

- **Terraform** is pinned in `.tool-versions` and CI reads the same version. Each environment sets `required_version`, so an older binary fails fast.
- **Providers** use a pessimistic constraint (`~> 6.60`), so patch and minor updates are allowed but a major upgrade is a deliberate change. Each environment commits its `.terraform.lock.hcl`, so everyone and CI install identical provider builds.
- **Modules** are called by relative path inside this repo, so they always change together with the environments. If they were shared across repos, I would publish them from their own repo, tag releases (`v1.2.0`) and pin with `source = "git::https://...//modules/api?ref=v1.2.0"`. Each environment upgrades on its own schedule, staging first, prod after.
- **Releases** of this repo are git tags with semantic versions. A change to a module's inputs or outputs that breaks callers is a major version.
- **Application images** (for the ECS scenario) are tagged with the git SHA and never reused, so any deploy can be traced and rolled back.
