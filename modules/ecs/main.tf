locals {
  fargate_memory = { "256" = [512, 1024, 2048], "512" = range(1024, 4097, 1024), "1024" = range(2048, 8193, 1024), "2048" = range(4096, 16385, 1024), "4096" = range(8192, 30721, 1024), "8192" = range(16384, 61441, 4096), "16384" = range(32768, 122881, 8192) }
}

# 리전·파티션·계정은 실행 환경에서 조회해 IAM 이름과 신뢰 정책에 계정 ID를 하드코딩하지 않는다.
data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}
data "aws_region" "current" {}

# ALB는 CloudFront를 통한 443 HTTPS만 받으므로 80 리스너를 두지 않는다.
resource "aws_lb" "this" {
  #checkov:skip=CKV_AWS_91:ALB 액세스 로그 버킷 설계가 이번 모듈 범위 밖이라 생략한다
  #checkov:skip=CKV2_AWS_28:리전 WAF는 CloudFront 뒤에서 전역으로 처리하므로 ALB에 두지 않는다
  name                       = "${var.name}-alb"
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [var.alb_security_group_id]
  subnets                    = var.public_subnet_ids
  drop_invalid_header_fields = true
  enable_deletion_protection = true
  tags                       = merge(var.tags, { Name = "${var.name}-alb" })
}

resource "aws_lb_target_group" "this" {
  name        = "${var.name}-tg"
  port        = var.container_port
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id
  health_check {
    protocol = "HTTP"
    path     = var.health_check_path
    matcher  = "200"
  }
  tags = merge(var.tags, { Name = "${var.name}-tg" })
}

# TLS 1.2 이상만 허용하는 관리형 정책으로 ACM 인증서를 사용한다.
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.certificate_arn
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }
  tags = merge(var.tags, { Name = "${var.name}-https" })
}

resource "aws_ecs_cluster" "this" {
  name = "${var.name}-cluster"
  setting {
    name  = "containerInsights"
    value = "enabled"
  }
  tags = merge(var.tags, { Name = "${var.name}-cluster" })
}

resource "aws_cloudwatch_log_group" "app" {
  #checkov:skip=CKV_AWS_158:로그 그룹용 KMS 키 설계가 이번 모듈 범위 밖이라 AWS 관리형 키 기본 암호화를 쓴다
  #checkov:skip=CKV_AWS_338:보존 기간은 용량 값이 아닌 운영 가정(기본 30일)이라 변수로 두고 1년 미만 값을 허용한다
  name              = "/ecs/${var.name}"
  retention_in_days = var.log_retention_days
  tags              = merge(var.tags, { Name = "${var.name}-logs" })
}

# IAM 이름은 계정 전역이라 세 리전에 같은 이름이 겹치지 않도록 리전을 포함한다.
resource "aws_iam_role" "execution" {
  name = "${var.name}-${data.aws_region.current.region}-execution"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = merge(var.tags, { Name = "${var.name}-${data.aws_region.current.region}-execution" })
}

# 실행 역할에는 이미지 pull·로그 전달에 필요한 AWS 관리형 정책 하나만 붙인다.
resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# 태스크 역할은 권한을 두지 않고, 다른 서비스가 이 역할을 대신 맡는 혼동 대리 문제를 막는 조건만 신뢰 정책에 둔다.
resource "aws_iam_role" "task" {
  name = "${var.name}-${data.aws_region.current.region}-task"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
        }
        ArnLike = {
          "aws:SourceArn" = "arn:${data.aws_partition.current.partition}:ecs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:*"
        }
      }
    }]
  })
  tags = merge(var.tags, { Name = "${var.name}-${data.aws_region.current.region}-task" })
}

# 컨테이너는 읽기 전용 루트 파일 시스템으로 실행하므로 이미지가 쓰기 가능한 루트 디렉터리를 요구하면 안 된다.
resource "aws_ecs_task_definition" "app" {
  family                   = "${var.name}-app"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn
  container_definitions = jsonencode([{
    name                   = "app"
    image                  = var.container_image
    essential              = true
    readonlyRootFilesystem = true
    portMappings = [{
      containerPort = var.container_port
      protocol      = "tcp"
    }]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.app.name
        "awslogs-region"        = data.aws_region.current.region
        "awslogs-stream-prefix" = "ecs"
      }
    }
  }])
  tags = merge(var.tags, { Name = "${var.name}-app" })
}

resource "aws_ecs_service" "app" {
  name                               = "${var.name}-app"
  cluster                            = aws_ecs_cluster.this.id
  task_definition                    = aws_ecs_task_definition.app.arn
  desired_count                      = var.desired_count
  launch_type                        = "FARGATE"
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200
  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.service_security_group_id]
    assign_public_ip = false
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.this.arn
    container_name   = "app"
    container_port   = var.container_port
  }
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }
  # 생성 후에는 Auto Scaling이 태스크 수를 소유하므로 terraform plan이 desired_count 차이를 무시하게 한다.
  lifecycle {
    ignore_changes = [desired_count]
  }
  depends_on = [aws_lb_listener.https, aws_iam_role_policy_attachment.execution]
  tags       = merge(var.tags, { Name = "${var.name}-app" })
}

resource "aws_appautoscaling_target" "service" {
  service_namespace  = "ecs"
  resource_id        = "service/${aws_ecs_cluster.this.name}/${aws_ecs_service.app.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  min_capacity       = var.min_capacity
  max_capacity       = var.max_capacity
  tags               = merge(var.tags, { Name = "${var.name}-autoscaling" })
}

# ALBRequestCountPerTarget은 분당 요청 수이므로 target_requests_per_task도 분당 값이다.
resource "aws_appautoscaling_policy" "requests" {
  name               = "${var.name}-requests"
  policy_type        = "TargetTrackingScaling"
  service_namespace  = aws_appautoscaling_target.service.service_namespace
  resource_id        = aws_appautoscaling_target.service.resource_id
  scalable_dimension = aws_appautoscaling_target.service.scalable_dimension
  target_tracking_scaling_policy_configuration {
    target_value = var.target_requests_per_task
    predefined_metric_specification {
      predefined_metric_type = "ALBRequestCountPerTarget"
      resource_label         = "${aws_lb.this.arn_suffix}/${aws_lb_target_group.this.arn_suffix}"
    }
  }
}
