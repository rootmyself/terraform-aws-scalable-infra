mock_provider "aws" {}

variables {
  name                       = "app"
  role                       = "writer"
  engine                     = "aurora-postgresql"
  engine_version             = "16.4"
  port                       = 5432
  subnet_ids                 = ["subnet-00000000000000001", "subnet-00000000000000002", "subnet-00000000000000003"]
  availability_zones         = ["ap-northeast-2a", "ap-northeast-2b", "ap-northeast-2c"]
  security_group_ids         = ["sg-00000000000000001"]
  master_username            = "appadmin"
  master_password_wo         = "aaaaaaaa"
  master_password_wo_version = 1
}

run "writer_defaults" {
  command = plan

  override_resource {
    target          = aws_rds_global_cluster.this
    override_during = plan
    values = {
      id = "app-global"
    }
  }

  override_resource {
    target          = aws_rds_cluster.this
    override_during = plan
    values = {
      endpoint        = "app-writer.example"
      reader_endpoint = "app-reader.example"
    }
  }

  assert {
    condition = alltrue([
      length(aws_rds_global_cluster.this) == 1,
      aws_rds_global_cluster.this[0].global_cluster_identifier == "app-global",
      aws_rds_global_cluster.this[0].engine == "aurora-postgresql",
      aws_rds_global_cluster.this[0].engine_version == "16.4",
      aws_rds_global_cluster.this[0].storage_encrypted == true,
      aws_rds_global_cluster.this[0].deletion_protection == true,
    ])
    error_message = "writer 역할의 전역 클러스터 설정이 설계와 다릅니다."
  }

  assert {
    condition = alltrue([
      aws_rds_cluster.this.cluster_identifier == "app-writer",
      aws_rds_cluster.this.engine == "aurora-postgresql",
      aws_rds_cluster.this.engine_version == "16.4",
      aws_rds_cluster.this.port == 5432,
      aws_rds_cluster.this.global_cluster_identifier == "app-global",
      aws_rds_cluster.this.master_username == "appadmin",
      aws_rds_cluster.this.master_password_wo_version == 1,
      aws_rds_cluster.this.storage_encrypted == true,
      aws_rds_cluster.this.deletion_protection == true,
      aws_rds_cluster.this.skip_final_snapshot == false,
      aws_rds_cluster.this.final_snapshot_identifier == "app-writer-final",
      aws_rds_cluster.this.backup_retention_period == 7,
      aws_rds_cluster.this.copy_tags_to_snapshot == true,
      aws_rds_cluster.this.publicly_accessible == false,
    ])
    error_message = "writer 역할의 리전 클러스터 설정이 설계와 다릅니다."
  }

  assert {
    condition = alltrue([
      length(aws_rds_cluster_instance.this) == 2,
      aws_rds_cluster_instance.this[0].identifier == "app-writer-1",
      aws_rds_cluster_instance.this[1].identifier == "app-writer-2",
      aws_rds_cluster_instance.this[0].instance_class == "db.r7g.4xlarge",
      aws_rds_cluster_instance.this[1].instance_class == "db.r7g.4xlarge",
      aws_rds_cluster_instance.this[0].availability_zone == "ap-northeast-2a",
      aws_rds_cluster_instance.this[1].availability_zone == "ap-northeast-2b",
      aws_rds_cluster_instance.this[0].publicly_accessible == false,
      aws_rds_cluster_instance.this[0].copy_tags_to_snapshot == true,
    ])
    error_message = "writer 역할의 인스턴스 기본값·가용 영역 분산이 docs/capacity.md의 Aurora 절과 다릅니다."
  }

  assert {
    condition = alltrue([
      output.global_cluster_id == "app-global",
      output.writer_endpoint == "app-writer.example",
      output.reader_endpoint == "app-reader.example",
      output.port == 5432,
    ])
    error_message = "writer 역할의 출력이 설계와 다릅니다."
  }
}

run "writer_custom_instances_spread_modulo" {
  command = plan

  variables {
    engine         = "aurora-mysql"
    engine_version = "8.0.mysql_aurora.3.08.0"
    port           = 3306
    instance_class = "db.r7g.2xlarge"
    instance_count = 4
    kms_key_id     = "arn:aws:kms:ap-northeast-2:000000000000:key/00000000-0000-0000-0000-000000000000"
    tags           = { Environment = "test" }
  }

  assert {
    condition = alltrue([
      aws_rds_cluster.this.engine == "aurora-mysql",
      aws_rds_cluster.this.port == 3306,
      aws_rds_cluster.this.kms_key_id == "arn:aws:kms:ap-northeast-2:000000000000:key/00000000-0000-0000-0000-000000000000",
      length(aws_rds_cluster_instance.this) == 4,
      alltrue([for i in aws_rds_cluster_instance.this : i.instance_class == "db.r7g.2xlarge"]),
      aws_rds_cluster_instance.this[0].availability_zone == "ap-northeast-2a",
      aws_rds_cluster_instance.this[1].availability_zone == "ap-northeast-2b",
      aws_rds_cluster_instance.this[2].availability_zone == "ap-northeast-2c",
      aws_rds_cluster_instance.this[3].availability_zone == "ap-northeast-2a",
      aws_rds_cluster.this.tags["Environment"] == "test",
    ])
    error_message = "사용자 지정 값과 가용 영역 순환 배치가 반영되지 않았습니다."
  }
}

