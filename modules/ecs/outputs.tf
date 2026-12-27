output "alb_dns_name" {
  description = "ALB DNS 이름"
  value       = aws_lb.this.dns_name
}
output "alb_zone_id" {
  description = "ALB 호스팅 영역 ID"
  value       = aws_lb.this.zone_id
}
output "cluster_name" {
  description = "ECS 클러스터 이름"
  value       = aws_ecs_cluster.this.name
}
output "service_name" {
  description = "ECS 서비스 이름"
  value       = aws_ecs_service.app.name
}
output "target_group_arn" {
  description = "ALB 대상 그룹 ARN"
  value       = aws_lb_target_group.this.arn
}
output "task_role_name" {
  description = "데이터 저장소 모듈이 태스크 권한을 나중에 부여할 때 쓰는 ECS 태스크 역할 이름"
  value       = aws_iam_role.task.name
}
