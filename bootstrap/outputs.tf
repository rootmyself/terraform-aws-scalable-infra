output "state_bucket_name" {
  description = "Terraform 원격 상태를 저장하는 S3 버킷 이름"
  value       = aws_s3_bucket.state.bucket
}

output "state_bucket_arn" {
  description = "Terraform 원격 상태를 저장하는 S3 버킷 ARN"
  value       = aws_s3_bucket.state.arn
}
