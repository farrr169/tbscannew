// lib/widgets/widgets.dart
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../utils/config.dart';

// ── Loading Overlay ────────────────────────────────────────────────────────
class LoadingOverlay extends StatelessWidget {
  final String message;
  const LoadingOverlay({super.key, this.message = 'Memproses...'});

  @override
  Widget build(BuildContext context) => Container(
    color: Colors.black54,
    child: Center(child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      decoration: BoxDecoration(color: Colors.white,
        borderRadius: BorderRadius.circular(20)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SpinKitPulse(color: AppTheme.primary, size: 60),
        const SizedBox(height: 16),
        Text(message, style: const TextStyle(
          fontFamily: 'Poppins', fontSize: 14, color: AppTheme.textDark),
          textAlign: TextAlign.center),
      ]),
    )),
  );
}

// ── Primary Button ─────────────────────────────────────────────────────────
class PrimaryButton extends StatelessWidget {
  final String     text;
  final VoidCallback? onPressed;
  final IconData?  icon;
  final bool       loading;
  final Color?     color;

  const PrimaryButton({
    super.key, required this.text, this.onPressed,
    this.icon, this.loading = false, this.color,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: loading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? AppTheme.primary,
        padding: const EdgeInsets.symmetric(vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      child: loading
          ? const SizedBox(height:20, width:20,
              child: CircularProgressIndicator(color:Colors.white, strokeWidth:2))
          : Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size:20), const SizedBox(width:8)],
              Text(text, style: const TextStyle(
                fontFamily:'Poppins', fontWeight:FontWeight.w600, fontSize:15)),
            ]),
    ),
  );
}

// ── Info Card ──────────────────────────────────────────────────────────────
class InfoCard extends StatelessWidget {
  final String    title;
  final String    value;
  final IconData  icon;
  final Color     color;
  final VoidCallback? onTap;

  const InfoCard({super.key, required this.title, required this.value,
    required this.icon, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: color.withOpacity(0.15),
          blurRadius: 10, offset: const Offset(0,4))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.12),
            shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 22)),
        const SizedBox(height: 12),
        Text(value, style: TextStyle(fontFamily:'Poppins',
          fontWeight:FontWeight.w700, fontSize:24, color:color)),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontFamily:'Poppins',
            fontSize:12, color:AppTheme.textGray))),
          if (onTap != null)
            Icon(Icons.arrow_forward_ios_rounded, size: 10, color: color),
        ]),
      ]),
    ),
  );
}

// ── Result Badge ───────────────────────────────────────────────────────────
class ResultBadge extends StatelessWidget {
  final bool isPositive;
  const ResultBadge({super.key, required this.isPositive});

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? AppTheme.danger : AppTheme.success;
    final label = isPositive ? 'TB POSITIF' : 'NORMAL';
    final icon  = isPositive ? Icons.warning_rounded : Icons.check_circle_rounded;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal:20, vertical:10),
      decoration: BoxDecoration(color:color, borderRadius:BorderRadius.circular(30)),
      child: Row(mainAxisSize:MainAxisSize.min, children: [
        Icon(icon, color:Colors.white, size:22),
        const SizedBox(width:8),
        Text(label, style: const TextStyle(fontFamily:'Poppins',
          fontWeight:FontWeight.w700, fontSize:16, color:Colors.white)),
      ]),
    );
  }
}

// ── Exam Tile ──────────────────────────────────────────────────────────────
class ExamTile extends StatelessWidget {
  final dynamic    exam;
  final VoidCallback onTap;
  const ExamTile({super.key, required this.exam, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final conf  = exam.confidence as double;
    // confidence >= 75% → TB POSITIF, < 75% → NORMAL (sesuai backend)
    final isPos = conf >= AppConstants.confidenceThreshold;
    final color   = isPos ? AppTheme.danger : AppTheme.success;
    final icon    = isPos
        ? Icons.warning_rounded
        : Icons.check_circle_outline_rounded;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal:16, vertical:6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal:16, vertical:8),
        leading: Container(width:48, height:48,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 26)),
        title: Text(exam.patientName, style: const TextStyle(
          fontFamily:'Poppins', fontWeight:FontWeight.w600, fontSize:14)),
        subtitle: Text(
          '${conf.toStringAsFixed(1)}% · ${isPos ? "TB POSITIF" : "NORMAL"}',
          style: TextStyle(fontFamily:'Poppins', fontSize:12,
            color: color, fontWeight:FontWeight.w500)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size:16,
          color:AppTheme.textGray),
        onTap: onTap,
      ),
    );
  }
}

// ── Empty State ────────────────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String   text;
  const EmptyState({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 56, color: AppTheme.divider),
      const SizedBox(height: 12),
      Text(text, textAlign: TextAlign.center, style: const TextStyle(
        fontFamily:'Poppins', color:AppTheme.textGray, fontSize:13)),
    ]),
  );
}
