# Same as application_service/Dockerfile
FROM ruby:3.2.0-alpine

RUN apk add --no-cache \
    build-base \
    mysql-dev \
    nodejs \
    npm \
    tzdata

WORKDIR /app

COPY Gemfile Gemfile.lock ./
RUN bundle install

COPY . .

RUN mkdir -p tmp/pids
RUN mkdir -p shared

EXPOSE 3000

CMD ["rails", "server", "-b", "0.0.0.0"]