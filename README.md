# Chat System

A distributed, microservices-based chat system built with Ruby on Rails, designed to handle high-concurrency scenarios with race condition protection and asynchronous processing.

## Architecture Overview

The system implements a microservices architecture with the following components:

### Core Services
- **API Gateway** (Port 3000): Entry point for all client requests, routes to appropriate services
- **Application Service** (Port 3001): Manages applications and their tokens
- **Chat Service** (Port 3002): Handles chat creation and management
- **Message Service** (Port 3003): Manages message creation, persistence, and search

### Infrastructure Components
- **MySQL 8.0**: Primary data store (separate database per service)
- **Redis**: Atomic sequence generation and caching with  AOF persistence
- **RabbitMQ**: Asynchronous message queue for inter-service communication
- **Elasticsearch**: Full-text search for message bodies
- **Sidekiq**: Background job processing

## How the Architecture Fulfills Requirements

### 1. Application & Token Management
- Applications are created with auto-generated tokens via the Application Service
- Tokens are unique identifiers used by clients
- Client never sees internal database IDs

### 2. Sequential Numbering with Race Condition Protection
**Chat Numbers:**
- Redis atomic INCR operations generate unique, sequential chat numbers per application
- Numbers start at 1 for each application
- Race conditions prevented through Redis atomic operations
- Number returned immediately in creation response

**Message Numbers:**
- Redis atomic INCR operations generate unique, sequential message numbers per chat
- Numbers start at 1 for each chat
- Race conditions prevented through Redis atomic operations
- Number returned immediately in creation response

### 3. Asynchronous Persistence (No Direct MySQL Writes)
**Request Flow:**
```
Client Request → API Gateway → Service (Redis INCR) → Response with Number
                                    ↓
                              RabbitMQ Queue
                                    ↓
                          Background Worker → MySQL Persistence
```

- Chat/Message creation requests only write to Redis for sequence generation
- Actual persistence happens asynchronously via RabbitMQ queues
- Workers consume messages and persist to MySQL
- Response time optimized by deferring database writes

### 4. Counter Maintenance (chats_count, messages_count)
- `applications.chats_count`: Updated by `ApplicationCounterWorker`
- `chats.messages_count`: Updated by `ChatCounterWorker`
- Updates triggered via RabbitMQ after persistence
- Guaranteed to be updated within 1 hour (typically much faster)
- Sidekiq workers process counter updates independently

### 5. Elasticsearch Integration
**Message Search:**
- Messages indexed asynchronously after persistence
- Full-text search with partial matching on message bodies
- Search endpoint: `GET /api/v1/applications/:token/chats/:chat_number/messages?search_term=text`
- Returns matched messages with relevance scoring

### 6. Race Condition Handling
**Strategies Implemented:**
- **Redis Atomic Operations**: INCR for sequence generation
- **Database Transactions**: Ensure data consistency
- **Unique Indexes**: Prevent duplicate entries (token, app_token + chat_number, chat_id + message_number)
- **Optimistic Locking**: Version-based updates where needed
- **Queue-based Processing**: Serializes persistence operations

### 7. Containerization & Multi-Server Support
- Complete Docker Compose setup with health checks
- Services independently scalable
- Stateless service design (state in Redis/MySQL)
- Load balancer ready (API Gateway can be replicated)

## Service Communication Flow

### Creating a Chat
```
1. POST /api/v1/applications/:token/chats
   ↓
2. API Gateway → Chat Service
   ↓
3. Chat Service:
   - Validates application exists (via Application Service)
   - INCR Redis key for chat sequence
   - Returns chat number immediately
   - Publishes to RabbitMQ queue
   ↓
4. ChatPersistenceWorker:
   - Consumes from queue
   - Persists to MySQL
   - Publishes counter update event
   ↓
5. ApplicationCounterWorker:
   - Updates chats_count
```

### Creating a Message
```
1. POST /api/v1/applications/:token/chats/:chat_number/messages
   ↓
2. API Gateway → Message Service
   ↓
3. Message Service:
   - Validates chat exists (via Chat Service)
   - INCR Redis key for message sequence
   - Returns message number immediately
   - Publishes to RabbitMQ queue
   ↓
4. MessagePersistenceWorker:
   - Consumes from queue
   - Persists to MySQL
   - Indexes in Elasticsearch
   - Publishes counter update event
   ↓
5. ChatCounterWorker:
   - Updates messages_count
```

