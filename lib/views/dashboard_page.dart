import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'statistics_page.dart'; 
import 'login_page.dart'; 

class DashboardPage extends StatefulWidget {
  final String username;
  final String email;
  final int initialPetPoints; 

  const DashboardPage({
    super.key, 
    required this.username, 
    required this.email,
    this.initialPetPoints = 0, 
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  String gender = "Pria"; 
  String ageGroup = "Dewasa"; 
  String activityLevel = "Sedang"; 
  
  double waterDrunk = 0.0; 
  final TextEditingController _waterInputController = TextEditingController();
  
  late int petPoints;
  bool isTargetAchievedToday = false;
  bool isLoading = true; 
  
  DateTime selectedDate = DateTime.now();

  String _formatDate(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  @override
  void initState() {
    super.initState();
    petPoints = widget.initialPetPoints; 
    _fetchTodayProgress(); 
  }

  Future<void> _fetchTodayProgress() async {
    setState(() {
      isLoading = true;
    });
    try {
      String emailTersimpan = widget.email.isEmpty ? "kika1@gmail.com" : widget.email;
      final url = Uri.parse('http://localhost/hydropet_api/get_today_progress.php?email=$emailTersimpan&custom_date=${_formatDate(selectedDate)}');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          setState(() {
            waterDrunk = double.tryParse(data['data']['water_drunk'].toString()) ?? 0.0;
            
            if (data['data']['pet_points'] != null) {
              petPoints = int.tryParse(data['data']['pet_points'].toString()) ?? petPoints;
            }
            if (data['data']['gender'] != null) gender = data['data']['gender'];
            if (data['data']['age_group'] != null) ageGroup = data['data']['age_group'];
            if (data['data']['activity_level'] != null) activityLevel = data['data']['activity_level'];
            
            // Cek apakah data dari DB menunjukkan target sudah tercapai sebelumnya
            if (waterPercentage >= 1.0) {
              isTargetAchievedToday = true;
            } else {
              isTargetAchievedToday = false;
            }
            isLoading = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
    setState(() {
      isLoading = false;
      // Reset status jika data tanggal baru belum ada di DB
      waterDrunk = 0.0;
      isTargetAchievedToday = false;
    });
  }

  double get waterTarget {
    double base = 2000; 
    if (ageGroup == "Anak-anak") {
      base = 1500;
    } else {
      if (gender == "Pria") base = 2500;
    }
    if (activityLevel == "Sedang") {
      base += 300;
    } else if (activityLevel == "Berat") {
      base += 700;
    }
    return base;
  }

  double get waterPercentage {
    if (waterTarget == 0) return 0.0;
    double percentage = waterDrunk / waterTarget;
    return percentage > 1.0 ? 1.0 : percentage;
  }

  String get petAvatar {
    if (petPoints >= 45) return "🦅"; 
    if (petPoints >= 30) return "🐦"; 
    if (petPoints >= 20) return "🦃"; 
    if (petPoints >= 13) return "🦆"; 
    if (petPoints >= 8)  return "🐓"; 
    if (petPoints >= 4)  return "🐤"; 
    if (petPoints >= 2)  return "🐣"; 
    return "🥚"; 
  }

  String get petStageName {
    if (petPoints >= 45) return "Pet Legendary (MAX)";
    if (petPoints >= 30) return "Pet Fantastic";
    if (petPoints >= 20) return "Pet Spesial";
    if (petPoints >= 13) return "Pet Classic";
    if (petPoints >= 8)  return "Pet Regular";
    if (petPoints >= 4)  return "Anak Pet";
    if (petPoints >= 2)  return "Fase Menetas (Bayi Pet)";
    return "Fase Telur";
  }

  Future<void> _updateProgressToDatabase() async {
    try {
      final url = Uri.parse('http://localhost/hydropet_api/save_progress.php');
      String emailTersimpan = widget.email.isEmpty ? "kika1@gmail.com" : widget.email;
      await http.post(url, body: {
        'email': emailTersimpan, 
        'pet_points': petPoints.toString(), 
        'water_drunk': waterDrunk.toInt().toString(),
        'water_target': waterTarget.toInt().toString(),
        'gender': gender,
        'age_group': ageGroup,
        'activity_level': activityLevel,
        'custom_date': _formatDate(selectedDate), 
      });
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  void _showTargetAchievedDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.stars, color: Colors.amber, size: 30),
              SizedBox(width: 10),
              Text('Luar Biasa! 🎉'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Target hidrasi harianmu hari ini telah tercapai!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Text(
                  '+1 Poin Streak Didapatkan! 🌟',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange, fontSize: 14),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Oke', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
            ),
          ],
        );
      },
    );
  }

  void _addWaterManual() {
    double? inputAmount = double.tryParse(_waterInputController.text);
    if (inputAmount != null && inputAmount > 0) {
      setState(() {
        waterDrunk += inputAmount;
        _waterInputController.clear(); 
        
        // Logika evaluasi pencapaian target secara real-time
        if (waterPercentage >= 1.0) {
          // Jika sebelumnya target hari ini belum tercapai, namun sekarang tercapai:
          if (!isTargetAchievedToday) {
            isTargetAchievedToday = true;
            petPoints += 1; // Tambah poin streak secara otomatis
            
            // Tampilkan pop-up pencapaian poin
            _showTargetAchievedDialog();
          }
        } else {
          isTargetAchievedToday = false;
        }
      });
      _updateProgressToDatabase(); 
      FocusScope.of(context).unfocus(); 
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan angka mililiter (ml) yang valid!')),
      );
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      helpText: "PILIH TANGGAL",
    );
    
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
      _fetchTodayProgress(); 
    }
  }

