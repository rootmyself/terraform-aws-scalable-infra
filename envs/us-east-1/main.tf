variable "state_bucket" {
  description = "Terraform 원격 상태를 저장하는 S3 버킷 이름(전역에서 고유해야 함)"
  type        = string
}

variable "state_region" {
  description = "Terraform 원격 상태 버킷이 위치한 AWS 리전"
  type        = string
  default     = "us-east-1"
}

# envs/global에는 아직 출력이 없고, 이후 슬라이스에서 추가되는 출력을
# data.terraform_remote_state.global.outputs로 참조한다(ADR-0002).
# envs/global 출력이 아직 정의되지 않아 미사용으로 판정된다. 출력을 참조하게 되면 제거한다.
# tflint-ignore: terraform_unused_declarations
data "terraform_remote_state" "global" {
  backend = "s3"

  config = {
    bucket = var.state_bucket
    key    = "envs/global/terraform.tfstate"
    region = var.state_region
  }
}
