import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../models/models.dart';
import '../utils/config.dart';
import '../widgets/widgets.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  bool   _showSearch = false;

  final String? _userId =
      Supabase.instance.client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    // Buka tab tertentu jika dikirim via route arguments (0=Semua, 1=TB Positif, 2=Normal)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is int && args >= 0 && args < 3) {
        _tabCtrl.animateTo(args);
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _showSearch = !_showSearch;
      if (!_showSearch) {
        _searchCtrl.clear();
        _searchQuery = '';
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: _showSearch
          ? TextField(
              controller: _searchCtrl,
              autofocus: true,
              style: const TextStyle(
                color: Colors.white, fontFamily: 'Poppins'),
              decoration: const InputDecoration(
                hintText: 'Cari nama pasien...',
                hintStyle: TextStyle(color: Colors.white60),
                border: InputBorder.none,
                filled: false,
              ),
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
            )
          : const Text('Riwayat Pemeriksaan'),
      actions: [
        IconButton(
          icon: Icon(_showSearch ? Icons.close : Icons.search_rounded),
          onPressed: _toggleSearch,
          tooltip: _showSearch ? 'Tutup' : 'Cari',
        ),
      ],
      bottom: TabBar(
        controller: _tabCtrl,
        indicatorColor: Colors.white,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white60,
        tabs: const [
          Tab(text: 'Semua'),
          Tab(text: 'TB Positif'),
          Tab(text: 'Normal'),
        ],
      ),
    ),
    body: _userId == null
        ? const Center(child: Text('Tidak terautentikasi',
            style: TextStyle(fontFamily: 'Poppins')))
        : TabBarView(
            controller: _tabCtrl,
            children: [
              _ExamList(userId: _userId!, filter: null,       searchQuery: _searchQuery),
              _ExamList(userId: _userId!, filter: 'TB POSITIF', searchQuery: _searchQuery),
              _ExamList(userId: _userId!, filter: 'NORMAL',   searchQuery: _searchQuery),
            ],
          ),
  );
}


class _ExamList extends StatelessWidget {
  final String  userId;
  final String? filter;
  final String  searchQuery;
  const _ExamList({
    required this.userId,
    this.filter,
    required this.searchQuery,
  });

  @override
  Widget build(BuildContext context) {
    final svc = SupabaseService();
    return StreamBuilder<List<ExaminationModel>>(
      stream: svc.getExaminationsStream(userId: userId),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}',
            style: const TextStyle(
              fontFamily: 'Poppins', color: AppTheme.danger)));
        }

        var all = snap.data ?? [];

        // Filter tab: confidence >= 75% → TB POSITIF, < 75% → NORMAL
        if (filter == 'TB POSITIF') {
          all = all.where((e) =>
            e.confidence >= AppConstants.confidenceThreshold).toList();
        } else if (filter == 'NORMAL') {
          all = all.where((e) =>
            e.confidence < AppConstants.confidenceThreshold).toList();
        }

        // Filter pencarian nama pasien
        if (searchQuery.isNotEmpty) {
          all = all.where((e) =>
            e.patientName.toLowerCase()
                .contains(searchQuery.toLowerCase())).toList();
        }

        if (all.isEmpty) {
          return Center(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                searchQuery.isNotEmpty
                    ? Icons.search_off_rounded
                    : Icons.history_toggle_off_rounded,
                size: 56, color: AppTheme.divider),
              const SizedBox(height: 12),
              Text(
                searchQuery.isNotEmpty
                    ? 'Tidak ada hasil untuk "$searchQuery"'
                    : 'Belum ada data ${filter ?? ''}',
                style: const TextStyle(
                  fontFamily: 'Poppins', color: AppTheme.textGray)),
            ],
          ));
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: all.length,
          itemBuilder: (_, i) => ExamTile(
            exam: all[i],
            onTap: () => Navigator.pushNamed(
                ctx, '/result', arguments: all[i])),
        );
      },
    );
  }
}
