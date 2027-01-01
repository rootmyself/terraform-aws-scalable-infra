mock_provider "aws" {}

variables {
  name               = "app"
  subnet_ids         = ["subnet-00000000000000001", "subnet-00000000000000002", "subnet-00000000000000003"]
  security_group_ids = ["sg-00000000000000001"]
}

run "capacity_defaults" {
  command = plan

  assert {
    condition = alltrue([
      aws_elasticache_replication_group.this.node_type == "cache.r7g.2xlarge",
      aws_elasticache_replication_group.this.num_cache_clusters == 3,
      aws_elasticache_replication_group.this.port == 6379,
    ])
    error_message = "기본값(node_type, num_cache_clusters, port)이 docs/capacity.md의 ElastiCache Redis 절과 운영 가정에 맞지 않습니다."
  }

  assert {
    condition = alltrue([
      var.node_type == "cache.r7g.2xlarge",
      var.replica_count == 2,
      var.port == 6379,
    ])
    error_message = "입력 변수 기본값이 docs/capacity.md의 ElastiCache Redis 절과 운영 가정에 맞지 않습니다."
  }

  assert {
    condition = alltrue([
      aws_elasticache_replication_group.this.multi_az_enabled == true,
      aws_elasticache_replication_group.this.automatic_failover_enabled == true,
      aws_elasticache_replication_group.this.at_rest_encryption_enabled == "true",
      aws_elasticache_replication_group.this.transit_encryption_enabled == true,
      aws_elasticache_replication_group.this.cluster_mode == "disabled",
      aws_elasticache_replication_group.this.engine == "redis",
    ])
    error_message = "Multi-AZ·자동 장애 조치·저장·전송 암호화·cluster mode·engine 설정이 설계와 다릅니다."
  }

  assert {
    condition = alltrue([
      aws_elasticache_subnet_group.this.subnet_ids == toset(var.subnet_ids),
      aws_elasticache_replication_group.this.subnet_group_name == aws_elasticache_subnet_group.this.name,
      aws_elasticache_replication_group.this.security_group_ids == toset(var.security_group_ids),
    ])
    error_message = "서브넷 그룹·보안 그룹 연결이 입력과 다릅니다."
  }
}

run "accepts_non_default_replica_and_port" {
  command = plan

  variables {
    replica_count = 1
    port          = 6380
  }

  assert {
    condition = alltrue([
      aws_elasticache_replication_group.this.num_cache_clusters == 2,
      aws_elasticache_replication_group.this.port == 6380,
      var.replica_count == 1,
      var.port == 6380,
    ])
    error_message = "비기본 replica_count·port가 replication group에 반영되지 않았습니다."
  }
}

run "rejects_replica_count_below_min" {
  command = plan

  variables {
    replica_count = 0
  }

  expect_failures = [var.replica_count]
}

run "rejects_replica_count_above_max" {
  command = plan

  variables {
    replica_count = 6
  }

  expect_failures = [var.replica_count]
}

run "rejects_non_integer_replica_count" {
  command = plan

  variables {
    replica_count = 1.5
  }

  expect_failures = [var.replica_count]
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
    port = 6379.5
  }

  expect_failures = [var.port]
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

run "rejects_name_too_long" {
  command = plan

  variables {
    name = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }

  expect_failures = [var.name]
}

run "rejects_name_exceeding_replication_group_id_limit" {
  command = plan

  variables {
    name = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }

  expect_failures = [var.name]
}

run "rejects_consecutive_hyphens_in_name" {
  command = plan

  variables {
    name = "app--cache"
  }

  expect_failures = [var.name]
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
