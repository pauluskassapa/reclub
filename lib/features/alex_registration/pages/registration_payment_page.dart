import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../widgets/registration_section_card.dart';

enum _PaymentMethod { bankTransfer, qris, goPay }

class RegistrationPaymentPage extends StatefulWidget {
  const RegistrationPaymentPage({
    super.key,
    required this.activityName,
    required this.fee,
    required this.schedule,
    required this.location,
  });

  final String activityName;
  final int fee;
  final String schedule;
  final String location;

  @override
  State<RegistrationPaymentPage> createState() =>
      _RegistrationPaymentPageState();
}

class _RegistrationPaymentPageState extends State<RegistrationPaymentPage> {
  _PaymentMethod? _selectedMethod;

  String _formatRupiah(int value) {
    final digits = value.toString();
    final formatted = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) formatted.write('.');
      formatted.write(digits[i]);
    }
    return 'Rp${formatted.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back, color: AppColors.text),
        ),
        title: const Text(
          'Pembayaran',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total pembayaran',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatRupiah(widget.fee),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  widget.activityName,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.95),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          RegistrationSectionCard(
            title: 'Detail kegiatan',
            child: Column(
              children: [
                _PaymentDetailRow(label: 'Jadwal', value: widget.schedule),
                _PaymentDetailRow(label: 'Lokasi', value: widget.location),
                const _PaymentDetailRow(
                  label: 'Tipe',
                  value: 'Fun match untuk umum',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          RegistrationSectionCard(
            title: 'Pilih metode pembayaran',
            child: Column(
              children: [
                _PaymentMethodTile(
                  method: _PaymentMethod.bankTransfer,
                  selectedMethod: _selectedMethod,
                  icon: Icons.account_balance_outlined,
                  title: 'Transfer bank',
                  subtitle: 'Transfer melalui rekening bank',
                  onTap: () => _selectMethod(_PaymentMethod.bankTransfer),
                ),
                const SizedBox(height: 10),
                _PaymentMethodTile(
                  method: _PaymentMethod.qris,
                  selectedMethod: _selectedMethod,
                  icon: Icons.qr_code_2,
                  title: 'QRIS',
                  subtitle: 'Pindai kode QR untuk membayar',
                  onTap: () => _selectMethod(_PaymentMethod.qris),
                ),
                const SizedBox(height: 10),
                _PaymentMethodTile(
                  method: _PaymentMethod.goPay,
                  selectedMethod: _selectedMethod,
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'GoPay',
                  subtitle: 'Pembayaran melalui GoPay',
                  onTap: () => _selectMethod(_PaymentMethod.goPay),
                ),
              ],
            ),
          ),
          if (_selectedMethod != null) ...[
            const SizedBox(height: 12),
            _buildMethodInstructions(_selectedMethod!),
          ],
          const SizedBox(height: 12),
          RegistrationSectionCard(
            title: 'Simulasi pembayaran',
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Payment gateway belum terhubung dan tidak ada transaksi sungguhan.',
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _selectedMethod == null
                  ? null
                  : () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                _selectedMethod == null
                    ? 'Pilih metode pembayaran'
                    : 'Simulasikan pembayaran selesai',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.mutedText.withValues(
                  alpha: 0.25,
                ),
                disabledForegroundColor: AppColors.mutedText,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _selectMethod(_PaymentMethod method) {
    setState(() => _selectedMethod = method);
  }

  Widget _buildMethodInstructions(_PaymentMethod method) {
    return switch (method) {
      _PaymentMethod.bankTransfer => RegistrationSectionCard(
        title: 'Instruksi transfer',
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nomor tujuan',
              style: TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
            SizedBox(height: 4),
            Text(
              '69120621690',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      _PaymentMethod.qris => RegistrationSectionCard(
        title: 'Pembayaran QRIS',
        child: Column(
          children: [
            const _DemoQrCode(),
            const SizedBox(height: 10),
            const Text(
              'Kode QR ini belum dapat dipindai untuk pembayaran.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
          ],
        ),
      ),
      _PaymentMethod.goPay => RegistrationSectionCard(
        title: 'GoPay',
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pembayaran akan dialihkan ke aplikasi GoPay.',
              style: TextStyle(color: AppColors.text, fontSize: 13),
            ),
          ],
        ),
      ),
    };
  }
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({
    required this.method,
    required this.selectedMethod,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final _PaymentMethod method;
  final _PaymentMethod? selectedMethod;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isSelected = method == selectedMethod;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.06)
                : AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 1.4,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: isSelected ? AppColors.primary : AppColors.mutedText,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoQrCode extends StatelessWidget {
  const _DemoQrCode();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 204,
      height: 204,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4E7EC)),
      ),
      child: CustomPaint(
        painter: _DemoQrPainter(),
      ),
    );
  }
}

class _DemoQrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const count = 25;
    final cellWidth = size.width / count;
    final cellHeight = size.height / count;
    final paint = Paint()..color = AppColors.text;

    for (var row = 0; row < count; row++) {
      for (var column = 0; column < count; column++) {
        if (_isFinderCell(row, column)) continue;
        final isDark = ((row * 13 + column * 7 + row * column) % 11) < 5;
        if (!isDark) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            column * cellWidth,
            row * cellHeight,
            cellWidth,
            cellHeight,
          ).deflate(0.6),
          paint,
        );
      }
    }

    _drawFinder(canvas, paint, cellWidth, cellHeight, 0, 0);
    _drawFinder(canvas, paint, cellWidth, cellHeight, 0, count - 7);
    _drawFinder(canvas, paint, cellWidth, cellHeight, count - 7, 0);
  }

  bool _isFinderCell(int row, int column) {
    final topLeft = row < 7 && column < 7;
    final topRight = row < 7 && column >= 18;
    final bottomLeft = row >= 18 && column < 7;
    return topLeft || topRight || bottomLeft;
  }

  void _drawFinder(
    Canvas canvas,
    Paint paint,
    double cellWidth,
    double cellHeight,
    int row,
    int column,
  ) {
    for (var y = 0; y < 7; y++) {
      for (var x = 0; x < 7; x++) {
        final isBorder = y == 0 || y == 6 || x == 0 || x == 6;
        final isCenter = y >= 2 && y <= 4 && x >= 2 && x <= 4;
        if (!isBorder && !isCenter) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            (column + x) * cellWidth,
            (row + y) * cellHeight,
            cellWidth,
            cellHeight,
          ).deflate(0.6),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PaymentDetailRow extends StatelessWidget {
  const _PaymentDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
