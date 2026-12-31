#!/usr/bin/env python3
"""server.py: the transactions of the loading test, as an API gives them. 16 pages of 600, about 145 kB of JSON each; every answer
waits 250 ms, as a network does, and the first one a second, so that the screen is there before it. The phone reaches it through the cable:

    python3 server.py & adb reverse tcp:8787 tcp:8787

GET /transactions?page=0 ... page=15"""
import json, sys, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

PAGES, SIZE, WAIT, FIRST, PORT = 16, 600, .25, 1, 8787
MERCHANTS = ["Swiggy", "Zomato", "BigBasket", "Amazon", "Flipkart", "Uber", "Ola", "IRCTC", "Airtel", "Jio", "BESCOM", "Netflix", "Spotify",
             "Apollo", "Decathlon", "Croma", "Blinkit", "Zepto", "MakeMyTrip", "PVR"]
CATEGORIES = ["Food and dining", "Groceries", "Shopping", "Transport", "Bills", "Health", "Entertainment", "Transfers"]


def transaction(i):  # SPEC2.md, Data, with what a bank's API sends beside it
    income = i % 9 == 4
    return {"id": i, "reference": f"TXN{i * 7919 % 10 ** 10:010d}", "merchant": "Salary credit" if income else MERCHANTS[i * 7 % 20],
            "category": "Income" if income else CATEGORIES[i * 5 % 8], "amount": 20000 + i * 7919 % 60000 if income else -(40 + i * 7919 % 4960),
            "currency": "INR", "income": income, "needsReview": i % 13 == 6, "time": f"{1 + i * 5 % 12}:{i * 17 % 60:02d} {'am' if i % 2 else 'pm'}",
            "status": "posted", "account": {"bank": "HDFC", "last4": "4821"}, "note": None}


BODY = [json.dumps({"page": p, "pages": PAGES, "transactions": [transaction(i) for i in range(p * SIZE, (p + 1) * SIZE)]},
                   ensure_ascii=False, separators=(",", ":")).encode() for p in range(PAGES)]


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def do_GET(self):
        page = int(parse_qs(urlparse(self.path).query).get("page", ["0"])[0]); body = BODY[page]
        time.sleep(WAIT if page else FIRST)
        self.send_response(200); self.send_header("Content-Type", "application/json; charset=utf-8"); self.send_header("Content-Length", str(len(body)))
        self.end_headers(); self.wfile.write(body)

    def log_message(self, *a): pass


if __name__ == "__main__":
    print(f"{PAGES} pages of {SIZE}, {len(BODY[0]):,} bytes each, on port {PORT}", flush=True)
    ThreadingHTTPServer.daemon_threads = True
    ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
