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
    final IconData icon;

    if (inscricao.rendaFamiliar <= InscricaoProuni.limiteBolsaIntegral) {
      bgColor = Colors.green.shade50;
      fgColor = Colors.green.shade800;
      icon = Icons.verified;
    } else if (inscricao.rendaFamiliar <= InscricaoProuni.limiteBolsaParcial) {
      bgColor = Colors.blue.shade50;
      fgColor = Colors.blue.shade800;
      icon = Icons.check_circle_outline;
    } else {
      bgColor = Colors.red.shade50;
      fgColor = Colors.red.shade800;
      icon = Icons.info_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fgColor.withValues(alpha: 0.35)),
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
