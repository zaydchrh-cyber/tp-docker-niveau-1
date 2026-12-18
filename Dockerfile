FROM wordpress:latest

HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
  CMD curl -fsS http://localhost/wp-login.php -o /dev/null || exit 1
