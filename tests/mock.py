"""Loopback servers for the end-to-end tests: HTTP and JSON-RPC on one port, a gRPC echo on another.

python3 tests/mock.py HTTP_PORT GRPC_PORT

POST /drift changes what GET /users answers. The gRPC side speaks just enough HTTP/2 to send each message back.
"""
import json, socketserver, struct, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

state = {"drift": False}


class Http(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):
        pass

    def answer(self, status, value):
        body = json.dumps(value).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("X-Request-Id", str(time.time_ns()))
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/users":
            name = "Grace" if state["drift"] else "Ada"
            self.answer(200, {"users": [{"id": 1, "name": name}], "token": "server-secret-%d" % time.time_ns()})
        elif path == "/slow":
            time.sleep(5)
            self.answer(200, {"slow": True})
        else:
            self.answer(404, {"error": "not found"})

    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        if self.path == "/drift":
            state["drift"] = not state["drift"]
            self.answer(200, {})
        elif self.path == "/rpc":
            r = json.loads(body)
            self.answer(200, {"jsonrpc": "2.0", "id": r["id"], "result": sum(r["params"])})
        else:
            self.answer(201, {"got": body.decode(), "authorization": self.headers.get("Authorization")})


def frame(kind, flags, stream, payload=b""):
    return struct.pack(">I", len(payload))[1:] + bytes([kind, flags]) + struct.pack(">I", stream) + payload


def literal(name, value):
    return b"\x00" + bytes([len(name)]) + name + bytes([len(value)]) + value


class Grpc(socketserver.StreamRequestHandler):
    def handle(self):
        try:
            self.rfile.read(24)
            self.wfile.write(frame(4, 0, 0))
            data = {}
            while True:
                head = self.rfile.read(9)
                if len(head) < 9:
                    return
                size, kind, flags = int.from_bytes(head[:3], "big"), head[3], head[4]
                stream = int.from_bytes(head[5:], "big") & 0x7FFFFFFF
                payload = self.rfile.read(size)
                if kind == 4 and not flags & 1:
                    self.wfile.write(frame(4, 1, 0))
                elif kind == 6 and not flags & 1:
                    self.wfile.write(frame(6, 1, 0, payload))
                elif kind == 0:
                    data[stream] = data.get(stream, b"") + payload
                if kind in (0, 1) and flags & 1:
                    self.wfile.write(frame(1, 4, stream, b"\x88" + literal(b"content-type", b"application/grpc")))
                    self.wfile.write(frame(0, 0, stream, data.pop(stream, b"")))
                    self.wfile.write(frame(1, 5, stream, literal(b"grpc-status", b"0")))
        except OSError:
            pass


class Threaded(socketserver.ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True


if __name__ == "__main__":
    http_port, grpc_port = int(sys.argv[1]), int(sys.argv[2])
    threading.Thread(target=Threaded(("127.0.0.1", grpc_port), Grpc).serve_forever, daemon=True).start()
    server = ThreadingHTTPServer(("127.0.0.1", http_port), Http)
    print("ready", flush=True)
    server.serve_forever()
