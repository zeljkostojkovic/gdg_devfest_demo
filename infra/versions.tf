terraform {
  required_version = ">= 1.5" # tested with 1.17.3; also validates on 1.5.7 and 1.8.3

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.100.0" # 6.23.0+ reads bucket tags via S3 Control, which the emulator can't serve yet (aws/aws-emulator#56)
    }
    archive = {
      source  = "hashicorp/archive"
      version = "2.8.1" # zips the Lambda code locally
    }
  }
}
