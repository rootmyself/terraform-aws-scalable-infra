terraform {
  required_version = ">= 1.14"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }

  # backend 값은 커밋되지 않는 ap-northeast-2.s3.tfbackend에 두고, 여기에는 부분 설정만 둔다(ADR-0002).
  backend "s3" {}
}
