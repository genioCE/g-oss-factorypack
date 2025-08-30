#!/usr/bin/env python3
import os, time, json, random
import paho.mqtt.client as mqtt

BROKER = os.getenv("BROKER","localhost")
TOPIC  = os.getenv("TOPIC","factory/line1/opcua")

client = mqtt.Client()
client.connect(BROKER, 1883, 60)

state = "RUN"
speed = 100.0
good = 0
reject = 0

print(f"Publishing to {BROKER} topic {TOPIC} (Ctrl+C to stop)")
try:
    while True:
        # simple state machine
        r = random.random()
        if r < 0.02:
            state = "STOP"
        elif r < 0.50:
            state = "RUN"
        else:
            state = "IDLE"

        if state == "RUN":
            delta = random.randint(3,7)
            good += delta
            reject += 1 if random.random() < 0.05 else 0
            speed = 100.0 + random.uniform(-10,10)
        elif state == "IDLE":
            speed = 0.0
        else:
            speed = 0.0

        payload = {
            "name":"line1",
            "state": state,
            "speed": speed,
            "good_count": good,
            "reject_count": reject,
            "ts": int(time.time()*1000)
        }
        client.publish(TOPIC, json.dumps(payload), qos=0, retain=False)
        time.sleep(1.5)
except KeyboardInterrupt:
    pass
