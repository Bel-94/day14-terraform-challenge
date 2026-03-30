# PRIMARY REGION RESOURCES (us-east-1) - Default Provider

resource "aws_s3_bucket" "primary" {
  bucket = "${var.bucket_prefix}-primary-us-east-1"
}

resource "aws_s3_bucket_versioning" "primary" {
  bucket = aws_s3_bucket.primary.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "primary" {
  bucket = aws_s3_bucket.primary.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# SECONDARY REGION RESOURCES (us-west-2) - Aliased Provider

resource "aws_s3_bucket" "west" {
  count = var.enable_west_region ? 1 : 0

  provider = aws.west # Explicit alias reference

  bucket = "${var.bucket_prefix}-west-us-west-2"
}

resource "aws_s3_bucket_versioning" "west" {
  count = var.enable_west_region ? 1 : 0

  provider = aws.west

  bucket = aws_s3_bucket.west[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "west" {
  count = var.enable_west_region ? 1 : 0

  provider = aws.west

  bucket = aws_s3_bucket.west[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# EU REGION RESOURCES (eu-west-1) - Aliased Provider

resource "aws_s3_bucket" "eu" {
  count = var.enable_eu_region ? 1 : 0

  provider = aws.eu # Explicit alias reference

  bucket = "${var.bucket_prefix}-eu-eu-west-1"
}

resource "aws_s3_bucket_versioning" "eu" {
  count = var.enable_eu_region ? 1 : 0

  provider = aws.eu

  bucket = aws_s3_bucket.eu[0].id

  versioning_configuration {
    status = "Enabled"
  }
}