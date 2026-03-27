import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

// Thay 192.168.1.X bằng IP thực tế của máy tính chạy backend Python
//const String apiUrl = 'http://127.0.0.1:8000/api';
const String apiUrl = 'http://10.0.2.2:8000/api';

// Biến toàn cục lưu Token sau khi đăng nhập thành công
String? authToken;

void main() {
  runApp(const MediDripApp());
}

class MediDripApp extends StatelessWidget {
  const MediDripApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediDrip',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF009688)),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const SplashPage(),
    );
  }
}

// ==========================================
// MÀN HÌNH CHỜ (SPLASH PAGE)
// ==========================================
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.teal.shade50, Colors.white]),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.health_and_safety, size: 80, color: Colors.teal.shade600),
                const SizedBox(height: 20),
                Text('Hệ thống\ngiám sát dịch truyền', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: Colors.teal.shade800, height: 1.2), textAlign: TextAlign.center),
                const SizedBox(height: 40),
                const CircularProgressIndicator(color: Colors.teal),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// PAGE 1: MÀN HÌNH ĐĂNG NHẬP
// ==========================================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _hasError = false;

  Future<void> _login() async {
    String id = _idController.text.trim().toUpperCase();
    String password = _passwordController.text.trim();

    try {
      final response = await http.post(
        Uri.parse('$apiUrl/auth/login'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "user_id": id,
          "password": password
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() => _hasError = false);

        // Lưu token để dùng cho các API sau
        authToken = data['data']['access_token'];

        // --- SỬA CHỖ NÀY: Lấy tên thật từ API trả về ---
        // Thay vì: String nurseName = "Điều dưỡng";
        // Hãy dùng dòng dưới đây:
        String nurseName = data['data']['user']['full_name'] ?? "Điều dưỡng";

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) => MachineManagementPage(
                    nurseName: nurseName, empId: id)),
          );
        }
      } else {
        // Đăng nhập thất bại (sai pass/ID)
        setState(() => _hasError = true);
        _passwordController.clear();
      }
    } catch (e) {
      debugPrint("Lỗi kết nối Server: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể kết nối đến máy chủ!')),
      );
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(radius: 40, backgroundColor: Colors.teal.shade100, child: Icon(Icons.local_hospital, size: 40, color: Colors.teal.shade800)),
              const SizedBox(height: 24),
              const Text('ĐĂNG NHẬP', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              const SizedBox(height: 32),
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      TextField(
                        controller: _idController,
                        decoration: InputDecoration(labelText: 'Mã số nhân viên y tế', prefixIcon: const Icon(Icons.badge), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _passwordController,
                        decoration: InputDecoration(labelText: 'Mật khẩu', prefixIcon: const Icon(Icons.lock), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                        obscureText: true,
                      ),
                      const SizedBox(height: 16),
                      if (_hasError)
                        const Padding(padding: EdgeInsets.only(bottom: 12.0), child: Text('không tìm thấy', style: TextStyle(color: Colors.red, fontSize: 16, fontWeight: FontWeight.bold))),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity, height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          onPressed: _login,
                          child: const Text('Xác nhận', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// CẤU TRÚC DỮ LIỆU MÁY TRUYỀN DỊCH
// ==========================================
class MachineData {
  final String id;
  final int battery;
  final bool isOnline;
  String? patientRecordId;
  double? remainingVolume;
  double? flowRate;

  MachineData({
    required this.id,
    required this.battery,
    required this.isOnline,
    this.patientRecordId,
    this.remainingVolume,
    this.flowRate,
  });

  // Chuyển từ JSON (do API trả về) sang Object Dart
  factory MachineData.fromJson(Map<String, dynamic> json) {
    return MachineData(
      // Sửa json['device_id'] thành json['id']
      id: json['id']?.toString() ?? 'Unknown',

      battery: int.tryParse(json['battery']?.toString() ?? '0') ?? 0,

      // Xử lý status 'ONLINE' / 'OFFLINE' từ MySQL thành true/false
      isOnline: json['status'] == 'ONLINE',

      patientRecordId: json['patientRecordId'],
      remainingVolume: double.tryParse(json['remainingVolume']?.toString() ?? '0') ?? 0.0,
      flowRate: double.tryParse(json['flowRate']?.toString() ?? '0') ?? 0.0,
    );
  }

  // Đóng gói Object Dart thành JSON để gửi lên API
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'battery': battery,
      'isOnline': isOnline ? 1 : 0,
      'patientRecordId': patientRecordId,
      'remainingVolume': remainingVolume,
      'flowRate': flowRate,
    };
  }
}

// ==========================================
// PAGE 2: QUẢN LÝ THIẾT BỊ
// ==========================================
class MachineManagementPage extends StatefulWidget {
  final String nurseName;
  final String empId;
  const MachineManagementPage({super.key, required this.nurseName, required this.empId});

  @override
  State<MachineManagementPage> createState() => _MachineManagementPageState();
}

class _MachineManagementPageState extends State<MachineManagementPage> {
  List<MachineData> _machines = [];
  Timer? _pollingTimer;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMachines();
    // Tạo bộ đếm gọi API liên tục mỗi 3 giây để cập nhật dữ liệu mới nhất
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _fetchMachines();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel(); // Tắt bộ đếm khi thoát khỏi màn hình
    super.dispose();
  }

  // HÀM GỌI API: Lấy danh sách máy
  Future<void> _fetchMachines() async {
    // Tránh gọi API nếu chưa có token
    if (authToken == null) return;

    try {
      final response = await http.get(
        // Gọi API lấy danh sách máy đang truyền (như trong Postman)
        Uri.parse('$apiUrl/sessions?status=IN_PROGRESS'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $authToken" // Đính kèm Token
        },
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        List<dynamic> jsonList = jsonResponse['data']; // Lấy mảng 'data'

        if (mounted) {
          setState(() {
            _machines = jsonList.map((data) => MachineData.fromJson(data)).toList();
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint("Lỗi API lấy danh sách: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAddMachineDialog() {
    TextEditingController machineIdController = TextEditingController();
    bool hasAddError = false;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
            builder: (context, setPopupState) {
              return AlertDialog(
                title: const Text('Thêm máy giám sát', style: TextStyle(fontWeight: FontWeight.bold)),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: machineIdController, decoration: const InputDecoration(labelText: 'Nhập ID máy (M01, M02)', border: OutlineInputBorder())),
                    if (hasAddError) const Padding(padding: EdgeInsets.only(top: 8.0), child: Text('ID không hợp lệ', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
                  ],
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy', style: TextStyle(color: Colors.grey))),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                    onPressed: () async {
                      String id = machineIdController.text.trim().toUpperCase();
                      if (id == 'M01' || id == 'M02' || id == 'M03') {
                        // HÀM GỌI API: Thêm máy mới
                        // HÀM GỌI API: Thêm máy mới vào máy chủ Python
                        try {
                          await http.post(
                            Uri.parse('$apiUrl/devices'), // <-- Đổi đuôi .php thành /devices
                            headers: {
                              "Content-Type": "application/json",
                              "Authorization": "Bearer $authToken" // <-- Bắt buộc phải nhét Token vào để server cho phép
                            },
                            body: json.encode({
                              'id': id,
                              'battery': id == 'M01' ? 85 : 15,
                              'isOnline': id == 'M01' ? 1 : 0,
                            }),
                          );
                          _fetchMachines(); // Gọi lại hàm lấy danh sách để cập nhật UI
                        } catch (e) {
                          debugPrint("Lỗi API thêm máy: $e");
                        }
                        if (mounted) Navigator.pop(context);
                      } else {
                        setPopupState(() => hasAddError = true);
                        machineIdController.clear();
                      }
                    },
                    child: const Text('Xác nhận'),
                  ),
                ],
              );
            }
        );
      },
    );
  }

  void _showDeleteConfirmation(MachineData machine) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Xóa máy', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('Xóa máy ${machine.id} khỏi danh sách quản lý?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy bỏ', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () async {
                // HÀM GỌI API: Xóa máy
                // HÀM GỌI API: Xóa máy (Đã sửa lại đường dẫn và thêm Token)
                try {
                  await http.post(
                    Uri.parse('$apiUrl/devices/delete'), // <--- SỬA ĐUÔI .PHP THÀNH ĐƯỜNG DẪN NÀY
                    headers: {
                      "Content-Type": "application/json",
                      "Authorization": "Bearer $authToken" // <--- BẮT BUỘC PHẢI CÓ DÒNG NÀY ĐỂ PYTHON CHO PHÉP XÓA
                    },
                    body: json.encode({'id': machine.id.trim()}),
                  );
                  _fetchMachines(); // Gọi lại hàm này để App tự động cập nhật UI (làm biến mất cái máy vừa xóa)
                } catch (e) {
                  debugPrint("Lỗi API xóa máy: $e");
                }
                if (mounted) Navigator.pop(context);
              },
              child: const Text('Đồng ý'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _navigateToMachineDetail(MachineData machine) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => MachineDetailPage(machine: machine)),
    );
    _fetchMachines(); // Refresh lại danh sách sau khi từ màn hình chi tiết trở về
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade200,
      appBar: AppBar(
        toolbarHeight: 80, backgroundColor: Colors.teal, foregroundColor: Colors.white,
        title: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ProfilePage(nurseName: widget.nurseName, empId: widget.empId))),
          child: Row(
            children: [
              const CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.person, color: Colors.teal)),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Xin chào,', style: TextStyle(fontSize: 14)),
                  Text(widget.nurseName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.add_circle_outline, size: 36), onPressed: _showAddMachineDialog),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : _machines.isEmpty
          ? const Center(child: Text('Chưa có máy nào.\nHãy nhấn nút + để thêm máy.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.grey)))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _machines.length,
        itemBuilder: (context, index) {
          final machine = _machines[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: machine.isOnline ? () => _navigateToMachineDetail(machine) : null,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text('ID: ${machine.id}', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.teal.shade800)),
                              const SizedBox(width: 12),
                              if (machine.patientRecordId != null && machine.patientRecordId!.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: Colors.blue.shade100, borderRadius: BorderRadius.circular(8)),
                                  child: Text('Đang truyền', style: TextStyle(color: Colors.blue.shade800, fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Container(
                                width: 14, height: 14,
                                decoration: BoxDecoration(
                                    color: machine.isOnline ? Colors.green : Colors.red,
                                    shape: BoxShape.circle,
                                    boxShadow: [BoxShadow(color: (machine.isOnline ? Colors.green : Colors.red).withOpacity(0.4), blurRadius: 4, spreadRadius: 1)]
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(machine.isOnline ? 'Đang hoạt động' : 'Mất kết nối', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: machine.isOnline ? Colors.green.shade700 : Colors.red.shade700)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SizedBox(width: 32, height: 32, child: IconButton(padding: EdgeInsets.zero, icon: const Icon(Icons.close, color: Colors.red, size: 28), onPressed: () => _showDeleteConfirmation(machine))),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(machine.battery > 20 ? Icons.battery_charging_full : Icons.battery_alert, color: machine.battery > 20 ? Colors.teal : Colors.red, size: 22),
                            const SizedBox(width: 4),
                            Text('${machine.battery}%', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ==========================================
// PAGE 3: THÔNG TIN CÁ NHÂN & ĐĂNG XUẤT
// ==========================================
class ProfilePage extends StatelessWidget {
  final String nurseName;
  final String empId;
  const ProfilePage({super.key, required this.nurseName, required this.empId});

  void _showLogoutPopup(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Đăng xuất', style: TextStyle(fontWeight: FontWeight.bold)),
          content: const Text('Bạn có chắc chắn muốn đăng xuất?\nMọi máy đang quản lý sẽ bị xóa khỏi phiên làm việc.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy bỏ', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginPage()), (route) => false);
              },
              child: const Text('Xác nhận'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hồ sơ nhân viên'), backgroundColor: Colors.teal, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const CircleAvatar(radius: 50, backgroundColor: Colors.teal, child: Icon(Icons.person, size: 50, color: Colors.white)),
            const SizedBox(height: 24),
            ListTile(leading: const Icon(Icons.badge, color: Colors.teal), title: const Text('Mã số nhân viên'), subtitle: Text(empId, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black))),
            const Divider(),
            ListTile(leading: const Icon(Icons.account_circle, color: Colors.teal), title: const Text('Họ và tên'), subtitle: Text(nurseName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black))),
            const Divider(),
            const ListTile(leading: Icon(Icons.work, color: Colors.teal), title: Text('Chức vụ'), subtitle: Text('Điều dưỡng viên', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black))),
            const Spacer(),
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600, foregroundColor: Colors.white),
                icon: const Icon(Icons.logout), label: const Text('Đăng xuất', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                onPressed: () => _showLogoutPopup(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// PAGE 4: CHI TIẾT MÁY / BỆNH NHÂN
// ==========================================
class MachineDetailPage extends StatefulWidget {
  final MachineData machine;
  const MachineDetailPage({super.key, required this.machine});

  @override
  State<MachineDetailPage> createState() => _MachineDetailPageState();
}

class _MachineDetailPageState extends State<MachineDetailPage> {
  final TextEditingController _patientIdController = TextEditingController();

  // Gọi API cập nhật mã bệnh nhân cho thiết bị này
  Future<void> _updatePatientRecord(String? patientId) async {
    try {
      await http.post(
        Uri.parse('$apiUrl/update_patient.php'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          'id': widget.machine.id,
          'patientRecordId': patientId,
        }),
      );
      setState(() {
        widget.machine.patientRecordId = patientId;
      });
    } catch (e) {
      debugPrint("Lỗi API cập nhật mã BN: $e");
    }
  }

  void _showActionPopup(BuildContext context, String title, String actionType) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          content: Text(
              actionType == 'delete'
                  ? 'Xác nhận xóa mã hồ sơ bệnh nhân khỏi máy này?'
                  : 'Xác nhận đã hoàn thành truyền dịch? Hồ sơ bệnh nhân sẽ được reset để chuẩn bị cho bệnh nhân mới.'
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy bỏ', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: actionType == 'delete' ? Colors.red : Colors.teal, foregroundColor: Colors.white),
              onPressed: () async {
                Navigator.pop(dialogContext);

                if (actionType == 'complete' || actionType == 'delete') {
                  // Gửi giá trị rỗng hoặc null lên API để xóa hồ sơ khỏi máy
                  await _updatePatientRecord(null);
                }

                if(mounted) Navigator.pop(context, 'complete');
              },
              child: const Text('Đồng ý'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInputPatientRecord() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.assignment_ind, size: 80, color: Colors.teal.shade300),
                const SizedBox(height: 24),
                const Text('Nhập hồ sơ bệnh án', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Máy đang trống, vui lòng gán mã bệnh nhân để bắt đầu theo dõi.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 16)),
                const SizedBox(height: 32),
                TextField(
                  controller: _patientIdController,
                  decoration: InputDecoration(
                    labelText: 'Mã hồ sơ (VD: HS001)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.qr_code),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity, height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () async {
                      if (_patientIdController.text.trim().isNotEmpty) {
                        String pId = _patientIdController.text.trim().toUpperCase();
                        await _updatePatientRecord(pId);
                      }
                    },
                    child: const Text('Xác nhận & Bắt đầu', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPatientDetails() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  const Text('Bệnh nhân: Nguyễn Văn B', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Mã hồ sơ: ${widget.machine.patientRecordId}', style: const TextStyle(fontSize: 18, color: Colors.teal, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('Phòng: 104 - Giường: 02', style: TextStyle(fontSize: 18, color: Colors.grey)),
                  const Divider(height: 40, thickness: 1),
                  _buildInfoRow(Icons.water_drop, 'Lượng dịch còn lại', '${widget.machine.remainingVolume ?? 250} ml', Colors.blue),
                  const SizedBox(height: 16),
                  _buildInfoRow(Icons.speed, 'Tốc độ truyền', '${widget.machine.flowRate ?? 50} ml/h', Colors.orange),
                  const SizedBox(height: 16),
                  _buildInfoRow(Icons.timer, 'Thời gian ước tính', '05:00:00', Colors.purple),
                ],
              ),
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade100, foregroundColor: Colors.red.shade800, padding: const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: () => _showActionPopup(context, 'Xóa máy', 'delete'),
                  child: const Text('Xóa', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: () => _showActionPopup(context, 'Hoàn thành', 'complete'),
                  child: const Text('Hoàn thành', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 16),
        Text(label, style: const TextStyle(fontSize: 16, color: Colors.black54)),
        const Spacer(),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text('Chi tiết máy: ${widget.machine.id}'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: widget.machine.patientRecordId == null || widget.machine.patientRecordId!.isEmpty
          ? _buildInputPatientRecord()
          : _buildPatientDetails(),
    );
  }
}