FROM golang:1.27.5-bookworm AS builder

WORKDIR /go/src/github.com/newrelic/newrelic-fluent-bit-output

COPY Makefile go.* *.go /go/src/github.com/newrelic/newrelic-fluent-bit-output/
COPY config/ /go/src/github.com/newrelic/newrelic-fluent-bit-output/config
COPY metrics/ /go/src/github.com/newrelic/newrelic-fluent-bit-output/metrics
COPY nrclient/ /go/src/github.com/newrelic/newrelic-fluent-bit-output/nrclient
COPY record/ /go/src/github.com/newrelic/newrelic-fluent-bit-output/record
COPY utils/ /go/src/github.com/newrelic/newrelic-fluent-bit-output/utils

ENV SOURCE=docker

# Not using default value here due to this: https://github.com/docker/buildx/issues/510
ARG TARGETPLATFORM
ENV TARGETPLATFORM=${TARGETPLATFORM:-linux/amd64}
RUN echo "Building for ${TARGETPLATFORM} architecture"
RUN make ${TARGETPLATFORM}

# fluent/fluent-bit 5.2.2 ships the Debian security fixes this image used to patch in an
# os-pkg-fix stage (libbrotli1 1.1.0-2+deb13u1 for CVE-2026-111497, libzstd1
# 1.5.7+dfsg-1+deb13u1 for CVE-2026-124851), plus libssl3t64 3.5.10-1~deb13u1 and
# libc6 2.41-12+deb13u6, so no OS packages are patched here any more.
FROM fluent/fluent-bit:5.2.2
# Expose this env variable so that the version can be used in the helm chart
ENV FBVERSION=5.2.2

COPY --from=builder /go/src/github.com/newrelic/newrelic-fluent-bit-output/out_newrelic-linux-*.so /fluent-bit/bin/out_newrelic.so
COPY *.conf /fluent-bit/etc/

CMD ["/fluent-bit/bin/fluent-bit", "-c", "/fluent-bit/etc/fluent-bit.conf", "-e", "/fluent-bit/bin/out_newrelic.so"]
