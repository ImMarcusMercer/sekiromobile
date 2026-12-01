FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends python3 ca-certificates libfontconfig1 libgl1 libx11-6 libxcursor1 libxinerama1 libxrandr2 libxi6 libasound2t64 && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY MortalBlade.x86_64 build-info.json ./
COPY deploy/supervise.py ./
RUN chmod 755 /app/MortalBlade.x86_64 && useradd --uid 10001 --create-home game
USER game
EXPOSE 7777/udp 8080/tcp
HEALTHCHECK --interval=5s --timeout=3s --start-period=40s --retries=4 CMD python3 -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/health', timeout=2).read()"
ENTRYPOINT ["python3", "/app/supervise.py"]
