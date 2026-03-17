import math
import os
import threading
import time

from flask import Flask, jsonify, request

app = Flask(__name__)

# In-memory store to simulate gradual memory growth
_memory_store = []
_lock = threading.Lock()

# Cap to avoid OOM — release oldest chunk when > 200MB allocated
MAX_MEMORY_MB = 200


@app.route("/")
def index():
    with _lock:
        total_mb = sum(len(c) for c in _memory_store) // (1024 * 1024)
    return jsonify({"status": "ok", "allocated_mb": total_mb})


@app.route("/health")
def health():
    return jsonify({"status": "healthy"})


@app.route("/cpu")
def cpu_stress():
    """Burn CPU for `duration` seconds (default 0.5s)."""
    duration = float(request.args.get("duration", 0.5))
    duration = min(duration, 5.0)  # cap at 5s per request
    start = time.time()
    result = 0.0
    while time.time() - start < duration:
        for i in range(1, 5000):
            result += math.sqrt(i) * math.sin(i) * math.cos(i)
    return jsonify({"burned_seconds": round(time.time() - start, 3)})


@app.route("/memory")
def memory_stress():
    """Allocate `mb` megabytes and keep them (default 2MB)."""
    mb = int(request.args.get("mb", 2))
    mb = min(mb, 50)  # cap per request

    with _lock:
        current_mb = sum(len(c) for c in _memory_store) // (1024 * 1024)

        # Release oldest chunk if we're over the cap
        while current_mb >= MAX_MEMORY_MB and _memory_store:
            released = _memory_store.pop(0)
            current_mb -= len(released) // (1024 * 1024)

        chunk = bytearray(mb * 1024 * 1024)
        _memory_store.append(chunk)
        total_mb = sum(len(c) for c in _memory_store) // (1024 * 1024)

    return jsonify({"allocated_mb": mb, "total_mb": total_mb})


@app.route("/reset")
def reset():
    with _lock:
        _memory_store.clear()
    return jsonify({"status": "memory cleared"})


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 8080))
    app.run(host="0.0.0.0", port=port)
