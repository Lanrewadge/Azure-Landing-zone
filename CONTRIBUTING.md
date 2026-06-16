# Contributing

## Adding a new module

1. Create a folder under `modules/<module-name>/`
2. Add `main.tf`, `variables.tf`, `outputs.tf`, and `README.md`
3. Follow the naming convention: `rg-{workload}-{purpose}-{env}-{instance}` (e.g. `rg-myapp-network-prod-001`)
4. Every resource must have `tags = var.tags`
5. Sensitive outputs must have `sensitive = true`
6. Write a README that includes: what it deploys, an ASCII architecture diagram, when to use it, and a variables/outputs table

## Making changes to existing modules

- **Do not hardcode subscription IDs, tenant IDs, or email addresses.** Everything org-specific goes in `terraform.tfvars` which is gitignored.
- **Keep modules generic.** No organisation names in resource names or descriptions.
- **One resource per logical unit.** Don't pack multiple unrelated things into one module.
- If you rename a variable, update all callers and the README table.

## Branch and PR flow

```
main            ← protected, requires PR + 1 approval + passing CI
  └── feature/<name>    ← your working branch
  └── fix/<name>        ← bug fixes
  └── chore/<name>      ← non-functional changes (docs, formatting)
```

1. Branch from `main`
2. Make your changes
3. Run `make fmt validate` before pushing
4. Open a PR — the CI pipeline will run `terraform plan` for both nonprod and prod and post the output as a comment
5. Get one approval
6. Merge — CI runs `terraform apply` against nonprod first, then prod (requires manual approval in GitHub Environments)

## Local development checklist

```bash
# 1. Format
make fmt

# 2. Validate (no backend required)
make validate

# 3. Plan against nonprod
./scripts/init.sh nonprod
./scripts/plan.sh nonprod

# 4. Review the plan output, then apply
./scripts/apply.sh nonprod
```

## File naming conventions

| File | Purpose |
|------|---------|
| `main.tf` | All resource blocks |
| `variables.tf` | All `variable` blocks with descriptions and validations |
| `outputs.tf` | All `output` blocks with descriptions |
| `locals.tf` | Computed values — no resource blocks |
| `terraform.tf` | `terraform {}` block, providers, backend |
| `README.md` | Human-readable docs for the module |

## What NOT to commit

- `terraform.tfvars` with real values (gitignored)
- `.terraform/` directories (gitignored)
- `*.tfstate` files (gitignored)
- `*.tfplan` files (gitignored)
- Any real subscription IDs, tenant IDs, or email addresses in `.tf` files
