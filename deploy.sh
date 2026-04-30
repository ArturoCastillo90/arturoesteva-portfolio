#!/bin/bash
# ============================================================
# deploy.sh — Sube tu sitio y refresca CloudFront
# Uso: ./deploy.sh
# ============================================================

# Lee los outputs de Terraform
BUCKET=$(terraform output -raw s3_bucket_name)
DISTRIBUTION_ID=$(terraform output -raw cloudfront_distribution_id)

echo "📦 Subiendo archivos a S3..."
aws s3 sync ./sitio/ s3://$BUCKET/ \
  --delete \
  --cache-control "max-age=3600"

# Los archivos HTML no deben cachearse mucho (para que los cambios se vean rápido)
aws s3 cp s3://$BUCKET/index.html s3://$BUCKET/index.html \
  --metadata-directive REPLACE \
  --cache-control "max-age=300" \
  --content-type "text/html"

echo "🔄 Invalidando cache de CloudFront..."
aws cloudfront create-invalidation \
  --distribution-id $DISTRIBUTION_ID \
  --paths "/*"

echo "✅ Sitio actualizado en https://$(terraform output -raw website_url)"
