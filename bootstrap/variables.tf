variable "region" {
  description = "Terraform 상태 버킷을 만들 AWS 리전"
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Terraform 원격 상태를 저장할 S3 버킷 이름(전역에서 고유해야 함)"
  type        = string
}
