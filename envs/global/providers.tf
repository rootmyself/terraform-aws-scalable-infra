provider "aws" {
  # CloudFront·WAF 등 전역 리소스는 us-east-1에서 관리한다.
  region = "us-east-1"

  default_tags {
    tags = {
      ManagedBy = "terraform"
      Root      = "envs/global"
    }
  }
}
