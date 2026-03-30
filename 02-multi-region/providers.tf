# DEFAULT PROVIDER - Primary Region (US East)

provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Environment = "production"
      ManagedBy   = "Terraform"
      Project     = "day14-multi-region"
      Region      = "us-east-1"
    }
  }
}

# ALIASED PROVIDER - Secondary Region (US West)

provider "aws" {
  alias  = "west"
  region = "us-west-2"

  default_tags {
    tags = {
      Environment = "production"
      ManagedBy   = "Terraform"
      Project     = "day14-multi-region"
      Region      = "us-west-2"
    }
  }
}

# ALIASED PROVIDER - EU Region (for global coverage)

provider "aws" {
  alias  = "eu"
  region = "eu-west-1"

  default_tags {
    tags = {
      Environment = "production"
      ManagedBy   = "Terraform"
      Project     = "day14-multi-region"
      Region      = "eu-west-1"
    }
  }
}