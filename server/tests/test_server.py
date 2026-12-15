"""Regressões HTTP reais com PHP/SQLite, isoladas em diretório temporário.
Uso: PHP_BIN=/caminho/php python3 server/tests/test_server.py
"""
import base64
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import shutil
import signal
import socket
import subprocess
import tempfile
import threading
import time
from urllib.error import HTTPError
from urllib.request import Request, urlopen

PHP = os.environ.get("PHP_BIN", "php")
SOURCE = Path(__file__).resolve().parents[1] / "public_html"
PNG = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jO2kAAAAASUVORK5CYII=")


def run():
    with tempfile.TemporaryDirectory(prefix="snaplens-server-test-") as directory:
        root = Path(directory) / "public"
        shutil.copytree(SOURCE, root, ignore=shutil.ignore_patterns("config.php", "_data", "assets", "download"))
        (root / "config.php").write_text("<?php return ['base_url' => 'http://localhost', 'rate_limit_uploads' => 1000];")
        with socket.socket() as listener:
            listener.bind(("127.0.0.1", 0))
            port = listener.getsockname()[1]
        env = dict(os.environ, PHP_CLI_SERVER_WORKERS="4")
        log = open(Path(directory) / "server.log", "w+")
        server = subprocess.Popen([PHP, "-S", f"127.0.0.1:{port}", "-t", str(root)], env=env, stdout=log, stderr=log, start_new_session=True)
        base = f"http://127.0.0.1:{port}"

        def request(path, method="GET", body=None, headers=None):
            req = Request(base + path, data=body, headers=headers or {}, method=method)
            try:
                with urlopen(req, timeout=10) as response:
                    return response.status, response.headers, response.read()
            except HTTPError as error:
                return error.code, error.headers, error.read()

        def upload(once=False):
            boundary = "SnapLensTestBoundary"
            body = (f"--{boundary}\r\nContent-Disposition: form-data; name=\"expires\"\r\n\r\n3600\r\n"
                    f"--{boundary}\r\nContent-Disposition: form-data; name=\"once\"\r\n\r\n{int(once)}\r\n"
                    f"--{boundary}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"image.png\"\r\nContent-Type: image/png\r\n\r\n").encode() + PNG + f"\r\n--{boundary}--\r\n".encode()
            status, _, data = request("/api/upload.php", "POST", body, {"Content-Type": f"multipart/form-data; boundary={boundary}"})
            assert status == 201, (status, data)
            return json.loads(data)

        try:
            for _ in range(100):
                try:
                    # Inicializa o banco antes dos testes concorrentes.
                    if request("/image.php?id=0000000000")[0] == 410:
                        break
                except OSError:
                    time.sleep(0.05)
            else:
                raise AssertionError("PHP não iniciou")

            normal = upload()
            path = "/image.php?id=" + normal["id"]
            for _ in range(2):
                status, headers, data = request(path)
                assert status == 200 and data == PNG
                assert "no-store" in headers["Cache-Control"]
            payload = json.dumps({"id": normal["id"], "token": "wrong"}).encode()
            assert request("/api/delete.php", "POST", payload, {"Content-Type": "application/json"})[0] == 403
            payload = json.dumps({"id": normal["id"], "token": normal["delete_token"]}).encode()
            assert request("/api/delete.php", "POST", payload, {"Content-Type": "application/json"})[0] == 200
            assert request(path)[0] == 410
            print("PASS: upload, imagem normal, cache e revogação")

            once = upload(True)
            path = "/image.php?id=" + once["id"]
            assert request(path, "HEAD")[0] == 200
            status, _, page = request("/view.php?id=" + once["id"])
            assert status == 200 and b'property="og:image"' not in page
            assert request(path)[2] == PNG
            assert not (root / "_data/files" / (once["id"] + ".png")).exists()
            assert request(path)[0] == 410
            print("PASS: HEAD e preview não consomem; primeira entrega apaga o arquivo")

            for attempt in range(3):
                once = upload(True)
                path = "/image.php?id=" + once["id"]
                barrier = threading.Barrier(12)
                def fetch(_):
                    barrier.wait()
                    return request(path)
                with ThreadPoolExecutor(max_workers=12) as pool:
                    responses = list(pool.map(fetch, range(12)))
                assert sum(status == 200 for status, _, _ in responses) == 1, [r[0] for r in responses]
                assert all(status in (200, 410) for status, _, _ in responses)
                assert all("no-store" in headers["Cache-Control"] for _, headers, _ in responses)
            print("PASS: 3 rodadas de 12 acessos simultâneos, uma única entrega por link")

            expired = upload()
            script = "require $argv[1]; run('UPDATE links SET expires_at = ? WHERE id = ?', [time()-1, $argv[2]]);"
            subprocess.run([PHP, "-r", script, str(root / "lib.php"), expired["id"]], check=True)
            assert request("/image.php?id=" + expired["id"])[0] == 410
            print("PASS: link expirado não entrega a imagem")
        except Exception:
            log.flush()
            print((Path(directory) / "server.log").read_text())
            raise
        finally:
            os.killpg(server.pid, signal.SIGTERM)
            server.wait(timeout=5)
            log.close()


if __name__ == "__main__":
    run()
