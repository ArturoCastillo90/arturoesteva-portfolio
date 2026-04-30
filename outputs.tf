# ============================================================
# outputs.tf
# ============================================================

output "cloudfront_url" {
  description = "URL de CloudFront (funciona antes de configurar el dominio)"
  value       = "https://${aws_cloudfront_distribution.portfolio.domain_name}"
}

output "website_url" {
  description = "URL final con tu dominio"
  value       = "https://${var.domain_name}"
}

output "s3_bucket_name" {
  description = "Nombre del bucket — lo necesitas para subir tus archivos"
  value       = aws_s3_bucket.portfolio.bucket
}

output "nameservers" {
  description = "Name servers de Route 53"
  value       = data.aws_route53_zone.portfolio.name_servers
}

output "cloudfront_distribution_id" {
  description = "ID de CloudFront — para invalidar cache tras actualizar el sitio"
  value       = aws_cloudfront_distribution.portfolio.id
}
