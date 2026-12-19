FROM alpine:3.25.1

LABEL maintainer "genzouw <genzouw@gmail.com>"

# 非 root 実行（Trivy DS-0002 対応）。ホストの一般ユーザー（UID/GID 1000）と揃え、
# マウントなし実行時でも /workdir へ書き込めるよう所有権を設定する
RUN apk add --no-cache \
  gnupg \
  && addgroup -g 1000 -S gpg \
  && adduser -D -u 1000 -S -G gpg -h /workdir gpg \
  && mkdir -p /workdir \
  && chown gpg:gpg /workdir \
  ;

ENV HOME /workdir

WORKDIR "/workdir"

USER 1000:1000

CMD ["--help"]

ENTRYPOINT ["gpg"]
