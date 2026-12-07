# Deliberately bad: this is what carapace's scanners must reject.
FROM debian:latest
RUN apt-get update && apt-get install -y curl python3 golang
ENV AWS_SECRET_ACCESS_KEY=7Kq9fWcZ2pL8xRtY0nBvA3mHsQ1dJeUgN6iO4rT
COPY app /app
WORKDIR /app
RUN go build -o /server main.go
EXPOSE 8080
CMD /server
