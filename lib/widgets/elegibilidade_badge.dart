import 'package:flutter/material.dart';

import '../models/inscricao_prouni.dart';

class ElegibilidadeBadge extends StatelessWidget {
  const ElegibilidadeBadge({super.key, required this.inscricao});

  final InscricaoProuni inscricao;

  @override
  Widget build(BuildContext context) {
    final texto = inscricao.elegibilidadeBolsa;
    final Color bgColor;
    final Color fgColor;
    final Color borderColor;
    final IconData icon;

    if (inscricao.rendaFamiliar <= InscricaoProuni.limiteBolsaIntegral) {
      bgColor = const Color(0xFFECFDF5);
      fgColor = const Color(0xFF065F46);
      borderColor = const Color(0xFFA7F3D0);
      icon = Icons.check_circle_outline;
    } else if (inscricao.rendaFamiliar <= InscricaoProuni.limiteBolsaParcial) {
      bgColor = const Color(0xFFEFF6FF);
      fgColor = const Color(0xFF1E40AF);
      borderColor = const Color(0xFFBFDBFE);
      icon = Icons.info_outline;
    } else {
      bgColor = const Color(0xFFFEF2F2);
      fgColor = const Color(0xFF991B1B);
      borderColor = const Color(0xFFFECACA);
      icon = Icons.warning_amber_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fgColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              texto,
              style: TextStyle(
                color: fgColor,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String formatarMoedaBr(double valor) {
  final fixo = valor.toStringAsFixed(2).replaceAll('.', ',');
  return 'R\$ $fixo';
}

String formatarDataBr(DateTime data) {
  final local = data.toLocal();
  final d = local.day.toString().padLeft(2, '0');
  final m = local.month.toString().padLeft(2, '0');
  final y = local.year.toString();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '$d/$m/$y $hh:$mm';
}
