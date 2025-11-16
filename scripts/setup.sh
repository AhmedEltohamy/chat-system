#!/bin/bash
# scripts/setup.sh

echo "Setting up Simplified Chat System (No API Gateway)..."

# Build and start infrastructure first
echo "Starting infrastructure services..."
docker-compose up -d mysql redis rabbitmq elasticsearch

# Wait for infrastructure
echo "Waiting for infrastructure to be ready..."
sleep 30

# Start core services
echo "Starting application service..."
docker-compose up -d application_service
sleep 15

echo "Starting chat service..."
docker-compose up -d chat_service
sleep 15

echo "Starting message service..."
docker-compose up -d message_service
sleep 15

# Start the API Gateway
echo "Starting API Gateway..."
docker-compose up -d api_gateway
sleep 15

# Wait for APIs to be ready
echo "Waiting for API services to be ready..."
sleep 20

# Start all workers
echo "Starting background workers..."
docker-compose up -d application_service_worker application_service_sidekiq
docker-compose up -d chat_service_worker chat_service_sidekiq_persistence chat_service_sidekiq_counters
docker-compose up -d message_service_worker message_service_sidekiq

echo "Setup complete!"
echo ""
echo "Direct Service Endpoints:"
echo "  Application Service: http://localhost:3001/api/v1"
echo "  Chat Service: http://localhost:3002/api/v1"
echo "  Message Service: http://localhost:3003/api/v1"
echo "  RabbitMQ Management: http://localhost:15672 (guest/guest)"
echo ""
echo "Workers:"
echo "  Application Workers: Running"
echo "  Chat Workers: Running"
echo "  Message Workers: Running"
echo ""
echo "Test the system with: ./scripts/test_system.sh"