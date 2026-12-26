output "vpc_id" {
  description = "생성한 VPC의 ID"
  value       = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "availability_zones 입력 순서와 같은 순서의 공용 서브넷 ID 목록"
  value       = [for az in var.availability_zones : aws_subnet.public[az].id]
}

output "private_subnet_ids" {
  description = "availability_zones 입력 순서와 같은 순서의 사설 서브넷 ID 목록"
  value       = [for az in var.availability_zones : aws_subnet.private[az].id]
}

output "security_group_ids" {
  description = "워크로드·데이터 저장소용 보안 그룹 ID 맵(alb, ecs, cache, aurora)"
  value = {
    alb    = aws_security_group.alb.id
    ecs    = aws_security_group.ecs.id
    cache  = aws_security_group.cache.id
    aurora = aws_security_group.aurora.id
  }
}