run "reader_creates_regional_cluster_only" {
  command = plan

  override_resource {
    target          = aws_rds_cluster.this
    override_during = plan
    values = {
      endpoint        = "app-reader-writer.example"
      reader_endpoint = "app-reader.example"
    }
  }

  variables {
    role                       = "reader"
    global_cluster_id          = "app-global"
    kms_key_id                 = "arn:aws:kms:eu-west-1:000000000000:key/00000000-0000-0000-0000-000000000000"
    master_username            = null
    master_password_wo         = null
    master_password_wo_version = null
  }

  assert {
    condition     = length(aws_rds_global_cluster.this) == 0
    error_message = "reader 역할은 전역 클러스터를 만들면 안 됩니다."
  }

  assert {
    condition = alltrue([
      aws_rds_cluster.this.cluster_identifier == "app-reader",
      aws_rds_cluster.this.global_cluster_identifier == "app-global",
      aws_rds_cluster.this.kms_key_id == "arn:aws:kms:eu-west-1:000000000000:key/00000000-0000-0000-0000-000000000000",
      aws_rds_cluster.this.master_password_wo_version == null,
      aws_rds_cluster.this.storage_encrypted == true,
      aws_rds_cluster.this.deletion_protection == true,
      aws_rds_cluster.this.skip_final_snapshot == false,
      aws_rds_cluster.this.copy_tags_to_snapshot == true,
      length(aws_rds_cluster_instance.this) == 2,
      aws_rds_cluster_instance.this[0].identifier == "app-reader-1",
      aws_rds_cluster_instance.this[1].identifier == "app-reader-2",
    ])
    error_message = "reader 역할의 리전 클러스터 설정이 설계와 다릅니다."
  }

  assert {
    condition = alltrue([
      output.global_cluster_id == "app-global",
      output.writer_endpoint == null,
      output.reader_endpoint == "app-reader.example",
      output.port == 5432,
    ])
    error_message = "reader 역할의 출력이 설계와 다릅니다."
  }
}

run "rejects_invalid_role" {
  command = plan

  variables {
    role = "primary"
  }

  expect_failures = [var.role]
}

run "rejects_invalid_engine" {
  command = plan

  variables {
    engine = "mysql"
  }

  expect_failures = [var.engine]
}

run "rejects_empty_engine_version" {
  command = plan

  variables {
    engine_version = " "
  }

  expect_failures = [var.engine_version]
}

run "rejects_port_below_min" {
  command = plan

  variables {
    port = 0
  }

  expect_failures = [var.port]
}

run "rejects_port_above_max" {
  command = plan

  variables {
    port = 70000
  }

  expect_failures = [var.port]
}

run "rejects_non_integer_port" {
  command = plan

  variables {
    port = 5432.5
  }

  expect_failures = [var.port]
}

run "rejects_fewer_than_three_subnets" {
  command = plan

  variables {
    subnet_ids = ["subnet-00000000000000001", "subnet-00000000000000002"]
  }

  expect_failures = [var.subnet_ids]
}

run "rejects_duplicate_subnets" {
  command = plan

  variables {
    subnet_ids = ["subnet-00000000000000001", "subnet-00000000000000001", "subnet-00000000000000003"]
  }

  expect_failures = [var.subnet_ids]
}

run "rejects_fewer_than_two_availability_zones" {
  command = plan

  variables {
    availability_zones = ["ap-northeast-2a"]
  }

  expect_failures = [var.availability_zones]
}

run "rejects_duplicate_availability_zones" {
  command = plan

  variables {
    availability_zones = ["ap-northeast-2a", "ap-northeast-2a"]
  }

  expect_failures = [var.availability_zones]
}

run "rejects_empty_security_group_ids" {
  command = plan

  variables {
    security_group_ids = []
  }

  expect_failures = [var.security_group_ids]
}

run "rejects_duplicate_security_group_ids" {
  command = plan

  variables {
    security_group_ids = ["sg-00000000000000001", "sg-00000000000000001"]
  }

  expect_failures = [var.security_group_ids]
}

