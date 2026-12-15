"""seal.py add|check KEYFILE CONTEXT FILE: append / check-and-strip an HMAC-SHA256 tag (last 64 bytes) bound to CONTEXT."""
import hashlib
import hmac
import sys

mode, keyfile, ctx, path = sys.argv[1:5]
key = hmac.new(open(keyfile, "rb").read().strip(), b"seal-v1", hashlib.sha256).digest()
data = open(path, "rb").read()


def tag(d):
    return hmac.new(key, ctx.encode() + b"\0" + d, hashlib.sha256).hexdigest().encode()


if mode == "add":
    with open(path, "ab") as f:
        f.write(tag(data))
elif mode == "check":
    if len(data) <= 64 or not hmac.compare_digest(tag(data[:-64]), data[-64:]):
        sys.exit("seal: bad tag")
    with open(path, "wb") as f:
        f.write(data[:-64])
else:
    sys.exit("seal: add or check")