## Setup & Running

### Prerequisites
- Docker & Docker Compose
- Bash shell

### Quick Start
```bash
# Run the setup script (builds images, starts services, waits for health checks)
bash scripts/setup.sh

# Or manually
docker-compose up --build
```

The setup script will:
1. Build all Docker images
2. Start all infrastructure services (MySQL, Redis, RabbitMQ, Elasticsearch)
3. Wait for health checks to pass
4. Start all application services with database migrations
5. Start all worker processes

### Services Ports
- **API Gateway**: http://localhost:3000
- **Application Service**: http://localhost:3001
- **Chat Service**: http://localhost:3002
- **Message Service**: http://localhost:3003
- **MySQL**: localhost:3306
- **Redis**: localhost:6379
- **RabbitMQ**: localhost:5672 (Management UI: http://localhost:15672)
- **Elasticsearch**: http://localhost:9200

## API Endpoints

### Applications
```bash
# Create application
POST /api/v1/applications
{
  "application": 
  {
    "name": "Your App Name"
  }
}

# Get application
GET /api/v1/applications/:token

# Update application
PUT /api/v1/applications/:token
{
  "application": 
  {
    "name": "Your App Updated Name"
  }
}
```

### Chats
```bash
# Create chat
POST /api/v1/applications/:token/chats

# List chats
GET /api/v1/applications/:token/chats
```

### Messages
```bash
# Create message
POST /api/v1/applications/:token/chats/:chat_number/messages
{
    "message": 
    {
        "body": "Hello, world!"
    }
}

# List messages
GET /api/v1/applications/:token/chats/:chat_number/messages

# Search messages
GET /api/v1/applications/:token/chats/:chat_number/messages?search_term=hello
```

## Monitoring

### RabbitMQ Management UI
- URL: http://localhost:15672
- Username: `guest`
- Password: `guest`
- Monitor queues: `chat_persistence`, `message_persistence`, `application_counters`, `chat_counters`

### Elasticsearch
```bash
# Check cluster health
curl http://localhost:9200/_cluster/health

# View message index
curl http://localhost:9200/messages/_search
```

### Redis
```bash
# Connect to Redis CLI
docker exec -it redis redis-cli
```

## Scaling Considerations

### Horizontal Scaling
- API Gateway: Add load balancer (nginx/HAProxy)
- Services: Scale via `docker-compose up --scale service_name=3`
- Workers: Already separated, can scale independently
- Sidekiq: Scale by running multiple sidekiq processes

### Performance Optimizations
- Redis caching for frequently accessed data
- Async processing prevents request blocking
- Elasticsearch for fast search queries
- Indexed columns for query optimization

## Testing

```bash
# Test application creation
curl -X POST http://localhost:3000/api/v1/applications \
  -H "Content-Type: application/json" \
  -d '{"application":{name": "Test App"}}'

# Test chat creation (use token from above)
curl -X POST http://localhost:3000/api/v1/applications/{TOKEN}/chats

# Test message creation
curl -X POST http://localhost:3000/api/v1/applications/{TOKEN}/chats/1/messages \
  -H "Content-Type: application/json" \
  -d '{"message":{body": "Hello from chat system!"}}'

# Test message search
curl "http://localhost:3000/api/v1/applications/{TOKEN}/chats/1/messages?search_term=hello"
```

## Stopping the System

```bash
# Stop all services
docker-compose down

# Stop and remove volumes (clears all data)
docker-compose down -v
```

## Directory Structure

```
chat-system/
├── api_gateway/          # API Gateway service
├── application_service/  # Application management
├── chat_service/         # Chat management
├── message_service/      # Message management & search
├── shared/              # Shared utilities (Redis, RabbitMQ clients)
├── scripts/             # Setup and utility scripts
├── docker-compose.yml   # Complete stack definition
└── README.md           # This file
```

## Technology Stack

- **Ruby on Rails 8.0** (API mode)
- **MySQL 8.0** (Primary data store)
- **Redis 8.4** (Caching & sequences)
- **RabbitMQ 4.1** (Message queue)
- **Elasticsearch 9.2** (Search engine)
- **Sidekiq** (Background jobs)
- **Puma** (Web server)
- **Docker & Docker Compose** (Containerization)

## License

This project is created for educational/demonstration purposes.