# CloudFront 관리형 오리진 트래픽 prefix list를 조회해 ALB 인바운드를 CIDR 대신 이 목록으로 제한한다.
data "aws_ec2_managed_prefix_list" "cloudfront" {
  filter {
    name   = "prefix-list-name"
    values = ["com.amazonaws.global.cloudfront.origin-facing"]
  }
}

resource "aws_vpc" "this" {
  #checkov:skip=CKV2_AWS_11:VPC 흐름 로그의 수집·저장 대상 설계가 이번 모듈 범위 밖이라 생략한다
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(var.tags, { Name = "${var.name}-vpc" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name}-igw" })
}

# for_each를 가용 영역 이름으로 두어 서브넷·NAT·라우팅이 같은 AZ를 기준으로 대응되게 한다.
resource "aws_subnet" "public" {
  for_each = zipmap(var.availability_zones, var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = false
  tags                    = merge(var.tags, { Name = "${var.name}-public-${each.key}" })
}

resource "aws_subnet" "private" {
  for_each = zipmap(var.availability_zones, var.private_subnet_cidrs)

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = false
  tags                    = merge(var.tags, { Name = "${var.name}-private-${each.key}" })
}

resource "aws_eip" "nat" {
  for_each = toset(var.availability_zones)

  domain = "vpc"
  tags   = merge(var.tags, { Name = "${var.name}-nat-${each.key}" })
}

# NAT 게이트웨이를 AZ마다 두어 한 AZ 장애가 다른 가용 영역의 아웃바운드 통신을 끊지 않게 한다.
resource "aws_nat_gateway" "this" {
  for_each = toset(var.availability_zones)

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.public[each.key].id
  tags          = merge(var.tags, { Name = "${var.name}-nat-${each.key}" })
  depends_on    = [aws_internet_gateway.this]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name}-public" })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  for_each = toset(var.availability_zones)

  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name}-private-${each.key}" })
}

resource "aws_route" "private_nat" {
  for_each = aws_nat_gateway.this

  route_table_id         = aws_route_table.private[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = each.value.id
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[each.key].id
}

# 규칙 없는 기본 보안 그룹을 관리해 기본 허용 트래픽을 막는다.
resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name}-default" })
}

# 보안 그룹 규칙을 별도 리소스로 두어 그룹 간 상호 참조로 생기는 순환 의존을 피한다.
# 보안 그룹과 규칙의 description은 EC2 API가 ASCII 영문 일부 문자만 허용하므로 영어로 쓴다.
resource "aws_security_group" "alb" {
  #checkov:skip=CKV2_AWS_5:보안 그룹을 워크로드·데이터 저장소 모듈이 출력으로 받아 연결하므로 이 모듈 안에서는 미연결로 보인다
  name        = "${var.name}-alb"
  description = "ALB traffic from CloudFront"
  vpc_id      = aws_vpc.this.id
  tags        = merge(var.tags, { Name = "${var.name}-alb" })
}

resource "aws_security_group" "ecs" {
  #checkov:skip=CKV2_AWS_5:보안 그룹을 워크로드·데이터 저장소 모듈이 출력으로 받아 연결하므로 이 모듈 안에서는 미연결로 보인다
  name        = "${var.name}-ecs"
  description = "ECS task traffic"
  vpc_id      = aws_vpc.this.id
  tags        = merge(var.tags, { Name = "${var.name}-ecs" })
}

resource "aws_security_group" "cache" {
  #checkov:skip=CKV2_AWS_5:보안 그룹을 워크로드·데이터 저장소 모듈이 출력으로 받아 연결하므로 이 모듈 안에서는 미연결로 보인다
  name        = "${var.name}-cache"
  description = "ElastiCache Redis traffic"
  vpc_id      = aws_vpc.this.id
  tags        = merge(var.tags, { Name = "${var.name}-cache" })
}

resource "aws_security_group" "aurora" {
  #checkov:skip=CKV2_AWS_5:보안 그룹을 워크로드·데이터 저장소 모듈이 출력으로 받아 연결하므로 이 모듈 안에서는 미연결로 보인다
  name        = "${var.name}-aurora"
  description = "Aurora database traffic"
  vpc_id      = aws_vpc.this.id
  tags        = merge(var.tags, { Name = "${var.name}-aurora" })
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS from CloudFront origin-facing prefix list"
  prefix_list_id    = data.aws_ec2_managed_prefix_list.cloudfront.id
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  tags              = merge(var.tags, { Name = "${var.name}-alb-https-in" })
}

resource "aws_vpc_security_group_egress_rule" "alb_to_ecs" {
  security_group_id            = aws_security_group.alb.id
  description                  = "ALB to ECS container port"
  referenced_security_group_id = aws_security_group.ecs.id
  from_port                    = var.container_port
  to_port                      = var.container_port
  ip_protocol                  = "tcp"
  tags                         = merge(var.tags, { Name = "${var.name}-alb-ecs-out" })
}

resource "aws_vpc_security_group_ingress_rule" "ecs_from_alb" {
  security_group_id            = aws_security_group.ecs.id
  description                  = "Container port traffic from ALB"
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = var.container_port
  to_port                      = var.container_port
  ip_protocol                  = "tcp"
  tags                         = merge(var.tags, { Name = "${var.name}-ecs-alb-in" })
}

# 이미지 pull·로그·DynamoDB 접근이 NAT를 거쳐 나가도록 인터넷 HTTPS 아웃바운드를 연다.
resource "aws_vpc_security_group_egress_rule" "ecs_https" {
  security_group_id = aws_security_group.ecs.id
  description       = "HTTPS via NAT for images logs and DynamoDB"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  tags              = merge(var.tags, { Name = "${var.name}-ecs-https-out" })
}

resource "aws_vpc_security_group_egress_rule" "ecs_to_cache" {
  security_group_id            = aws_security_group.ecs.id
  description                  = "ECS to Redis cache"
  referenced_security_group_id = aws_security_group.cache.id
  from_port                    = var.redis_port
  to_port                      = var.redis_port
  ip_protocol                  = "tcp"
  tags                         = merge(var.tags, { Name = "${var.name}-ecs-cache-out" })
}

resource "aws_vpc_security_group_egress_rule" "ecs_to_aurora" {
  security_group_id            = aws_security_group.ecs.id
  description                  = "ECS to Aurora"
  referenced_security_group_id = aws_security_group.aurora.id
  from_port                    = var.aurora_port
  to_port                      = var.aurora_port
  ip_protocol                  = "tcp"
  tags                         = merge(var.tags, { Name = "${var.name}-ecs-aurora-out" })
}

resource "aws_vpc_security_group_ingress_rule" "cache_from_ecs" {
  security_group_id            = aws_security_group.cache.id
  description                  = "Redis traffic from ECS"
  referenced_security_group_id = aws_security_group.ecs.id
  from_port                    = var.redis_port
  to_port                      = var.redis_port
  ip_protocol                  = "tcp"
  tags                         = merge(var.tags, { Name = "${var.name}-cache-ecs-in" })
}

resource "aws_vpc_security_group_ingress_rule" "aurora_from_ecs" {
  security_group_id            = aws_security_group.aurora.id
  description                  = "Database traffic from ECS"
  referenced_security_group_id = aws_security_group.ecs.id
  from_port                    = var.aurora_port
  to_port                      = var.aurora_port
  ip_protocol                  = "tcp"
  tags                         = merge(var.tags, { Name = "${var.name}-aurora-ecs-in" })
}
