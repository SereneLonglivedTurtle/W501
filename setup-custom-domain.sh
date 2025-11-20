#!/bin/bash
# 配置自定义域名到 App Runner

SERVICE_ARN="arn:aws:apprunner:us-east-1:709097782692:service/bee-edu-rag-service/0ca8879f30714cd885efdeb6a5ff84fe"
DOMAIN_NAME="serenelonglivedturtle.org"
REGION="us-east-1"

echo "🌐 配置自定义域名: $DOMAIN_NAME"
echo ""

# 步骤 1: 等待服务运行
echo "📋 步骤 1: 检查服务状态..."
while true; do
  STATUS=$(aws apprunner describe-service \
    --service-arn "$SERVICE_ARN" \
    --region "$REGION" \
    --query 'Service.Status' \
    --output text)
  
  echo "   当前状态: $STATUS"
  
  if [ "$STATUS" = "RUNNING" ]; then
    echo "   ✅ 服务已运行，可以继续配置域名"
    break
  elif [ "$STATUS" = "CREATE_FAILED" ] || [ "$STATUS" = "DELETED" ]; then
    echo "   ❌ 服务部署失败，无法配置域名"
    exit 1
  fi
  
  echo "   等待 30 秒后重试..."
  sleep 30
done

echo ""
echo "📋 步骤 2: 关联自定义域名到 App Runner..."

# 关联根域名
aws apprunner associate-custom-domain \
  --service-arn "$SERVICE_ARN" \
  --domain-name "$DOMAIN_NAME" \
  --region "$REGION" > /tmp/domain-config.json

if [ $? -eq 0 ]; then
  echo "   ✅ 域名关联请求已提交"
  echo ""
  echo "📋 步骤 3: 获取 DNS 验证记录..."
  echo ""
  
  # 提取 DNS 记录
  cat /tmp/domain-config.json | python3 -c "
import json
import sys

data = json.load(sys.stdin)
records = data.get('DNSTarget', {}).get('CertificateValidationRecords', [])

print('需要在 Cloudflare 中添加以下 DNS 记录：')
print('=' * 80)

for i, record in enumerate(records, 1):
    name = record.get('Name', 'N/A')
    value = record.get('Value', 'N/A')
    record_type = record.get('Type', 'CNAME')
    
    print(f'\\n记录 {i}:')
    print(f'  类型 (Type):  {record_type}')
    print(f'  名称 (Name):  {name}')
    print(f'  值 (Value):   {value}')
    print(f'  TTL:          Auto (或 300)')

# 获取 CNAME 目标
dns_target = data.get('DNSTarget', {}).get('DNSRecordName', 'N/A')
print('\\n' + '=' * 80)
print('\\n完成验证后，还需要添加 CNAME 记录将流量指向 App Runner:')
print(f'\\n  类型 (Type):  CNAME')
print(f'  名称 (Name):  @ (或留空，表示根域名)')
print(f'  值 (Value):   {dns_target}')
print(f'  TTL:          Auto')
print(f'  Proxy status: DNS only (关闭 Cloudflare 代理)')
print('=' * 80)
"
  
  echo ""
  echo "完整的配置信息已保存到: /tmp/domain-config.json"
else
  echo "   ❌ 域名关联失败"
  cat /tmp/domain-config.json
  exit 1
fi

echo ""
echo "🎯 下一步操作："
echo "1. 登录 Cloudflare: https://dash.cloudflare.com"
echo "2. 选择域名: $DOMAIN_NAME"
echo "3. 进入 DNS 管理页面"
echo "4. 添加上述所有 DNS 记录"
echo "5. 等待 DNS 传播（通常 5-15 分钟）"
echo ""
echo "验证域名状态："
echo "  aws apprunner describe-custom-domains --service-arn $SERVICE_ARN --region $REGION"

