variable "bucket_prefix" {
  description = "Prefix for S3 bucket names"
  type        = string
  default     = "day14-multi-region"
}

variable "enable_west_region" {
  description = "Whether to deploy resources in us-west-2"
  type        = bool
  default     = true
}

variable "enable_eu_region" {
  description = "Whether to deploy resources in eu-west-1"
  type        = bool
  default     = true
}