#!/usr/bin/env python3
"""Mock callback receiver — test de l'US 1.2.3 (webhook « cluster ready »).

Simule l'API destinataire du callback envoyé par ansible/playbooks/notify-ready.yml.
Affiche chaque POST reçu (path, en-tête Authorization, payload JSON) et répond 200.

Usage :
    python3 scripts/mock-callback-server.py [port]      # défaut : 8000

Puis dans ansible/vars/vms.yml :
    callback_url: "http://<ip-de-cette-machine>:8000/cluster-ready"
    # (depuis les VMs/Ansible local : l'IP host-only de la machine WSL, ex 192.168.10.1)

Enfin :
    make ansible-notify        # rejoue le callback manuellement
"""
import json
import sys
from datetime import datetime
from http.server import BaseHTTPRequestHandler, HTTPServer


class CallbackHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        length = int(self.headers.get("Content-Length", 0))
        raw = self.rfile.read(length).decode("utf-8") if length else ""

        print(f"\n=== Callback reçu — {datetime.now().isoformat(timespec='seconds')} ===")
        print(f"Path   : {self.path}")
        auth = self.headers.get("Authorization")
        if auth:
            print(f"Auth   : {auth}")
        try:
            print("Payload:\n" + json.dumps(json.loads(raw), indent=2, ensure_ascii=False))
        except json.JSONDecodeError:
            print(f"Body   : {raw}")

        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(b'{"received": true}')

    def log_message(self, *args):
        pass  # silence le log d'accès par défaut (on imprime déjà l'essentiel)


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
    print(f"Mock callback server en écoute sur http://0.0.0.0:{port}")
    print("Ctrl+C pour arrêter.\n")
    try:
        HTTPServer(("0.0.0.0", port), CallbackHandler).serve_forever()
    except KeyboardInterrupt:
        print("\nArrêt du serveur.")


if __name__ == "__main__":
    main()
