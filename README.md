# Mob-Box | The Game Controller — Prompt-Engineered

A minimal Flutter mobile controller that connects to a PC game (via WebSocket/TCP/UDP).This repo is structured as a “prompt engineered” example showing connection, event handling, and haptic mapping.

## Features
- Enter PC IP on landing page and connect.
- Controller UI on second page with joystick/buttons.
- Real-time haptic feedback mapping for in-game events.
- Simple Python example server that emits events for testing.

## Run (Flutter)
1. `flutter pub get`
2. Edit IP on first screen or use the Connect dialog to enter your PC IP.
3. Run on a real device: `flutter run -d <device-id>`

## Run (Python test server)
A minimal WebSocket server to simulate events:
```python
# server.py
import asyncio
import websockets
async def handler(ws, path):
    while True:
        await ws.send('hit')   # send an event every x seconds or on user action
        await asyncio.sleep(2)

asyncio.get_event_loop().run_until_complete(
    websockets.serve(handler, '0.0.0.0', 8765)
)
asyncio.get_event_loop().run_forever()
