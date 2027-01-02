output "global_cluster_id" {
  description = "Aurora 전역 클러스터 ID. writer 역할은 새로 만든 전역 클러스터 ID, reader 역할은 입력으로 받은 ID"
  value       = var.role == "writer" ? aws_rds_global_cluster.this[0].id : var.global_cluster_id
}

output "writer_endpoint" {
  description = "전역 클러스터의 쓰기 엔드포인트. writer 역할에서는 장애 조치를 따라 새 쓰기 리전을 가리키는 aws_rds_global_cluster.endpoint를 쓰고, reader 역할에서는 null. role은 최초 프로비저닝 기준이며 장애 조치 후 바꾸지 않는다"
  value       = var.role == "writer" ? aws_rds_global_cluster.this[0].endpoint : null
}

output "reader_endpoint" {
  description = "읽기 엔드포인트 주소"
  value       = aws_rds_cluster.this.reader_endpoint
}

output "port" {
  description = "Aurora 데이터베이스 포트"
  value       = aws_rds_cluster.this.port
}
