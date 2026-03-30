# Day 14 — Terraform Providers, Multi-Region & Multi-Account Deployments

## What This Day Is About

On Day 14 of the 30-day Terraform challenge, the focus is on **Terraform Providers** — the plugins that allow Terraform to talk to cloud platforms like AWS.

The key skills practiced here are:
- Configuring providers with version constraints
- Deploying infrastructure across **multiple AWS regions** from a single Terraform project
- Understanding how **multi-account** deployments work using IAM role assumption
- Using **conditional deployments** to toggle regions on and off without destroying unrelated resources

> **Simply:** Think of Terraform as a blueprint tool. Instead of manually clicking through AWS to create servers and storage, you write a file that describes what you want, and Terraform builds it automatically consistently, every time. This project shows the ability to manage cloud infrastructure across multiple geographic locations and accounts from a single codebase.

---

## Project Structure

```
day_14/
├── 01-provider-basics/       # Single provider, single region
├── 02-multi-region/          # Multiple providers, multiple regions
├── 03-multi-account/         # Multi-account setup via IAM role assumption
├── images/                   # Screenshots from all tests
└── .gitignore                # Protects sensitive files from being committed
```

---

## Module 01 — Provider Basics

### What It Does

This is the foundation module. It introduces how to configure a Terraform provider and use multiple providers together in one project.

It creates:
- A **randomly named S3 bucket** in `us-east-1` using the `random` provider to generate a unique suffix
- **Versioning enabled** on the bucket so every file change is tracked and recoverable

### Key Files

**`versions.tf`** — Declares which providers are needed and their version constraints:
```hcl
terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}
```
> The `~> 5.0` means "use version 5.x but not 6.0 or higher." This prevents surprise breaking changes.

**`providers.tf`** — Configures the AWS provider with a region and default tags applied to every resource automatically:
```hcl
provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Environment = "dev"
      ManagedBy   = "Terraform"
      Project     = "day14-provider-basics"
    }
  }
}
```

**`main.tf`** — Creates the bucket with a random name suffix and enables versioning:
```hcl
resource "random_pet" "bucket_suffix" {
  length = 2
}

resource "aws_s3_bucket" "example" {
  bucket = "day14-basic-${random_pet.bucket_suffix.id}"
}

resource "aws_s3_bucket_versioning" "example" {
  bucket = aws_s3_bucket.example.id

  versioning_configuration {
    status = "Enabled"
  }
}
```

---

### Tests — Module 01

#### Step 1: Examine the Lock File

After running `terraform init`, Terraform creates a `.terraform.lock.hcl` file. This locks the exact provider versions so every team member and every pipeline uses the same version.

![Lock file created](images/01-.terraform.lock.hcl%20created.png)

![Examine lock file](images/01-Examine%20Lock%20File.png)

#### Step 2: Plan and Apply

Running `terraform apply` shows Terraform's execution plan before making any changes. You confirm, and it builds the resources.

What to verify:
- S3 bucket created with a random name suffix
- Versioning enabled on the bucket

#### Step 3: Verify Resources

After applying, the bucket appears in AWS with versioning active.

![Verify resources](images/01-Verify%20Resources.png)

> **Expected result:** One S3 bucket with a random two-word suffix (e.g., `day14-basic-happy-fox`) created in `us-east-1`.

---

## Module 02 — Multi-Region Deployment

### What It Does

This module deploys S3 buckets across **three AWS regions simultaneously** using Terraform's provider alias feature. Each bucket has versioning and AES-256 encryption enabled.

Regions used:
| Provider Alias | Region | Purpose |
|---|---|---|
| *(default)* | `us-east-1` | Primary / US East |
| `aws.west` | `us-west-2` | Secondary / US West |
| `aws.eu` | `eu-west-1` | EU coverage |

The west and EU buckets are **conditional** — they can be toggled on or off with a variable without affecting the primary bucket.

### Key Files

**`providers.tf`** — Three provider instances, one default and two with aliases:
```hcl
provider "aws" {
  region = "us-east-1"
  # default_tags omitted for brevity
}

provider "aws" {
  alias  = "west"
  region = "us-west-2"
}

provider "aws" {
  alias  = "eu"
  region = "eu-west-1"
}
```
> **Why aliases?** Terraform only allows one default provider per type. Aliases let you have multiple instances of the same provider (AWS) each pointing to a different region or account.

**`variables.tf`** — Controls which regions are active:
```hcl
variable "bucket_prefix" {
  default = "day14-multi-region"
}

variable "enable_west_region" {
  type    = bool
  default = true
}

variable "enable_eu_region" {
  type    = bool
  default = true
}
```

