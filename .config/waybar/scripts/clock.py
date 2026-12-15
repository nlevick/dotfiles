import json
import time
from datetime import datetime


def clock(now):
    day = "MTWRFSU"[now.weekday()]
    return {"text": f"{day} {now:%d  %H:%M}", "alt": f"{day} {now:%d  %I:%M %p}"}


if __name__ == "__main__":
    while True:
        now = datetime.now()
        print(json.dumps(clock(now)), flush=True)
        time.sleep(60 - now.second - now.microsecond / 1_000_000)