run "rejects_instance_count_below_min" {
  command = plan

  variables {
    instance_count = 1
  }

  expect_failures = [var.instance_count]
}

run "rejects_instance_count_above_max" {
  command = plan

  variables {
    instance_count = 17
  }

  expect_failures = [var.instance_count]
}

run "rejects_non_integer_instance_count" {
  command = plan

  variables {
    instance_count = 2.5
  }

  expect_failures = [var.instance_count]
}

run "rejects_name_with_uppercase" {
  command = plan

  variables {
    name = "App"
  }

  expect_failures = [var.name]
}

run "rejects_name_starting_with_digit" {
  command = plan

  variables {
    name = "1app"
  }

  expect_failures = [var.name]
}

run "rejects_name_too_long_for_derived_identifiers" {
  command = plan

  variables {
    name = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }

  expect_failures = [var.name]
}

run "rejects_consecutive_hyphens_in_name" {
  command = plan

  variables {
    name = "app--aurora"
  }

  expect_failures = [var.name]
}

run "rejects_writer_with_global_cluster_id" {
  command = plan

  variables {
    global_cluster_id = "app-global"
  }

  expect_failures = [var.global_cluster_id]
}

run "rejects_reader_without_global_cluster_id" {
  command = plan

  variables {
    role                       = "reader"
    kms_key_id                 = "arn:aws:kms:eu-west-1:000000000000:key/00000000-0000-0000-0000-000000000000"
    master_username            = null
    master_password_wo         = null
    master_password_wo_version = null
  }

  expect_failures = [var.global_cluster_id]
}

run "rejects_writer_without_master_username" {
  command = plan

  variables {
    master_username = null
  }

  expect_failures = [var.master_username]
}

run "rejects_reader_with_master_username" {
  command = plan

  variables {
    role                       = "reader"
    global_cluster_id          = "app-global"
    kms_key_id                 = "arn:aws:kms:eu-west-1:000000000000:key/00000000-0000-0000-0000-000000000000"
    master_password_wo         = null
    master_password_wo_version = null
  }

  expect_failures = [var.master_username]
}

run "rejects_writer_without_password" {
  command = plan

  variables {
    master_password_wo = null
  }

  expect_failures = [var.master_password_wo]
}

run "rejects_writer_with_short_password" {
  command = plan

  variables {
    master_password_wo = "short"
  }

  expect_failures = [var.master_password_wo]
}

run "rejects_writer_without_password_version" {
  command = plan

  variables {
    master_password_wo_version = null
  }

  expect_failures = [var.master_password_wo_version]
}

run "rejects_writer_with_non_positive_password_version" {
  command = plan

  variables {
    master_password_wo_version = 0
  }

  expect_failures = [var.master_password_wo_version]
}

run "rejects_writer_with_non_integer_password_version" {
  command = plan

  variables {
    master_password_wo_version = 1.5
  }

  expect_failures = [var.master_password_wo_version]
}

run "rejects_reader_with_password_version" {
  command = plan

  variables {
    role                       = "reader"
    global_cluster_id          = "app-global"
    kms_key_id                 = "arn:aws:kms:eu-west-1:000000000000:key/00000000-0000-0000-0000-000000000000"
    master_username            = null
    master_password_wo         = null
    master_password_wo_version = 1
  }

  expect_failures = [var.master_password_wo_version]
}

run "rejects_reader_with_ephemeral_password" {
  command = plan

  variables {
    role                       = "reader"
    global_cluster_id          = "app-global"
    kms_key_id                 = "arn:aws:kms:eu-west-1:000000000000:key/00000000-0000-0000-0000-000000000000"
    master_username            = null
    master_password_wo         = "aaaaaaaa"
    master_password_wo_version = null
  }

  expect_failures = [var.master_password_wo]
}

run "rejects_reader_without_kms_key_id" {
  command = plan

  variables {
    role                       = "reader"
    global_cluster_id          = "app-global"
    kms_key_id                 = null
    master_username            = null
    master_password_wo         = null
    master_password_wo_version = null
  }

  expect_failures = [var.kms_key_id]
}

run "rejects_reader_with_empty_kms_key_id" {
  command = plan

  variables {
    role                       = "reader"
    global_cluster_id          = "app-global"
    kms_key_id                 = " "
    master_username            = null
    master_password_wo         = null
    master_password_wo_version = null
  }

  expect_failures = [var.kms_key_id]
}

run "rejects_writer_with_empty_kms_key_id" {
  command = plan

  variables {
    kms_key_id = " "
  }

  expect_failures = [var.kms_key_id]
}
