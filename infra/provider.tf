# Points the AWS provider at the local AWS Emulator.
provider "aws" {
  region            = "us-east-1"
  s3_use_path_style = true

  endpoints {
    s3         = "https://127.0.0.1:9297"
    sts        = "https://127.0.0.1:9297"
    cloudfront = "https://127.0.0.1:9297"
    dynamodb   = "https://127.0.0.1:9297"
    iam        = "https://127.0.0.1:9297"
    lambda     = "https://127.0.0.1:9297"
  }
}

# The same provider for real AWS:
#
# provider "aws" {
#   region = "us-east-1"
# }
