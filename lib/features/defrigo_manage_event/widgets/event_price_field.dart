import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class EventPriceField extends StatelessWidget {
  const EventPriceField({
    super.key,
    required this.controller,
  });

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Biaya Bergabung',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: 'Contoh: 15000',
            prefixText: 'Rp ',
            prefixIcon: const Icon(
              Icons.payments_outlined,
              color: AppColors.primary,
            ),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
          validator: (value) {
            final price = double.tryParse(value ?? '');

            if (price == null) {
              return 'Masukkan biaya yang valid.';
            }

            if (price < 0) {
              return 'Biaya harus diatas 0.';
            }

            return null;
          },
        ),
        const SizedBox(height: 5),
        const Text(
          'Masukkan 0 jika kegiatan tidak dipungut biaya.',
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}