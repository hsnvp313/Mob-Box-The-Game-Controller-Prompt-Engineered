import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:math';

void main() {
  runApp(const GameControllerApp());
}

class GameControllerApp extends StatelessWidget {
  const GameControllerApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mob-Box Game Controller',
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.deepPurple,
        scaffoldBackgroundColor: const Color(0xFF1A1A2E),
      ),
      home: const ControllerScreen(),
    );
  }
}

class ControllerScreen extends StatefulWidget {
  const ControllerScreen({Key? key}) : super(key: key);

  @override
  State<ControllerScreen> createState() => _ControllerScreenState();
}

class _ControllerScreenState extends State<ControllerScreen> {
  Socket? _socket;
  bool _isConnected = false;
  String _serverIp = '192.';
  final int _serverPort = 5555;
  
  Offset _leftJoystickPosition = Offset.zero;
  Offset _rightJoystickPosition = Offset.zero;
  
  Map<String, bool> _buttons = {
    'A': false,
    'B': false,
    'X': false,
    'Y': false,
    'LB': false,
    'RB': false,
    'LT': false,
    'RT': false,
    'MENU': false,
  };

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _socket?.close();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _connectToServer() async {
    try {
      _socket = await Socket.connect(_serverIp, _serverPort);
      setState(() {
        _isConnected = true;
      });
      
      _socket!.listen(
        (data) {
          // Handle server responses if needed
        },
        onDone: () {
          setState(() {
            _isConnected = false;
          });
        },
        onError: (error) {
          setState(() {
            _isConnected = false;
          });
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connection failed: $e')),
      );
    }
  }

  void _sendControllerData() {
    if (_socket == null || !_isConnected) return;

    final data = {
      'leftStick': {
        'x': _leftJoystickPosition.dx,
        'y': _leftJoystickPosition.dy,
      },
      'rightStick': {
        'x': _rightJoystickPosition.dx,
        'y': _rightJoystickPosition.dy,
      },
      'buttons': _buttons,
    };

    try {
      _socket!.write(jsonEncode(data) + '\n');
    } catch (e) {
      print('Send error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isConnected) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Mob-Box'),
        ),
        body: _buildConnectionPanel(),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: _buildControllerLayout(),
      ),
    );
  }

  Widget _buildConnectionPanel() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        margin: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF16213E),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.gamepad,
              size: 60,
              color: Colors.deepPurple,
            ),
            const SizedBox(height: 23),
            TextField(
              decoration: const InputDecoration(
                labelText: 'PC IP Address',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.computer),
              ),
              controller: TextEditingController(text: _serverIp),
              onChanged: (value) => _serverIp = value,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _connectToServer,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  backgroundColor: Colors.deepPurple,
                ),
                child: const Text(
                  'Connect',
                  style: TextStyle(fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControllerLayout() {
    return Stack(
      children: [
        // Left Joystick (bottom left)
        Positioned(
          left: 40,
          bottom: 40,
          child: Joystick(
            size: 140,
            onUpdate: (offset) {
              setState(() {
                _leftJoystickPosition = offset;
              });
              _sendControllerData();
            },
          ),
        ),
        
        // Right Joystick (bottom right, slightly higher than left)
        Positioned(
          right: 40,
          bottom: 230,
          child: Joystick(
            size: 140,
            onUpdate: (offset) {
              setState(() {
                _rightJoystickPosition = offset;
              });
              _sendControllerData();
            },
          ),
        ),
        
        // Action Buttons (A, B, X, Y) - middle right, above right joystick
        Positioned(
          right: 90,
          top: MediaQuery.of(context).size.height * 0.35,
          child: _buildActionButtons(),
        ),
        
        // Left Shoulder Buttons (top left)
        Positioned(
          left: 15,
          top: 15,
          child: Column(
            children: [
              _buildShoulderButton('LT'),
              const SizedBox(height: 8),
              _buildShoulderButton('LB'),
            ],
          ),
        ),
        
        // Right Shoulder Buttons (top right)
        Positioned(
          right: 15,
          bottom: 40,
          child: Column(
            children: [
              _buildShoulderButton('RT'),
              const SizedBox(height: 8),
              _buildShoulderButton('RB'),
            ],
          ),
        ),
        
        // Connection Status Indicator
        Positioned(
          top: 15,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green, width: 2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.check_circle, color: Colors.green, size: 16),
                  SizedBox(width: 6),
                  Text(
                    'Connected',
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        
        // Menu Button (center of screen)
        Positioned(
          left: 0,
          right: 0,
          top: MediaQuery.of(context).size.height * 0.5 - 30,
          child: Center(
            child: _buildMenuButton(),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return SizedBox(
      width: 180,
      height: 180,
      child: Stack(
        children: [
          // Y button (top)
          Positioned(
            top: 0,
            left: 65,
            child: _buildButton('Y', Colors.yellow),
          ),
          // B button (right)
          Positioned(
            right: 0,
            top: 65,
            child: _buildButton('B', Colors.red),
          ),
          // A button (bottom)
          Positioned(
            bottom: 0,
            left: 65,
            child: _buildButton('A', Colors.green),
          ),
          // X button (left)
          Positioned(
            left: 0,
            top: 65,
            child: _buildButton('X', Colors.blue),
          ),
        ],
      ),
    );
  }

  Widget _buildButton(String label, Color color) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() {
          _buttons[label] = true;
        });
        _sendControllerData();
      },
      onTapUp: (_) {
        setState(() {
          _buttons[label] = false;
        });
        _sendControllerData();
      },
      onTapCancel: () {
        setState(() {
          _buttons[label] = false;
        });
        _sendControllerData();
      },
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: _buttons[label]! ? color : color.withOpacity(0.3),
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 3),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShoulderButton(String label) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() {
          _buttons[label] = true;
        });
        _sendControllerData();
      },
      onTapUp: (_) {
        setState(() {
          _buttons[label] = false;
        });
        _sendControllerData();
      },
      onTapCancel: () {
        setState(() {
          _buttons[label] = false;
        });
        _sendControllerData();
      },
      child: Container(
        width: 80,
        height: 40,
        decoration: BoxDecoration(
          color: _buttons[label]! 
              ? Colors.deepPurple 
              : Colors.deepPurple.withOpacity(0.3),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.deepPurple, width: 2),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuButton() {
    return GestureDetector(
      onTapDown: (_) {
        setState(() {
          _buttons['MENU'] = true;
        });
        _sendControllerData();
      },
      onTapUp: (_) {
        setState(() {
          _buttons['MENU'] = false;
        });
        _sendControllerData();
      },
      onTapCancel: () {
        setState(() {
          _buttons['MENU'] = false;
        });
        _sendControllerData();
      },
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: _buttons['MENU']! 
              ? Colors.white.withOpacity(0.9)
              : Colors.white.withOpacity(0.2),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Icon(
          Icons.menu,
          color: _buttons['MENU']! ? Colors.black : Colors.white,
          size: 32,
        ),
      ),
    );
  }
}

class Joystick extends StatefulWidget {
  final double size;
  final Function(Offset) onUpdate;

  const Joystick({
    Key? key,
    required this.size,
    required this.onUpdate,
  }) : super(key: key);

  @override
  State<Joystick> createState() => _JoystickState();
}

class _JoystickState extends State<Joystick> {
  Offset _position = Offset.zero;

  void _updatePosition(Offset localPosition) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final delta = localPosition - center;
    final distance = delta.distance;
    final maxDistance = widget.size / 2 - 20;

    if (distance > maxDistance) {
      final angle = atan2(delta.dy, delta.dx);
      _position = Offset(
        cos(angle) * maxDistance,
        sin(angle) * maxDistance,
      );
    } else {
      _position = delta;
    }

    // Normalize to -1.0 to 1.0 range
    final normalized = Offset(
      _position.dx / maxDistance,
      _position.dy / maxDistance,
    );

    widget.onUpdate(normalized);
    setState(() {});
  }

  void _resetPosition() {
    _position = Offset.zero;
    widget.onUpdate(Offset.zero);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (details) {
        _updatePosition(details.localPosition);
      },
      onPanEnd: (_) {
        _resetPosition();
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.2),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey, width: 2),
        ),
        child: Stack(
          children: [
            Center(
              child: Transform.translate(
                offset: _position,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.deepPurple,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}