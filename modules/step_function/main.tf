terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }
}

resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/vendedlogs/states/${var.name}"
  retention_in_days = var.log_retention_days
  tags              = var.tags
}

module "role" {
  source = "../iam_role"

  name             = "${var.name}-sfn-role"
  description      = "Rol de la máquina de estados ${var.name}"
  trusted_services = ["states.amazonaws.com"]
  tags             = var.tags

  policy_statements = concat(
    length(var.lambda_arns) == 0 ? [] : [
      {
        sid       = "InvokePipelineLambdas"
        actions   = ["lambda:InvokeFunction"]
        resources = concat(var.lambda_arns, [for arn in var.lambda_arns : "${arn}:*"])
      }
    ],
    [
      {
        # Step Functions entrega los logs con la API de "log delivery" de CloudWatch.
        # Estas acciones no aceptan un ARN de recurso específico: AWS exige "*".
        sid = "DeliverLogsToCloudWatch"
        actions = [
          "logs:CreateLogDelivery",
          "logs:GetLogDelivery",
          "logs:UpdateLogDelivery",
          "logs:DeleteLogDelivery",
          "logs:ListLogDeliveries",
          "logs:PutResourcePolicy",
          "logs:DescribeResourcePolicies",
          "logs:DescribeLogGroups",
        ]
        resources = ["*"]
      }
    ],
    var.extra_policy_statements,
  )
}

resource "aws_sfn_state_machine" "this" {
  name       = var.name
  type       = var.type
  role_arn   = module.role.arn
  definition = var.definition

  logging_configuration {
    log_destination        = "${aws_cloudwatch_log_group.this.arn}:*"
    include_execution_data = var.include_execution_data
    level                  = var.log_level
  }

  tags = var.tags
}
