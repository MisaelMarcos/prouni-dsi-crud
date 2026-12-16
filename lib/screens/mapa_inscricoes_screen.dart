import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/inscricao_prouni.dart';
import '../repositories/inscricao_repository.dart';
import '../repositories/storage_repository.dart';
import '../utils/coordenadas_uf.dart';
import '../widgets/elegibilidade_badge.dart';
import 'inscricao_detail_screen.dart';

class MapaInscricoesScreen extends StatefulWidget {
  const MapaInscricoesScreen({
    super.key,
    required this.repository,
    required this.storageRepository,
  });

  final InscricaoRepository repository;
  final StorageRepository storageRepository;

  @override
  State<MapaInscricoesScreen> createState() => _MapaInscricoesScreenState();
}

class _MapaInscricoesScreenState extends State<MapaInscricoesScreen> {
  static const LatLng _centroBrasil = LatLng(-14.2350, -51.9253);
  static const double _zoomInicial = 4.2;
  static const double _zoomMinimo = 3.0;
  static const double _zoomMaximo = 14.0;

  final MapController _mapController = MapController();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _alterarZoom(double delta) {
    final camera = _mapController.camera;
    final novoZoom = (camera.zoom + delta).clamp(_zoomMinimo, _zoomMaximo);
    _mapController.move(camera.center, novoZoom);
  }

  void _centralizarBrasil() {
    _mapController.move(_centroBrasil, _zoomInicial);
  }

  String _iniciais(String nome) {
    final partes = nome
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) {
      return partes.first.substring(0, 1).toUpperCase();
    }
    return '${partes.first.substring(0, 1)}${partes.last.substring(0, 1)}'
        .toUpperCase();
  }

  void _abrirDetalhesUf(InfoUf infoUf, List<InscricaoProuni> lista) {
    final mediaEnem = lista.isEmpty
        ? 0.0
        : lista.fold<double>(0, (sum, item) => sum + item.notaEnem) /
            lista.length;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B3D91).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFF0B3D91),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${infoUf.nome} (${infoUf.sigla})',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${lista.length} inscrição(ões) • Média Enem: ${mediaEnem.toStringAsFixed(1)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  itemCount: lista.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = lista[index];
                    final temFoto = item.fotoUrl != null &&
                        item.fotoUrl!.trim().isNotEmpty;
                    final totalOpcoes = item.opcoesCurso.length;

                    return Material(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: item.id == null
                            ? null
                            : () {
                                Navigator.of(sheetContext).pop();
                                Navigator.of(this.context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) => InscricaoDetailScreen(
                                      repository: widget.repository,
                                      storageRepository:
                                          widget.storageRepository,
                                      inscricaoId: item.id!,
                                      initialData: item,
                                    ),
                                  ),
                                );
                              },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: const Color(0xFFE0EAFF),
                                foregroundColor: const Color(0xFF0B3D91),
                                backgroundImage: temFoto
                                    ? NetworkImage(item.fotoUrl!)
                                    : null,
                                onBackgroundImageError:
                                    temFoto ? (_, __) {} : null,
                                child: temFoto
                                    ? null
                                    : Text(
                                        _iniciais(item.nomeCandidato),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.nomeCandidato,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    ElegibilidadeBadge(inscricao: item),
                                    const SizedBox(height: 6),
                                    Text(
                                      '$totalOpcoes opção(ões) de curso • Nota Enem: ${item.notaEnem.toStringAsFixed(1)}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: Color(0xFF94A3B8),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mapa de Inscrições',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: StreamBuilder<List<InscricaoProuni>>(
        stream: widget.repository.listarInscricoes(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.map_outlined,
                      size: 48,
                      color: Colors.red.shade400,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Não foi possível carregar as inscrições no mapa.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final inscricoes = snapshot.data!;
          final Map<String, List<InscricaoProuni>> porUf = {};
          for (final item in inscricoes) {
            final sigla = item.uf.trim().toUpperCase();
            if (kCoordenadasPorUf.containsKey(sigla)) {
              porUf.putIfAbsent(sigla, () => []).add(item);
            }
          }

          final markers = porUf.entries.map((entry) {
            final uf = entry.key;
            final lista = entry.value;
            final infoUf = kCoordenadasPorUf[uf]!;

            return Marker(
              point: infoUf.coordenada,
              width: 84,
              height: 52,
              child: GestureDetector(
                onTap: () => _abrirDetalhesUf(infoUf, lista),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B3D91),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white, width: 1.8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '$uf (${lista.length})',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList();

          final resumoTexto = inscricoes.isEmpty
              ? 'Nenhuma inscrição cadastrada ainda.'
              : '${inscricoes.length} inscrição(ões) em ${porUf.length} estado(s)';

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: const MapOptions(
                  initialCenter: _centroBrasil,
                  initialZoom: _zoomInicial,
                  minZoom: _zoomMinimo,
                  maxZoom: _zoomMaximo,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'br.ufrpe.prouni_dsi',
                  ),
                  MarkerLayer(markers: markers),
                ],
              ),
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.96),
                      elevation: 3,
                      shadowColor: Colors.black.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.pin_drop_outlined,
                              color: Color(0xFF0B3D91),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                resumoTexto,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 20,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.96),
                  elevation: 3,
                  shadowColor: Colors.black.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _MapControlButton(
                          icon: Icons.add_rounded,
                          tooltip: 'Aproximar',
                          onPressed: () => _alterarZoom(1.0),
                        ),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFFE2E8F0),
                        ),
                        _MapControlButton(
                          icon: Icons.remove_rounded,
                          tooltip: 'Afastar',
                          onPressed: () => _alterarZoom(-1.0),
                        ),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFFE2E8F0),
                        ),
                        _MapControlButton(
                          icon: Icons.my_location,
                          tooltip: 'Centralizar Brasil',
                          onPressed: _centralizarBrasil,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 42, minHeight: 40),
      padding: EdgeInsets.zero,
      icon: Icon(
        icon,
        size: 20,
        color: const Color(0xFF0B3D91),
      ),
    );
  }
}
