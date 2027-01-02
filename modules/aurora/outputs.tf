output "global_cluster_id" {
  description = "Aurora 전역 클러스터 ID. writer 역할은 새로 만든 전역 클러스터 ID, reader 역할은 입력으로 받은 ID"
  value       = var.role == "writer" ? aws_rds_global_cluster.this[0].id : var.global_cluster_id
}

output "writer_endpoint" {
  description = "쓰기 리전의 쓰기 엔드포인트. 읽기 리전 보조 클러스터에는 활성 쓰기 엔드포인트가 없으므로 reader 역할에서는 null"
  value       = var.role == "writer" ? aws_rds_cluster.this.endpoint : null
}

output "reader_endpoint" {
  description = "읽기 엔드포인트 주소"
  value       = aws_rds_cluster.this.reader_endpoint
}

output "port" {
  description = "Aurora 데이터베이스 포트"
  value       = aws_rds_cluster.this.port
}