**`main.tf`** — Resources for each region. The west and EU resources use `count` for conditional creation and explicitly reference their provider alias:
```hcl
# Primary — uses default provider (us-east-1), no provider argument needed
resource "aws_s3_bucket" "primary" {
  bucket = "${var.bucket_prefix}-primary-us-east-1"
}

# West — explicitly references the aliased provider
resource "aws_s3_bucket" "west" {
  count    = var.enable_west_region ? 1 : 0
  provider = aws.west
  bucket   = "${var.bucket_prefix}-west-us-west-2"
}

# EU — explicitly references the aliased provider
resource "aws_s3_bucket" "eu" {
  count    = var.enable_eu_region ? 1 : 0
  provider = aws.eu
  bucket   = "${var.bucket_prefix}-eu-eu-west-1"
}
```

**`outputs.tf`** — Exposes bucket ARNs and regions, handles the conditional case gracefully:
```hcl
output "eu_bucket_arn" {
  value = var.enable_eu_region ? aws_s3_bucket.eu[0].arn : "Not created"
}

output "all_buckets" {
  value = compact([
    aws_s3_bucket.primary.id,
    var.enable_west_region ? aws_s3_bucket.west[0].id : "",
    var.enable_eu_region ? aws_s3_bucket.eu[0].id : ""
  ])
}
```
> `compact()` removes empty strings from the list, so disabled regions don't show up as blank entries.

---

### Tests — Module 02

#### Step 1: Plan Multi-Region Deployment

Running `terraform plan` shows which provider each resource will use — this is the key thing to verify before applying.

What to verify in the plan output:
- `aws_s3_bucket.primary` — no provider argument (uses default `us-east-1`)
- `aws_s3_bucket.west[0]` — shows `provider = aws.west` (`us-west-2`)
- `aws_s3_bucket.eu[0]` — shows `provider = aws.eu` (`eu-west-1`)

![Provider references in plan](images/02-provider%20references%20in%20plan.png)

#### Step 2: Apply Multi-Region Resources

Running `terraform apply` creates all three buckets across all three regions in a single operation.

What happens:
- Bucket created in `us-east-1` via the default provider
- Bucket created in `us-west-2` via the `aws.west` aliased provider
- Bucket created in `eu-west-1` via the `aws.eu` aliased provider

![Apply output](images/02-terraform-apply-output.png)

#### Step 3: Verify Cross-Region Creation

After applying, each region is queried independently using the AWS CLI to confirm the buckets exist where expected.

**Verify us-east-1:**
```bash
aws s3api list-buckets --region us-east-1 --query 'Buckets[?contains(Name, `day14-multi-region`)]'
```
![Verify us-east-1](images/02-Verify%20us-east-1.png)

**Verify us-west-2:**
```bash
aws s3api list-buckets --region us-west-2 --query 'Buckets[?contains(Name, `day14-multi-region`)]'
```
![Verify us-west-2](images/02-Verify%20us-west-2.png)

**Verify eu-west-1:**
```bash
aws s3api list-buckets --region eu-west-1 --query 'Buckets[?contains(Name, `day14-multi-region`)]'
```
![Verify eu-west-1](images/02-Verify%20eu-west-1.png)

> **Expected:** Buckets appear in all three region outputs.

#### Step 4: Check Terraform Outputs

```bash
terraform output
```

Expected output:
```
primary_bucket_arn    = "arn:aws:s3:::day14-multi-region-primary-us-east-1"
primary_bucket_region = "us-east-1"
west_bucket_arn       = "arn:aws:s3:::day14-multi-region-west-us-west-2"
west_bucket_region    = "us-west-2"
eu_bucket_arn         = "arn:aws:s3:::day14-multi-region-eu-eu-west-1"
eu_bucket_region      = "eu-west-1"
all_buckets = [
  "day14-multi-region-primary-us-east-1",
  "day14-multi-region-west-us-west-2",
  "day14-multi-region-eu-eu-west-1",
]
```

![Terraform outputs](images/02-terraform-output.png)

#### Step 5: Test Conditional Deployment — Disable EU

This test proves that variables can control which regions are active without touching unrelated resources.

```bash
terraform apply -var="enable_eu_region=false" -auto-approve
```

What to verify:
- EU bucket is destroyed
- Primary and west buckets remain untouched

```bash
terraform output eu_bucket_arn
```

![Disable EU](images/02-Conditional%20Deployment%20(Disable%20EU).png)

Expected output:
```
"Not created"
```

![EU bucket ARN output](images/02-terraform%20output%20eu_bucket_arn.png)

#### Step 6: Re-enable EU

```bash
terraform apply -var="enable_eu_region=true" -auto-approve
```

Terraform recreates only the EU bucket — the other two are untouched.

![Re-enable EU](images/02-Re-enable%20EU.png)

#### Step 7: Final Destroy

```bash
terraform destroy -auto-approve
```

Then verify all buckets are gone:
```bash
aws s3api list-buckets --region us-east-1 --query 'Buckets[?contains(Name, `day14-multi-region`)]'
aws s3api list-buckets --region us-west-2 --query 'Buckets[?contains(Name, `day14-multi-region`)]'
aws s3api list-buckets --region eu-west-1 --query 'Buckets[?contains(Name, `day14-multi-region`)]'
```

![Empty lists after destroy](images/02-Empty%20lists%20(no%20buckets%20found).png)

> **Expected:** All three queries return empty lists — no buckets found.

