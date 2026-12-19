# Multi-stage build for a minimal container image.
#
# Base images are pinned by digest (Dependabot's "docker" ecosystem bumps them).
# The Go image must satisfy the `go` directive in go.mod; the official image sets
# GOTOOLCHAIN=local, so an older image fails instead of silently downloading.
FROM golang:1.27.5-alpine3.24@sha256:73ccbb50bd7aee45389a12248d61e76f144a841429551fd6208201b535b09868 AS builder

ARG VERSION=dev

WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download && go mod verify

COPY . .
RUN CGO_ENABLED=0 go build -trimpath \
    -ldflags="-s -w -X github.com/halpworld/halpradio/pkg/app.Version=${VERSION}" \
    -o /out/halpradio .

# Runtime image with mpv for audio streaming support.
FROM alpine:3.25@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e

RUN apk add --no-cache \
    mpv \
    ca-certificates \
    tzdata \
    alsa-utils \
    ncurses \
 && adduser -D -u 10001 -G audio radio

COPY --from=builder /out/halpradio /usr/local/bin/halpradio

USER radio
WORKDIR /home/radio

ENTRYPOINT ["halpradio"]
