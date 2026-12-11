# Visit counter: CloudFront /api/* → Lambda function URL → DynamoDB.

# 7. The counter page.
resource "aws_s3_object" "counter" {
  bucket       = aws_s3_bucket.site.id
  key          = "counter.html"
  source       = "${path.module}/site/counter.html"
  etag         = filemd5("${path.module}/site/counter.html")
  content_type = "text/html"
}

# 8. Where the count is stored.
resource "aws_dynamodb_table" "visits" {
  name         = "devfest-visits"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

# 9. The identity the function runs as.
resource "aws_iam_role" "counter" {
  name = "devfest-counter"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# 10. What the function may do: update this one table, nothing else.
resource "aws_iam_role_policy" "counter" {
  name = "update-visits"
  role = aws_iam_role.counter.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "dynamodb:UpdateItem"
      Resource = aws_dynamodb_table.visits.arn
    }]
  })
}

# Zip the code. Runs locally (archive provider); the zip changes when app.py changes.
data "archive_file" "counter" {
  type        = "zip"
  source_file = "${path.module}/lambda/app.py"
  output_path = "${path.module}/build/counter.zip"
}

# 11. The function.
resource "aws_lambda_function" "counter" {
  function_name    = "devfest-counter"
  role             = aws_iam_role.counter.arn
  runtime          = "python3.13"
  handler          = "app.handler"
  filename         = data.archive_file.counter.output_path
  source_code_hash = data.archive_file.counter.output_base64sha256

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.visits.name
    }
  }
}

# 12. A public HTTPS address for the function.
resource "aws_lambda_function_url" "counter" {
  function_name      = aws_lambda_function.counter.function_name
  authorization_type = "NONE"
}

# 13 + 14. A public function URL needs both permissions.
resource "aws_lambda_permission" "url" {
  statement_id           = "public-function-url"
  function_name          = aws_lambda_function.counter.function_name
  action                 = "lambda:InvokeFunctionUrl"
  principal              = "*"
  function_url_auth_type = "NONE"
}

resource "aws_lambda_permission" "invoke" {
  statement_id  = "public-invoke"
  function_name = aws_lambda_function.counter.function_name
  action        = "lambda:InvokeFunction"
  principal     = "*"
}

locals {
  # Split the function URL into host, port and path for the CloudFront origin.
  # Emulator: https://127.0.0.1:9298/_aws/lambda-url/<id>/   Real AWS: https://<id>.lambda-url.us-east-1.on.aws/
  counter_url  = regex("^https://([^/:]+)(?::([0-9]+))?(/.*)?$", aws_lambda_function_url.counter.function_url)
  counter_host = local.counter_url[0]
  counter_port = coalesce(local.counter_url[1], "443")
  counter_path = trimsuffix(coalesce(local.counter_url[2], "/"), "/")
}
