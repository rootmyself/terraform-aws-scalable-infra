mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "us-east-1"
      name   = "us-east-1"
    }
  }
}

variables {
  name                      = "app"
  vpc_id                    = "vpc-00000000000000001"
  public_subnet_ids         = ["subnet-00000000000000001", "subnet-00000000000000002", "subnet-00000000000000003"]
  private_subnet_ids        = ["subnet-00000000000000011", "subnet-00000000000000012", "subnet-00000000000000013"]
  alb_security_group_id     = "sg-00000000000000001"
  service_security_group_id = "sg-00000000000000002"
  container_image           = "example.invalid/sample-app:test"
  container_port            = 8080
  certificate_arn           = "arn:aws:acm:us-east-1:111111111111:certificate/00000000-0000-0000-0000-000000000000"
}

run "capacity_defaults" {
  command = plan

  assert {
    condition = alltrue([
      aws_ecs_service.app.desired_count == 114,
      aws_appautoscaling_target.service.min_capacity == 57,
      aws_appautoscaling_target.service.max_capacity == 201,
      aws_appautoscaling_policy.requests.target_tracking_scaling_policy_configuration[0].target_value == 18000,
      aws_ecs_task_definition.app.cpu == "1024",
      aws_ecs_task_definition.app.memory == "2048",
      aws_lb_target_group.this.health_check[0].path == "/",
      aws_cloudwatch_log_group.app.retention_in_days == 30,
    ])
    error_message = "기본값(태스크 수, Auto Scaling, CPU·메모리, 상태 확인, 로그 보존)이 docs/capacity.md와 운영 가정에 맞지 않습니다."
  }

  assert {
    condition = alltrue([
      var.desired_count == 114,
      var.min_capacity == 57,
      var.max_capacity == 201,
      var.cpu == 1024,
      var.memory == 2048,
      var.target_requests_per_task == 18000,
      var.health_check_path == "/",
      var.log_retention_days == 30,
    ])
    error_message = "입력 변수 기본값이 docs/capacity.md의 용량 값과 운영 가정에 맞지 않습니다."
  }

  assert {
    condition     = aws_ecs_service.app.deployment_minimum_healthy_percent == 100 && aws_ecs_service.app.deployment_maximum_percent == 200
    error_message = "배포 최소·최대 비율이 100/200이 아닙니다."
  }

  assert {
    condition     = aws_ecs_service.app.deployment_circuit_breaker[0].enable && aws_ecs_service.app.deployment_circuit_breaker[0].rollback
    error_message = "배포 회로 차단기의 롤백이 켜져 있지 않습니다."
  }
}

