output "primary_bucket_arn" {
  description = "ARN of primary bucket in us-east-1"
  value       = aws_s3_bucket.primary.arn
}

output "primary_bucket_region" {
  description = "Region of primary bucket"
  value       = "us-east-1"
}

output "west_bucket_arn" {
  description = "ARN of west bucket in us-west-2"
  value       = var.enable_west_region ? aws_s3_bucket.west[0].arn : "Not created"
}

output "west_bucket_region" {
  description = "Region of west bucket"
  value       = var.enable_west_region ? "us-west-2" : "Not created"
}

output "eu_bucket_arn" {
  description = "ARN of EU bucket in eu-west-1"
  value       = var.enable_eu_region ? aws_s3_bucket.eu[0].arn : "Not created"
}

output "eu_bucket_region" {
  description = "Region of EU bucket"
  value       = var.enable_eu_region ? "eu-west-1" : "Not created"
}

output "all_buckets" {
  description = "List of all created buckets"
  value = compact([
    aws_s3_bucket.primary.id,
    var.enable_west_region ? aws_s3_bucket.west[0].id : "",
    var.enable_eu_region ? aws_s3_bucket.eu[0].id : ""
  ])
}