---

## Module 03 — Multi-Account Setup

### What It Does (Conceptual — No Second Account Available)

This module extends the provider alias pattern from multi-region to **multi-account**. Instead of pointing different provider instances at different regions, you point them at different AWS accounts using IAM role assumption.

> **Simply:** Large companies don't put everything in one AWS account. They separate environments (dev, staging, production) or business units into different accounts for security and billing isolation. This module shows how Terraform can deploy to multiple accounts in a single run.

### The Provider Configuration

```hcl
# Default provider — your primary/management account
provider "aws" {
  region = "us-east-1"
}

# Secondary account provider — assumes a role in the target account
provider "aws" {
  alias  = "secondary"
  region = "us-east-1"

  assume_role {
    role_arn = "arn:aws:iam::${var.secondary_account_id}:role/TerraformDeployRole"
  }
}
```

### How It Works

1. Terraform runs using credentials from your **primary (management) account**
2. When a resource uses `provider = aws.secondary`, Terraform calls AWS STS (Security Token Service) to **assume a role** in the secondary account
3. AWS returns temporary credentials scoped to that role
4. Terraform uses those temporary credentials to create resources in the secondary account

This is the standard AWS pattern for cross-account access, no long-lived credentials are stored for the secondary account.

### What IAM Permissions `TerraformDeployRole` Would Need

This role lives in the **secondary account** and must trust the primary account to assume it.

**Trust Policy** (who can assume this role):
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::<PRIMARY_ACCOUNT_ID>:root"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

**Permission Policy** (what the role can do — scoped to what Terraform needs to deploy):
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:CreateBucket",
        "s3:DeleteBucket",
        "s3:PutBucketVersioning",
        "s3:GetBucketVersioning",
        "s3:PutEncryptionConfiguration",
        "s3:GetEncryptionConfiguration",
        "s3:PutBucketTagging",
        "s3:GetBucketTagging",
        "s3:ListBucket"
      ],
      "Resource": "*"
    }
  ]
}
```

> **Security note:** In production, the `Resource` field should be scoped to specific bucket ARNs rather than `*`. The primary account's IAM user or role also needs `sts:AssumeRole` permission targeting the `TerraformDeployRole` ARN.

### What the Plan Output Would Show

If this were deployed against a real secondary account, `terraform plan` would show resources grouped by provider, some under the default provider (primary account) and others explicitly tagged with `provider = aws.secondary` (secondary account). The plan output makes it visually clear which account each resource belongs to, making cross-account deployments auditable and predictable.

---

## Key Learnings

### 1. Providers Are the Bridge Between Terraform and the Cloud
Without a provider, Terraform has no way to talk to AWS. The provider handles authentication, API calls, and translates your `.tf` files into real cloud resources.

### 2. Provider Aliases Unlock Multi-Region and Multi-Account Deployments
A single provider type (like `aws`) can be instantiated multiple times with different configurations. Resources explicitly reference which instance to use via `provider = aws.alias_name`. Resources without a `provider` argument always use the default instance.

### 3. The Lock File Ensures Consistency
`.terraform.lock.hcl` records the exact provider version used. This means your colleague running the same code six months later gets the same provider version; no surprise behavior from version drift.

### 4. `count` Makes Resources Conditional
Using `count = var.enable_eu_region ? 1 : 0` means the resource is created when the variable is `true` and destroyed when it's `false`. This is a clean pattern for toggling infrastructure without duplicating code.

### 5. IAM Role Assumption Is the Secure Way to Do Multi-Account
Never store credentials for a secondary account. Instead, grant the primary account permission to assume a role in the secondary account. AWS handles the temporary credential exchange — this is the principle of least privilege in action.

### 6. `default_tags` Reduces Repetition
Defining tags at the provider level means every resource automatically inherits them. You don't have to add a `tags` block to every single resource and you can't accidentally forget to tag something.

---

## Conclusion

This project demonstrates a production-relevant pattern used by cloud engineers at companies of all sizes: **managing infrastructure across multiple AWS regions and accounts from a single, version-controlled Terraform codebase.**

The progression across the three modules tells a clear story:
- **Module 01** — Get comfortable with providers, versioning, and the basics
- **Module 02** — Scale out geographically using provider aliases and conditional deployments
- **Module 03** — Scale out organizationally using IAM role assumption for cross-account access

> **Simply:** The ability to deploy and manage cloud infrastructure across multiple regions and accounts is a core skill for any cloud or DevOps engineer. This project shows not just that the code works, but that it was tested methodically, each step verified, each edge case (like disabling a region) confirmed. That discipline is what separates reliable infrastructure from fragile one-off setups.

---

---

## Connect With Me

If you found this project helpful or want to follow along with the rest of the challenge:

- [LinkedIn — Belinda Ntinyari](https://www.linkedin.com/in/belinda-ntinyari/)
- [Medium — @ntinyaribelinda](https://medium.com/@ntinyaribelinda)

---

*Part of the [30 Days Terraform Challenge](https://github.com) — Day 14*
