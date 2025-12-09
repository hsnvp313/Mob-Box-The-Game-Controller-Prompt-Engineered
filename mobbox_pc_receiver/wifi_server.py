"""
Mobile Game Controller - PC Receiver
Receives controller data via TCP socket and emulates Xbox controller using ViGEm
"""

import socket
import json
import threading
from typing import Dict, Optional
import time

try:
    import vgamepad as vg
except ImportError:
    print("Please install vgamepad: pip install vgamepad")
    exit(1)


class ControllerReceiver:
    def __init__(self, host: str = '0.0.0.0', port: int = 5555):
        self.host = host
        self.port = port
        self.server_socket: Optional[socket.socket] = None
        self.client_socket: Optional[socket.socket] = None
        self.running = False
        
        # Initialize virtual Xbox 360 controller
        self.gamepad = vg.VX360Gamepad()
        
        # Button mapping
        self.button_map = {
            'A': vg.XUSB_BUTTON.XUSB_GAMEPAD_A,
            'B': vg.XUSB_BUTTON.XUSB_GAMEPAD_B,
            'X': vg.XUSB_BUTTON.XUSB_GAMEPAD_X,
            'Y': vg.XUSB_BUTTON.XUSB_GAMEPAD_Y,
            'LB': vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_SHOULDER,
            'RB': vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_SHOULDER,
            'MENU': vg.XUSB_BUTTON.XUSB_GAMEPAD_START,
        }
        
        print("Virtual Xbox 360 Controller initialized")
    
    def start(self):
        """Start the TCP server"""
        self.running = True
        self.server_socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.server_socket.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        
        try:
            self.server_socket.bind((self.host, self.port))
            self.server_socket.listen(1)
            print(f"Server listening on {self.host}:{self.port}")
            print("Waiting for mobile controller to connect...")
            
            # Accept connection
            self.client_socket, address = self.server_socket.accept()
            print(f"Connected to {address}")
            
            # Start receiving data
            self._receive_loop()
            
        except Exception as e:
            print(f"Server error: {e}")
        finally:
            self.cleanup()
    
    def _receive_loop(self):
        """Main loop to receive and process controller data"""
        buffer = ""
        
        try:
            while self.running:
                data = self.client_socket.recv(4096).decode('utf-8')
                if not data:
                    print("Connection closed by client")
                    break
                
                buffer += data
                
                # Process complete JSON messages (newline-delimited)
                while '\n' in buffer:
                    message, buffer = buffer.split('\n', 1)
                    if message.strip():
                        try:
                            controller_data = json.loads(message)
                            self._update_gamepad(controller_data)
                        except json.JSONDecodeError as e:
                            print(f"JSON decode error: {e}")
                
        except Exception as e:
            print(f"Receive error: {e}")
    
    def _update_gamepad(self, data: Dict):
        """Update virtual gamepad with received data"""
        try:
            # Update left stick
            left_stick = data.get('leftStick', {})
            left_x = float(left_stick.get('x', 0))
            left_y = float(left_stick.get('y', 0))
            self.gamepad.left_joystick_float(x_value_float=left_x, y_value_float=-left_y)
            
            # Update right stick
            right_stick = data.get('rightStick', {})
            right_x = float(right_stick.get('x', 0))
            right_y = float(right_stick.get('y', 0))
            self.gamepad.right_joystick_float(x_value_float=right_x, y_value_float=-right_y)
            
            # Update buttons
            buttons = data.get('buttons', {})
            for button_name, is_pressed in buttons.items():
                if button_name in self.button_map:
                    if is_pressed:
                        self.gamepad.press_button(self.button_map[button_name])
                    else:
                        self.gamepad.release_button(self.button_map[button_name])
                elif button_name == 'LT':
                    # Left trigger (0-255)
                    value = 255 if is_pressed else 0
                    self.gamepad.left_trigger(value=value)
                elif button_name == 'RT':
                    # Right trigger (0-255)
                    value = 255 if is_pressed else 0
                    self.gamepad.right_trigger(value=value)
            
            # Update the gamepad state
            self.gamepad.update()
            
        except Exception as e:
            print(f"Gamepad update error: {e}")
    
    def cleanup(self):
        """Clean up resources"""
        self.running = False
        
        if self.client_socket:
            try:
                self.client_socket.close()
            except:
                pass
        
        if self.server_socket:
            try:
                self.server_socket.close()
            except:
                pass
        
        print("Server stopped")


