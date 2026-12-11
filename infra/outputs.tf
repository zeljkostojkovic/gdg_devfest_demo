output "website_endpoint" {
  description = "S3 website endpoint (the CloudFront origin)"
  value       = aws_s3_bucket_website_configuration.site.website_endpoint
}

output "url" {
  description = "Open this in a browser"
  value       = "http://${aws_cloudfront_distribution.site.domain_name}/"
}

output "counter_url" {
  description = "The visit counter page"
  value       = "http://${aws_cloudfront_distribution.site.domain_name}/counter.html"
}
