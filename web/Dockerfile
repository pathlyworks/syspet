# SysPet web image: nginx that runs as a normal user (listens on 8080, not 80).
FROM nginxinc/nginx-unprivileged:alpine
COPY --chown=101:101 . /usr/share/nginx/html
