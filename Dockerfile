FROM alpine:latest

ARG PB_VERSION=0.43.1
ARG TARGETARCH

WORKDIR /app

RUN apk add --no-cache ca-certificates wget \
    && apk add --no-cache --virtual .build-deps unzip \
    && wget -q "https://ganigeorgiev.com/meta/pocketbase/pocketbase/download/v${PB_VERSION}/pocketbase_${PB_VERSION}_linux_amd64.zip" -O /tmp/pb.zip \
    && unzip /tmp/pb.zip -d /app/ \
    && rm -f /tmp/pb.zip \
    && apk del .build-deps \
    && adduser -D -H -u 1000 pocketbase \
    && chown -R pocketbase:pocketbase /app

COPY --chown=pocketbase:pocketbase ./migrations /app/pb_migrations
COPY --chown=pocketbase:pocketbase ./hooks /app/pb_hooks

USER pocketbase

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://127.0.0 || exit 1

CMD ["/app/pocketbase", "serve", "--http=0.0.0.0:8080", "--encryptionEnv=PB_ENCRYPTION_KEY"]
