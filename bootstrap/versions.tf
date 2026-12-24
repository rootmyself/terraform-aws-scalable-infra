terraform {
  required_version = ">= 1.14"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }

  # bootstrap은 상태 버킷 자체를 만들므로 원격 백엔드를 둘 수 없어 local state를 사용한다(ADR-0002).
}
