import 'package:flutter/material.dart';
import '../utils/config.dart';

class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});

  static const _items = [
    {'icon': Icons.coronavirus_rounded, 'color': 0xFFC62828,
     'title': 'Apa itu Tuberkulosis (TB)?',
     'content': 'TB adalah penyakit infeksi bakteri (Mycobacterium tuberculosis) '
         'yang terutama menyerang paru-paru. Indonesia termasuk 8 negara beban TB '
         'tertinggi di dunia menurut WHO.'},
    {'icon': Icons.sick_rounded, 'color': 0xFFF57F17,
     'title': 'Gejala TB Paru',
     'content': '• Batuk berkelanjutan ≥ 2 minggu\n• Batuk berdarah atau berdahak\n'
         '• Nyeri dada saat bernapas\n• Demam & keringat malam\n'
         '• Penurunan berat badan drastis\n• Kelelahan berkepanjangan'},
    {'icon': Icons.vaccines_rounded, 'color': 0xFF2E7D32,
     'title': 'Pencegahan TB',
     'content': '• Vaksinasi BCG pada bayi baru lahir\n• Ventilasi ruangan yang baik\n'
         '• Memakai masker saat dekat penderita\n• Pengobatan penderita TB hingga tuntas\n'
         '• Pola hidup sehat: gizi cukup & olahraga'},
    {'icon': Icons.local_hospital_rounded, 'color': 0xFF1565C0,
     'title': 'Pengobatan TB',
     'content': 'TB dapat disembuhkan dengan terapi OAT selama minimal 6 bulan. '
         'Program DOTS (Directly Observed Treatment) digunakan secara global. '
         'Penting menyelesaikan terapi penuh untuk mencegah MDR-TB.'},
    {'icon': Icons.biotech_rounded, 'color': 0xFF00ACC1,
     'title': 'Tentang TBScan AI',
     'content': 'TBScan menggunakan MobileNetV2 yang dilatih pada dataset CXR TB '
         'untuk mendeteksi indikasi TB. Grad-CAM memberikan visualisasi area fokus '
         'sehingga hasil dapat diinterpretasi (Explainable AI).\n\nAkurasi: >90%.'},
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Informasi Tuberkulosis (TB)')),
    body: ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length,
      itemBuilder: (_, i) {
        final item  = _items[i];
        final color = Color(item['color'] as int);
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              leading: Container(width:44, height:44,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle),
                child: Icon(item['icon'] as IconData, color: color, size: 22)),
              title: Text(item['title'] as String, style: const TextStyle(
                fontFamily:'Poppins', fontWeight:FontWeight.w600, fontSize:14)),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16,0,16,16),
                  child: Text(item['content'] as String, style: const TextStyle(
                    fontFamily:'Poppins', fontSize:13, height:1.6,
                    color:AppTheme.textDark))),
              ],
            ),
          ),
        );
      },
    ),
  );
}
