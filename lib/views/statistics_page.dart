import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class StatisticsPage extends StatefulWidget {
  final String email;

  const StatisticsPage({super.key, required this.email});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  List<dynamic> chartData = [];
  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    fetchStatistics();
  }

  Future<void> fetchStatistics() async {
    try {
      // Sesuaikan URL dengan IP lokal atau domain XAMPP kamu
      final url = Uri.parse('http://localhost/hydropet_api/get_statistics.php?email=${widget.email}');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          setState(() {
            chartData = data['data'];
            isLoading = false;
          });
        } else {
          setState(() {
            errorMessage = data['message'];
            isLoading = false;
          });
        }
      } else {
        setState(() {
          errorMessage = 'Gagal memuat data dari server';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Terjadi kesalahan jaringan: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FA),
      appBar: AppBar(
        title: const Text('Statistik Hidrasi', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage.isNotEmpty
              ? Center(child: Text(errorMessage, style: const TextStyle(color: Colors.red)))
              : chartData.isEmpty
                  ? const Center(child: Text('Belum ada data statistik minum.'))
                  : Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Riwayat Minum 7 Hari Terakhir',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1C1E)),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Grafik di bawah menunjukkan perbandingan air yang diminum (biru) vs target harian (abu-abu).',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          const SizedBox(height: 30),
                          
                          // GRAFIK BATANG (BAR CHART)
                          Expanded(
                            child: BarChart(
                              BarChartData(
                                alignment: BarChartAlignment.spaceAround,
                                maxY: _getMaxYValue(),
                                barTouchData: BarTouchData(enabled: true),
                                titlesData: FlTitlesData(
                                  show: true,
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (value, meta) {
                                        int index = value.toInt();
                                        if (index >= 0 && index < chartData.length) {
                                          // Format tanggal ambil 5 karakter terakhir (contoh: 07-14)
                                          String rawDate = chartData[index]['date'];
                                          String formattedDate = rawDate.substring(5); 
                                          return Padding(
                                            padding: const EdgeInsets.only(top: 8.0),
                                            child: Text(formattedDate, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                          );
                                        }
                                        return const Text('');
                                      },
                                    ),
                                  ),
                                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                ),
                                borderData: FlBorderData(show: false),
                                barGroups: List.generate(chartData.length, (index) {
                                  double drunk = double.parse(chartData[index]['water_drunk'].toString());
                                  double target = double.parse(chartData[index]['water_target'].toString());
                                  return BarChartGroupData(
                                    x: index,
                                    barRods: [
                                      BarChartRodData(
                                        toY: drunk,
                                        color: Colors.blueAccent,
                                        width: 14,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      BarChartRodData(
                                        toY: target,
                                        color: Colors.grey.shade300,
                                        width: 14,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          
                          // KETERANGAN WARNA GRAFIK
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(width: 12, height: 12, color: Colors.blueAccent),
                              const SizedBox(width: 4),
                              const Text('Diminum (ml)', style: TextStyle(fontSize: 12)),
                              const SizedBox(width: 20),
                              Container(width: 12, height: 12, color: Colors.grey.shade300),
                              const SizedBox(width: 4),
                              const Text('Target Harian (ml)', style: TextStyle(fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    ),
    );
  }

  // Mencari nilai tertinggi agar tinggi grafik proporsional
  double _getMaxYValue() {
    double max = 3000;
    for (var log in chartData) {
      double drunk = double.parse(log['water_drunk'].toString());
      double target = double.parse(log['water_target'].toString());
      if (drunk > max) max = drunk;
      if (target > max) max = target;
    }
    return max + 500;
  }
}