FROM golang:1.25-alpine AS builder
WORKDIR /app
COPY . .
RUN go build -o backend main.go
# RUN
FROM alpine:latest
WORKDIR /app
COPY --from=builder /app/backend backend
EXPOSE 8080
CMD ["./backend"]