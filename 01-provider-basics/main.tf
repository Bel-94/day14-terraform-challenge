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