resource "aws_elasticache_subnet_group" "this" {
  name        = "${var.name}-cache-subnet"
  description = "ElastiCache Redis subnet group"
  subnet_ids  = var.subnet_ids
  tags        = merge(var.tags, { Name = "${var.name}-cache-subnet" })
}

# cluster mode disabled로 두어 primary·reader 엔드포인트를 각각 제공한다.
resource "aws_elasticache_replication_group" "this" {
  #checkov:skip=CKV_AWS_191:KMS CMK 설계가 이번 모듈 범위 밖이라 AWS 관리형 키 기본 암호화를 쓴다
  #checkov:skip=CKV_AWS_31:auth token의 시크릿 전달·회전 설계가 이번 모듈 범위 밖이라 두지 않는다
  replication_group_id       = "${var.name}-cache"
  description                = "ElastiCache Redis replication group"
  engine                     = "redis"
  cluster_mode               = "disabled"
  node_type                  = var.node_type
  num_cache_clusters         = var.replica_count + 1
  port                       = var.port
  subnet_group_name          = aws_elasticache_subnet_group.this.name
  security_group_ids         = var.security_group_ids
  automatic_failover_enabled = true
  multi_az_enabled           = true
  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  tags                       = merge(var.tags, { Name = "${var.name}-cache" })
}
