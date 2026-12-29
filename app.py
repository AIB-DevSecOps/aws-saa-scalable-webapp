"""A small training web application, with no user input or stored user data."""
import html
import json
import os
import socket
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

REGION = os.getenv("AWS_REGION", "eu-north-1")
HOST = os.getenv("DB_HOST", "")
SECRET = os.getenv("DB_SECRET_ARN", "")
CSS = b"body{font-family:system-ui;background:#f2f5fa;color:#17233b;margin:4rem auto;max-width:760px;padding:1rem}main{background:white;border:1px solid #dce5ef;border-radius:12px;padding:2rem}a{color:#245eac}code{background:#edf1f8;padding:.3rem}"

def database_status():
    if not HOST or not SECRET:
        return 503, {"database": "not enabled"}
    try:
        import boto3
        import psycopg2
        response = boto3.client("secretsmanager", region_name=REGION).get_secret_value(SecretId=SECRET)
        credentials = json.loads(response["SecretString"])
        with psycopg2.connect(
            host=HOST, dbname="manara", user=credentials["username"],
            password=credentials["password"], sslmode="verify-full",
            sslrootcert="/opt/manara/rds-ca.pem", connect_timeout=5,
            options="-c statement_timeout=5000"
        ) as connection:
            with connection.cursor() as cursor:
                cursor.execute("SELECT 1")
                assert cursor.fetchone() == (1,)
        connection.close()
        return 200, {"database": "connected", "query": "SELECT 1"}
    except Exception:
        return 503, {"database": "unavailable"}

class Handler(BaseHTTPRequestHandler):
    def send(self, code, body, content_type="application/json", cache="no-store"):
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Cache-Control", cache)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        path = self.path.split("?", 1)[0]
        if path == "/health":
            self.send(200, b'{"status":"healthy"}')
        elif path == "/db":
            code, result = database_status()
            self.send(code, json.dumps(result).encode())
        elif path == "/static/style.css":
            self.send(200, CSS, "text/css", "public, max-age=3600")
        elif path == "/":
            name = html.escape(socket.gethostname())
            body = f"""<!doctype html><html lang="en"><meta charset="utf-8">
<title>Manara AWS lab</title><link rel="stylesheet" href="/static/style.css">
<main><h1>Scalable web application on AWS</h1>
<p>Manara | AWS Solutions Architect Associate</p>
<p>Application instance: <code>{name}</code></p>
<p>Try <a href="/health">health check</a> or <a href="/db">database check</a>.</p>
<p>Terraform · EC2 · Application Load Balancer · Auto Scaling</p></main></html>"""
            self.send(200, body.encode(), "text/html; charset=utf-8")
        else:
            self.send(404, b'{"error":"not found"}')

if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