run "service_and_autoscaling_wiring" {
  command = plan

  variables {
    log_retention_days = 90
  }

  assert {
    condition     = aws_appautoscaling_target.service.min_capacity == 57 && aws_appautoscaling_target.service.max_capacity == 201
    error_message = "Auto Scaling 최소·최대 용량이 57/201이 아닙니다."
  }

  assert {
    condition     = aws_appautoscaling_policy.requests.target_tracking_scaling_policy_configuration[0].target_value == 18000
    error_message = "Auto Scaling 목표값이 18000이 아닙니다."
  }

  assert {
    condition     = aws_appautoscaling_policy.requests.target_tracking_scaling_policy_configuration[0].predefined_metric_specification[0].predefined_metric_type == "ALBRequestCountPerTarget"
    error_message = "Auto Scaling 지표가 ALBRequestCountPerTarget이 아닙니다."
  }

  assert {
    condition = alltrue([
      aws_lb_listener.https.port == 443,
      aws_lb_listener.https.protocol == "HTTPS",
      aws_lb_listener.https.ssl_policy == "ELBSecurityPolicy-TLS13-1-2-2021-06",
      aws_lb_listener.https.certificate_arn == "arn:aws:acm:us-east-1:111111111111:certificate/00000000-0000-0000-0000-000000000000",
      aws_cloudwatch_log_group.app.retention_in_days == 90,
    ])
    error_message = "리스너 HTTPS 443·TLS 정책·인증서 또는 비기본 로그 보존 90일이 리소스에 반영되지 않았습니다."
  }

  assert {
    condition     = aws_lb.this.internal == false && aws_lb.this.load_balancer_type == "application"
    error_message = "ALB가 인터넷 공개 application 유형이 아닙니다."
  }

  assert {
    condition     = aws_lb.this.drop_invalid_header_fields && aws_lb.this.enable_deletion_protection
    error_message = "ALB 헤더 검증 또는 삭제 보호가 꺼져 있습니다."
  }

  assert {
    condition     = aws_ecs_service.app.network_configuration[0].assign_public_ip == false
    error_message = "태스크에 공인 IP가 할당됩니다."
  }

  assert {
    condition     = aws_lb_target_group.this.port == 8080 && aws_lb_target_group.this.target_type == "ip"
    error_message = "대상 그룹이 컨테이너 포트의 ip 대상이 아닙니다."
  }

  assert {
    condition     = aws_lb_target_group.this.health_check[0].path == "/" && aws_lb_target_group.this.health_check[0].matcher == "200"
    error_message = "상태 확인 경로 또는 응답 코드가 설계와 다릅니다."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.app.container_definitions)[0].readonlyRootFilesystem == true
    error_message = "컨테이너 루트 파일 시스템이 읽기 전용이 아닙니다."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.app.container_definitions)[0].portMappings[0].containerPort == 8080
    error_message = "컨테이너 포트가 container_port와 다릅니다."
  }

  assert {
    condition = alltrue([
      aws_iam_role_policy_attachment.execution.policy_arn == "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy",
      strcontains(aws_iam_role.task.name, "us-east-1"),
      strcontains(aws_iam_role.execution.name, "us-east-1"),
    ])
    error_message = "실행 역할 정책 또는 리전이 포함된 IAM 역할 이름이 설계와 다릅니다."
  }

  assert {
    condition = alltrue([
      jsondecode(aws_iam_role.task.assume_role_policy).Statement[0].Condition.StringEquals["aws:SourceAccount"] == "111111111111",
      jsondecode(aws_iam_role.task.assume_role_policy).Statement[0].Condition.ArnLike["aws:SourceArn"] == "arn:aws:ecs:us-east-1:111111111111:*",
    ])
    error_message = "태스크 역할 신뢰 정책의 SourceAccount·SourceArn 조건이 설계와 다릅니다."
  }
}

run "accepts_non_default_cpu_memory_pair" {
  command = plan

  variables {
    cpu    = 8192
    memory = 20480
  }

  assert {
    condition     = aws_ecs_task_definition.app.cpu == "8192" && aws_ecs_task_definition.app.memory == "20480"
    error_message = "비기본 Fargate CPU·메모리 조합이 태스크 정의에 반영되지 않았습니다."
  }
}

run "rejects_memory_not_valid_for_cpu" {
  command = plan

  variables {
    cpu    = 1024
    memory = 1024
  }

  expect_failures = [var.memory]
}

run "rejects_unsupported_cpu" {
  command = plan

  variables {
    cpu = 768
  }

  expect_failures = [var.cpu]
}

run "rejects_desired_count_outside_range" {
  command = plan

  variables {
    desired_count = 500
  }

  expect_failures = [var.desired_count]
}

run "rejects_non_integer_port" {
  command = plan

  variables {
    container_port = 8080.5
  }

  expect_failures = [var.container_port]
}

run "rejects_fewer_than_three_subnets" {
  command = plan

  variables {
    public_subnet_ids = ["subnet-00000000000000001", "subnet-00000000000000002"]
  }

  expect_failures = [var.public_subnet_ids]
}

run "rejects_health_check_path_without_leading_slash" {
  command = plan

  variables {
    health_check_path = "health"
  }

  expect_failures = [var.health_check_path]
}
