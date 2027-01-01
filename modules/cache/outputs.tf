output "primary_endpoint_address" {
  description = "쓰기 요청용 기본 엔드포인트 주소"
  value       = aws_elasticache_replication_group.this.primary_endpoint_address
}

output "reader_endpoint_address" {
  description = "읽기 요청용 엔드포인트 주소"
  value       = aws_elasticache_replication_group.this.reader_endpoint_address
}

output "port" {
  description = "Redis 포트"
  value       = aws_elasticache_replication_group.this.port
}
