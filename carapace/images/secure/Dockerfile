# Hardened image: pinned builder, static binary, distroless nonroot runtime,
# no shell, no package manager, no embedded secrets, explicit USER + HEALTHCHECK.
# This is what carapace's scanners must accept.
FROM golang:1.23.4-bookworm@sha256:95db116434e3f21a2a15600ffc7169bf380c6bfd021b154d106fcb346721c277 AS build
WORKDIR /src
COPY app/ .
# static, stripped binary — no libc, no dynamic loader in the final image
RUN CGO_ENABLED=0 GOFLAGS=-trimpath go build -ldflags="-s -w" -o /server main.go

FROM gcr.io/distroless/static-debian12@sha256:afa5c872c891853ca7fcf1f12c3edb23f7eeef36189728842dd51042ff57f7ab
COPY --from=build /server /server
USER nonroot:nonroot
EXPOSE 8080
HEALTHCHECK CMD ["/server", "-healthcheck"]
ENTRYPOINT ["/server"]