class ControllerReceiverUDP:
    """Alternative UDP-based receiver for lower latency"""
    
    def __init__(self, host: str = '0.0.0.0', port: int = 5555):
        self.host = host
        self.port = port
        self.socket: Optional[socket.socket] = None
        self.running = False
        
        # Initialize virtual Xbox 360 controller
        self.gamepad = vg.VX360Gamepad()
        
        # Button mapping
        self.button_map = {
            'A': vg.XUSB_BUTTON.XUSB_GAMEPAD_A,
            'B': vg.XUSB_BUTTON.XUSB_GAMEPAD_B,
            'X': vg.XUSB_BUTTON.XUSB_GAMEPAD_X,
            'Y': vg.XUSB_BUTTON.XUSB_GAMEPAD_Y,
            'LB': vg.XUSB_BUTTON.XUSB_GAMEPAD_LEFT_SHOULDER,
            'RB': vg.XUSB_BUTTON.XUSB_GAMEPAD_RIGHT_SHOULDER,
            'MENU': vg.XUSB_BUTTON.XUSB_GAMEPAD_START,
        }
        
        print("Virtual Xbox 360 Controller initialized (UDP mode)")
    
    def start(self):
        """Start the UDP server"""
        self.running = True
        self.socket = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        
        try:
            self.socket.bind((self.host, self.port))
            print(f"UDP server listening on {self.host}:{self.port}")
            print("Waiting for controller data...")
            
            self._receive_loop()
            
        except Exception as e:
            print(f"Server error: {e}")
        finally:
            self.cleanup()
    
    def _receive_loop(self):
        """Main loop to receive and process controller data"""
        try:
            while self.running:
                data, address = self.socket.recvfrom(4096)
                message = data.decode('utf-8').strip()
                
                if message:
                    try:
                        controller_data = json.loads(message)
                        self._update_gamepad(controller_data)
                    except json.JSONDecodeError as e:
                        print(f"JSON decode error: {e}")
                
        except Exception as e:
            print(f"Receive error: {e}")
    
    def _update_gamepad(self, data: Dict):
        """Update virtual gamepad with received data"""
        try:
            # Update left stick
            left_stick = data.get('leftStick', {})
            left_x = float(left_stick.get('x', 0))
            left_y = float(left_stick.get('y', 0))
            self.gamepad.left_joystick_float(x_value_float=left_x, y_value_float=-left_y)
            
            # Update right stick
            right_stick = data.get('rightStick', {})
            right_x = float(right_stick.get('x', 0))
            right_y = float(right_stick.get('y', 0))
            self.gamepad.right_joystick_float(x_value_float=right_x, y_value_float=-right_y)
            
            # Update buttons
            buttons = data.get('buttons', {})
            for button_name, is_pressed in buttons.items():
                if button_name in self.button_map:
                    if is_pressed:
                        self.gamepad.press_button(self.button_map[button_name])
                    else:
                        self.gamepad.release_button(self.button_map[button_name])
                elif button_name == 'LT':
                    value = 255 if is_pressed else 0
                    self.gamepad.left_trigger(value=value)
                elif button_name == 'RT':
                    value = 255 if is_pressed else 0
                    self.gamepad.right_trigger(value=value)
            
            # Update the gamepad state
            self.gamepad.update()
            
        except Exception as e:
            print(f"Gamepad update error: {e}")
    
    def cleanup(self):
        """Clean up resources"""
        self.running = False
        
        if self.socket:
            try:
                self.socket.close()
            except:
                pass
        
        print("Server stopped")


def get_local_ip():
    """Get the local IP address"""
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except:
        return "127.0.0.1"


if __name__ == "__main__":
    print("=" * 50)
    print("Mobile Game Controller - PC Receiver")
    print("=" * 50)
    print(f"\nYour PC IP address: {get_local_ip()}")
    
    # Choose protocol
    print("Select protocol:")
    print("1. TCP (reliable, default)")
    print("2. UDP (lower latency)")
    choice = input("Enter choice (1 or 2): ").strip()
    
    try:
        if choice == "2":
            receiver = ControllerReceiverUDP()
        else:
            receiver = ControllerReceiver()
        
        receiver.start()
    except KeyboardInterrupt:
        print("\nShutting down...")
    except Exception as e:
        print(f"Error: {e}")
        