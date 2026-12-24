"""Aplicação mínima do Golden Pipeline: responde "ok" na porta 8080."""
from wsgiref.simple_server import make_server


def app(environ, start_response):
    if environ.get("REQUEST_METHOD") != "GET":
        start_response("405 Method Not Allowed", [("Content-Type", "text/plain")])
        return [b"method not allowed"]
    body = b"ok"
    start_response("200 OK", [("Content-Type", "text/plain"), ("Content-Length", str(len(body)))])
    return [body]


if __name__ == "__main__":
    with make_server("", 8080, app) as server:
        server.serve_forever()
