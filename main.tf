# ============================================================
# main.tf — Portafolio personal: S3 + CloudFront + Route53 + HTTPS
# Versión: dominio comprado en Route 53 (Hosted Zone ya existe)
# Costo estimado: $1–2 USD/mes
# ============================================================

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.0"
}

# Proveedor principal
provider "aws" {
  region = var.aws_region
}

# ACM DEBE estar en us-east-1 para funcionar con CloudFront
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

# ============================================================
# 1. Obtener la Hosted Zone que Route 53 creó al comprar el dominio
#    (no la creamos, solo la referenciamos)
# ============================================================
data "aws_route53_zone" "portfolio" {
  name         = var.domain_name
  private_zone = false
}

# ============================================================
# 2. S3 Bucket — guarda los archivos de tu sitio web
# ============================================================
resource "aws_s3_bucket" "portfolio" {
  bucket = var.domain_name

  tags = {
    Name    = "${var.project_name}-portfolio"
    Project = var.project_name
  }
}

# Solo CloudFront puede leer el bucket, nadie más
resource "aws_s3_bucket_public_access_block" "portfolio" {
  bucket = aws_s3_bucket.portfolio.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_website_configuration" "portfolio" {
  bucket = aws_s3_bucket.portfolio.id

  index_document { suffix = "index.html" }
  error_document { key    = "404.html"   }
}

resource "aws_s3_bucket_policy" "portfolio" {
  bucket = aws_s3_bucket.portfolio.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowCloudFrontAccess"
      Effect    = "Allow"
      Principal = {
        Service = "cloudfront.amazonaws.com"
      }
      Action   = "s3:GetObject"
      Resource = "${aws_s3_bucket.portfolio.arn}/*"
      Condition = {
        StringEquals = {
          "AWS:SourceArn" = aws_cloudfront_distribution.portfolio.arn
        }
      }
    }]
  })
}

# ============================================================
# 3. ACM — Certificado HTTPS gratuito
# ============================================================
resource "aws_acm_certificate" "portfolio" {
  provider                  = aws.us_east_1
  domain_name               = var.domain_name
  subject_alternative_names = ["www.${var.domain_name}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Project = var.project_name
  }
}

# Registros DNS para validar el certificado automáticamente
resource "aws_route53_record" "cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.portfolio.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  zone_id = data.aws_route53_zone.portfolio.zone_id
  name    = each.value.name
  type    = each.value.type
  records = [each.value.record]
  ttl     = 60
}

resource "aws_acm_certificate_validation" "portfolio" {
  provider                = aws.us_east_1
  certificate_arn         = aws_acm_certificate.portfolio.arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
}

# ============================================================
# 4. CloudFront — CDN global con HTTPS
# ============================================================
resource "aws_cloudfront_origin_access_control" "portfolio" {
  name                              = "${var.project_name}-oac"
  description                       = "Acceso de CloudFront al bucket S3"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "portfolio" {
  enabled             = true
  is_ipv6_enabled     = true
  default_root_object = "index.html"
  aliases             = [var.domain_name, "www.${var.domain_name}"]
  comment             = "Portafolio - ${var.project_name}"
  price_class         = "PriceClass_100"  # USA + Europa, el más económico

  origin {
    domain_name              = aws_s3_bucket.portfolio.bucket_regional_domain_name
    origin_id                = "s3-portfolio"
    origin_access_control_id = aws_cloudfront_origin_access_control.portfolio.id
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "s3-portfolio"
    viewer_protocol_policy = "redirect-to-https"
    compress               = true

    forwarded_values {
      query_string = false
      cookies { forward = "none" }
    }

    min_ttl     = 0
    default_ttl = 3600
    max_ttl     = 86400
  }

  custom_error_response {
    error_code         = 404
    response_code      = 404
    response_page_path = "/404.html"
  }

  restrictions {
    geo_restriction { restriction_type = "none" }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.portfolio.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = {
    Project = var.project_name
  }
}

# ============================================================
# 5. Route 53 — Apuntar el dominio a CloudFront
# ============================================================

# tudominio.com → CloudFront
resource "aws_route53_record" "root" {
  zone_id = data.aws_route53_zone.portfolio.zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.portfolio.domain_name
    zone_id                = aws_cloudfront_distribution.portfolio.hosted_zone_id
    evaluate_target_health = false
  }
}

# www.tudominio.com → CloudFront
resource "aws_route53_record" "www" {
  zone_id = data.aws_route53_zone.portfolio.zone_id
  name    = "www.${var.domain_name}"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.portfolio.domain_name
    zone_id                = aws_cloudfront_distribution.portfolio.hosted_zone_id
    evaluate_target_health = false
  }
}
