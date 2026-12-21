# Anka Protokolü ayrı sunucusu. Derleme:  docker build -t anka-sunucu server
# Çalıştırma:  docker run -p 24760:24760/udp anka-sunucu
FROM debian:bookworm-slim
ARG SURUM=latest
ARG REPO
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip libfontconfig1 && rm -rf /var/lib/apt/lists/*
WORKDIR /oyun
RUN test -n "$REPO" && if [ "$SURUM" = latest ]; then U=https://github.com/$REPO/releases/latest/download; else U=https://github.com/$REPO/releases/download/$SURUM; fi && curl -fsSL -o s.zip $U/AnkaProtokolu-Sunucu-Linux.zip && unzip -q s.zip && rm s.zip && chmod +x anka-sunucu.x86_64
RUN useradd -m anka && chown -R anka /oyun
USER anka
ENV PORT=24760
EXPOSE 24760/udp 24760/tcp
CMD ["./anka-sunucu.x86_64", "--headless", "--", "server"]
