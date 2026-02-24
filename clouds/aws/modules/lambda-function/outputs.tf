########################################
# Function
########################################

output "function_name" {
  description = "Name of the Lambda function"
  value       = aws_lambda_function.this.function_name
}

output "function_arn" {
  description = "ARN of the Lambda function"
  value       = aws_lambda_function.this.arn
}

output "invoke_arn" {
  description = "ARN used to invoke the function (for API Gateway integration)"
  value       = aws_lambda_function.this.invoke_arn
}

output "qualified_arn" {
  description = "ARN with version qualifier"
  value       = aws_lambda_function.this.qualified_arn
}

output "version" {
  description = "Latest published version of the function"
  value       = aws_lambda_function.this.version
}

########################################
# IAM
########################################

output "role_arn" {
  description = "ARN of the Lambda execution role. Use for attaching additional policies."
  value       = aws_iam_role.lambda.arn
}

output "role_name" {
  description = "Name of the Lambda execution role."
  value       = aws_iam_role.lambda.name
}

########################################
# Logging
########################################

output "log_group_name" {
  description = "Name of the CloudWatch Log Group"
  value       = aws_cloudwatch_log_group.lambda.name
}

output "log_group_arn" {
  description = "ARN of the CloudWatch Log Group"
  value       = aws_cloudwatch_log_group.lambda.arn
}