  void _showEditProfileDialog() {
    String selectedGender = gender;
    String selectedAge = ageGroup;
    String selectedActivity = activityLevel;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.accessibility_new, color: Colors.blueAccent),
              SizedBox(width: 8),
              Text('Kalkulator Hidrasi'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedGender,
                  decoration: const InputDecoration(labelText: 'Gender'),
                  items: const [
                    DropdownMenuItem(value: "Pria", child: Text("Pria")),
                    DropdownMenuItem(value: "Wanita", child: Text("Wanita")),
                  ],
                  onChanged: (value) => setDialogState(() => selectedGender = value!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedAge,
                  decoration: const InputDecoration(labelText: 'Kategori Usia'),
                  items: const [
                    DropdownMenuItem(value: "Anak-anak", child: Text("Anak-anak / Remaja")),
                    DropdownMenuItem(value: "Dewasa", child: Text("Dewasa")),
                  ],
                  onChanged: (value) => setDialogState(() => selectedAge = value!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedActivity,
                  decoration: const InputDecoration(labelText: 'Aktivitas Fisik'),
                  items: const [
                    DropdownMenuItem(value: "Ringan", child: Text("Ringan (Jarang bergerak)")),
                    DropdownMenuItem(value: "Sedang", child: Text("Sedang (Olahraga ringan)")),
                    DropdownMenuItem(value: "Berat", child: Text("Berat (Pekerja keras/Atlet)")),
                  ],
                  onChanged: (value) => setDialogState(() => selectedActivity = value!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
              onPressed: () {
                setState(() {
                  gender = selectedGender;
                  ageGroup = selectedAge;
                  activityLevel = selectedActivity;
                });
                Navigator.pop(context);
                _updateProgressToDatabase(); 
              },
              child: const Text('Hitung Ulang', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FA),
      appBar: AppBar(
        title: Text('Halo, ${widget.username}! 👋', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.today, color: Colors.amber, size: 28),
            tooltip: 'Pilih Tanggal',
            onPressed: () => _selectDate(context),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart, color: Colors.blueAccent, size: 28),
            tooltip: 'Lihat Statistik Grafik',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => StatisticsPage(email: widget.email)),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.tune, color: Colors.blueAccent, size: 28),
            tooltip: 'Sesuaikan Parameter Tubuh',
            onPressed: _showEditProfileDialog, 
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent, size: 26),
            tooltip: 'Keluar Akun',
            onPressed: () {
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return const AppAlertDialogLogout();
                },
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: isLoading 
          ? const Center(child: CircularProgressIndicator()) 
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tampilan Poin Terkumpul di Bagian Atas
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.amber, Colors.orangeAccent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withAlpha(50),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        )
                      ]
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.emoji_events, color: Colors.white, size: 22),
                            SizedBox(width: 8),
                            Text(
                              "Poin Streak Terkumpul",
                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                            ),
                          ],
                        ),
                        Text(
                          "$petPoints Poin",
                          style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 18),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.amber.shade200, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Text(petAvatar, style: const TextStyle(fontSize: 50)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(petStageName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.brown)),
                              const SizedBox(height: 4),
                              Text('Total Streak Sukses: $petPoints Hari', style: const TextStyle(fontSize: 13, color: Colors.black54)),
                              const SizedBox(height: 6),
                              Text(
                                petPoints < 2 ? "Kumpulkan ${2 - petPoints} poin lagi untuk MENETAS! 🌱" :
                                petPoints < 4 ? "Kumpulkan ${4 - petPoints} poin lagi untuk jadi Anak Pet! 🐤" :
                                petPoints < 8 ? "Kumpulkan ${8 - petPoints} poin lagi untuk jadi Pet Regular! 🐓" :
                                petPoints < 13 ? "Kumpulkan ${13 - petPoints} poin lagi untuk jadi Pet Classic! 🦆" :
                                petPoints < 20 ? "Kumpulkan ${20 - petPoints} poin lagi untuk jadi Pet Spesial! 🦃" :
                                petPoints < 30 ? "Kumpulkan ${30 - petPoints} poin lagi untuk jadi Pet Fantastic! 🐦" :
                                petPoints < 45 ? "Kumpulkan ${45 - petPoints} poin lagi untuk jadi PET LEGENDARY! 🦅" :
                                "Selamat! Pet kamu sudah mencapai kasta tertinggi Legendary! 🔥",
                                style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.black38),
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Text('Konsumsi Air Kamu Hari Ini', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1C1E))),
                  const SizedBox(height: 16),
                  
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      children: [
                        Text('Profil Hidrasi: $gender ($ageGroup) - Aktivitas: $activityLevel', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        const SizedBox(height: 20),
                        
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 160,
                              height: 160,
                              child: CircularProgressIndicator(
                                value: waterPercentage,
                                strokeWidth: 16,
                                backgroundColor: Colors.blue.shade50,
                                valueColor: AlwaysStoppedAnimation<Color>(waterPercentage >= 1.0 ? Colors.greenAccent.shade700 : Colors.blueAccent),
                              ),
                            ),
                            Column(
                              children: [
                                Text('${(waterPercentage * 100).toInt()}%', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Color(0xFF1A1C1E))),
                                Text(waterPercentage >= 1.0 ? 'Target Terpenuhi!' : 'Tubuh Terhidrasi', style: TextStyle(color: waterPercentage >= 1.0 ? Colors.green : Colors.grey, fontSize: 12, fontWeight: waterPercentage >= 1.0 ? FontWeight.bold : FontWeight.normal)),
                              ],
                            )
                          ],
                        ),
                        const SizedBox(height: 28),
                        
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildInfoDetail('Kamu Minum', '${waterDrunk.toInt()} ml', Icons.local_drink, Colors.blue),
                            _buildInfoDetail('Target Harian', '${waterTarget.toInt()} ml', Icons.flag, Colors.orange),
                          ],
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  const Text('Catat Manual Air Minum', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1C1E))),
                  const SizedBox(height: 12),
                  
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _waterInputController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white,
                            hintText: 'Contoh: 330, 600',
                            suffixText: 'ml',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 1,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            backgroundColor: Colors.blueAccent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          onPressed: _addWaterManual,
                          child: const Text('Tambah', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoDetail(String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withAlpha(26), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A1C1E))),
          ],
        )
      ],
    );
  }

  @override
  void dispose() {
    _waterInputController.dispose();
    super.dispose();
  }
}

class AppAlertDialogLogout extends StatelessWidget {
  const AppAlertDialogLogout({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Keluar Aplikasi'),
      content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(context); 
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const LoginPage()),
              (route) => false,
            );
          },
          child: const Text('Keluar', style: TextStyle(color: Colors.red)),
        ),
      ],
    );
  }
}