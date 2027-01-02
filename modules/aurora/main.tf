locals {
  global_cluster_identifier = "${var.name}-global"
  cluster_identifier        = "${var.name}-${var.role}"
  subnet_group_name         = "${var.name}-${var.role}-subnet"
  final_snapshot_identifier = coalesce(var.final_snapshot_identifier, "${var.name}-${var.role}-final")
}

# writer 역할만 전역 클러스터를 만든다. reader 역할은 기존 전역 클러스터에 합류한다.
resource "aws_rds_global_cluster" "this" {
  count = var.role == "writer" ? 1 : 0

  global_cluster_identifier = local.global_cluster_identifier
  engine                    = var.engine
  engine_version            = var.engine_version
  storage_encrypted         = true
  deletion_protection       = var.deletion_protection
  tags                      = merge(var.tags, { Name = local.global_cluster_identifier })
}

resource "aws_db_subnet_group" "this" {
  name        = local.subnet_group_name
  description = "Aurora cluster subnet group"
  subnet_ids  = var.subnet_ids
  tags        = merge(var.tags, { Name = local.subnet_group_name })
}

# Aurora Global Database는 Secrets Manager 관리형 비밀번호를 지원하지 않아 write-only 비밀번호를 쓴다.
resource "aws_rds_cluster" "this" {
  #checkov:skip=CKV_AWS_162:IAM DB 인증은 애플리케이션 인증 방식 설계가 이번 모듈 범위 밖이라 켜지 않는다
  #checkov:skip=CKV_AWS_324:엔진(MySQL·PostgreSQL)이 미정이라 내보낼 CloudWatch 로그 목록을 확정할 수 없다
  #checkov:skip=CKV2_AWS_8:AWS Backup 계획과 보존 정책 수립이 이번 모듈 범위 밖이라 생략한다
  cluster_identifier         = local.cluster_identifier
  engine                     = var.engine
  engine_version             = var.engine_version
  port                       = var.port
  db_subnet_group_name       = aws_db_subnet_group.this.name
  vpc_security_group_ids     = var.security_group_ids
  global_cluster_identifier  = var.role == "writer" ? aws_rds_global_cluster.this[0].id : var.global_cluster_id
  source_region              = var.source_region
  master_username            = var.master_username
  master_password_wo         = var.master_password_wo
  master_password_wo_version = var.master_password_wo_version
  kms_key_id                 = var.kms_key_id
  storage_encrypted          = true
  deletion_protection        = var.deletion_protection
  skip_final_snapshot        = false
  final_snapshot_identifier  = local.final_snapshot_identifier
  # 7일은 docs/capacity.md에서 도출한 값이 아니라 운영 가정으로 둔 백업 보존 기간이다.
  backup_retention_period = 7
  copy_tags_to_snapshot   = true
  tags                    = merge(var.tags, { Name = local.cluster_identifier })

  # AWS가 채운 replication_source_identifier를 Terraform이 null로 지우면
  # 보조 클러스터가 승격되므로 ignore_changes로 보존한다.
  # engine_version 업그레이드는 전역 클러스터가 소유하고,
  # source_region은 생성 시에만 쓰이므로(ForceNew) 둘 다 변경을 무시한다.
  lifecycle {
    ignore_changes = [
      replication_source_identifier,
      engine_version,
      source_region,
    ]
  }
}

resource "aws_rds_cluster_instance" "this" {
  #checkov:skip=CKV_AWS_118:향상된 모니터링은 IAM 역할과 수집 주기 설계가 이번 모듈 범위 밖이라 생략한다
  #checkov:skip=CKV_AWS_353:Performance Insights는 보존 기간과 비용 설계가 필요해 이번 모듈 범위 밖이라 생략한다
  count = var.instance_count

  identifier                 = "${var.name}-${var.role}-${count.index + 1}"
  cluster_identifier         = aws_rds_cluster.this.id
  engine                     = var.engine
  engine_version             = aws_rds_cluster.this.engine_version
  instance_class             = var.instance_class
  availability_zone          = var.availability_zones[count.index % length(var.availability_zones)]
  publicly_accessible        = false
  copy_tags_to_snapshot      = true
  auto_minor_version_upgrade = true
  tags                       = merge(var.tags, { Name = "${var.name}-${var.role}-${count.index + 1}" })
}
