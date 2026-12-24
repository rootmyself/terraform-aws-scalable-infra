provider "aws" {
  # 리전 환경의 리소스는 해당 리전에서 관리한다.
  region = "ap-northeast-2"

  default_tags {
    tags = {
      ManagedBy = "terraform"
      Root      = "envs/ap-northeast-2"
    }
  }
}
