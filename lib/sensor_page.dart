import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class SensorPage extends StatefulWidget {
  const SensorPage({super.key});

  @override
  State<SensorPage> createState() => _SensorPageState();
}

class _SensorPageState extends State<SensorPage>
    with SingleTickerProviderStateMixin {

  // ===== Credentials (ใช้ของ ESP32 เพื่ออ่าน shadow) =====
  static const String _clientId = 'f2544c88-a796-4cdd-8103-d220c8674e7d';
  static const String _token    = 'zXAzatARkhQY5yATFWahrixnDPcQWnHg';
  static const String _shadowUrl =
      'https://api.netpie.io/v2/device/shadow/data';

  bool   _isDetected  = false;
  double _distance    = 0.0;
  int    _alertCount  = 0;
  bool   _isConnected = false;
  String _statusMsg   = 'กำลังเชื่อมต่อ...';

  Timer? _pollTimer;

  late AnimationController _pulseController;
  late Animation<double>   _pulseAnimation;

  // ───────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _fetchData();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => _fetchData());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  // ───────────────────────────────────────────
  Future<void> _fetchData() async {
    try {
      final res = await http
          .get(
            Uri.parse(_shadowUrl),
            headers: {
              'Authorization': 'Device $_clientId:$_token',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final body = json.decode(res.body);
        // NETPIE shadow response: {"data":{"distance":45,"alertCount":3},...}
        final data       = body['data'] as Map<String, dynamic>?;
        final double dist = (data?['distance'] as num?)?.toDouble() ?? 0.0;
        final int    cnt  = (data?['alertCount'] as num?)?.toInt()  ?? 0;
        final bool   det  = dist > 0 && dist <= 50;

        setState(() {
          _distance    = dist;
          _alertCount  = cnt;
          _isDetected  = det;
          _isConnected = true;
          _statusMsg   = 'Online';
        });

        if (det) {
          _pulseController.repeat(reverse: true);
        } else {
          _pulseController.stop();
          _pulseController.reset();
        }
      } else {
        setState(() {
          _isConnected = false;
          _statusMsg   = 'Error ${res.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _isConnected = false;
        _statusMsg   = 'Offline';
      });
    }
  }

  // ───────────────────────────────────────────
  Color get _statusColor =>
      _isDetected ? const Color(0xFFFF4136) : const Color(0xFF2ECC71);

  // ───────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A),
      appBar: _buildAppBar(),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildRadar(),
            const SizedBox(height: 20),
            _buildAlertCard(),
            const SizedBox(height: 16),
            _buildThresholdBar(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ── AppBar ──────────────────────────────────
  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF0D1B2A),
      elevation: 0,
      title: Row(
        children: [
          const Icon(Icons.radar, color: Color(0xFF00D4FF)),
          const SizedBox(width: 10),
          const Text(
            'Blind Assist Sensor',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _isConnected
                  ? const Color(0xFF2ECC71).withOpacity(0.2)
                  : Colors.red.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isConnected
                    ? const Color(0xFF2ECC71)
                    : Colors.red,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.circle,
                    size: 8,
                    color: _isConnected
                        ? const Color(0xFF2ECC71)
                        : Colors.red),
                const SizedBox(width: 5),
                Text(
                  _statusMsg,
                  style: TextStyle(
                    color: _isConnected
                        ? const Color(0xFF2ECC71)
                        : Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Radar วงกลม ─────────────────────────────
  Widget _buildRadar() {
    return Expanded(
      flex: 3,
      child: Center(
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (_, __) => Transform.scale(
            scale: _isDetected ? _pulseAnimation.value : 1.0,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _statusColor.withOpacity(0.12),
                border:
                    Border.all(color: _statusColor.withOpacity(0.6), width: 3),
                boxShadow: [
                  BoxShadow(
                    color: _statusColor.withOpacity(0.3),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isDetected ? Icons.warning_rounded : Icons.sensors,
                    size: 64,
                    color: _statusColor,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isDetected ? 'ตรวจพบวัตถุ!' : 'ไม่พบวัตถุ',
                    style: TextStyle(
                      color: _statusColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_distance.toStringAsFixed(1)} cm',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 28,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── การ์ดนับครั้ง ────────────────────────────
  Widget _buildAlertCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A2A3A), Color(0xFF1E3A5F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFF00D4FF).withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00D4FF).withOpacity(0.1),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.notifications_active,
                      color: Color(0xFF00D4FF), size: 22),
                  SizedBox(width: 8),
                  Text(
                    'จำนวนครั้งที่แจ้งเตือน',
                    style: TextStyle(color: Colors.white60, fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$_alertCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 56,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text('ครั้ง',
                        style:
                            TextStyle(color: Colors.white60, fontSize: 18)),
                  ),
                ],
              ),
            ],
          ),
          const Spacer(),
          // ── ไอคอน refresh (อ่านค่าใหม่ทันที) ──
          // GestureDetector(
          //   onTap: _fetchData,
          //   child: Container(
          //     padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          //     decoration: BoxDecoration(
          //       color: Colors.white.withOpacity(0.07),
          //       borderRadius: BorderRadius.circular(12),
          //       border: Border.all(color: Colors.white.withOpacity(0.2)),
          //     ),
          //     child: const Column(
          //       children: [
          //         Icon(Icons.refresh_rounded,
          //             color: Colors.white70, size: 26),
          //         SizedBox(height: 4),
          //         Text('รีเฟรช',
          //             style:
          //                 TextStyle(color: Colors.white54, fontSize: 12)),
          //       ],
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }

  // ── แถบแสดงระยะ threshold ────────────────────
  Widget _buildThresholdBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2A3A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          const Icon(Icons.straighten, color: Colors.white38, size: 18),
          const SizedBox(width: 10),
          const Text('ระยะแจ้งเตือน: น้อยกว่า',
              style: TextStyle(color: Colors.white54, fontSize: 13)),
          const Text(' 50 ซม.',
              style: TextStyle(
                  color: Color(0xFFFFD700),
                  fontSize: 13,
                  fontWeight: FontWeight.bold)),
          const Spacer(),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isDetected
                  ? const Color(0xFFFF4136)
                  : const Color(0xFF2ECC71),
              boxShadow: [
                BoxShadow(
                  color: (_isDetected
                          ? const Color(0xFFFF4136)
                          : const Color(0xFF2ECC71))
                      .withOpacity(0.6),
                  blurRadius: 6,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}