import 'dart:async';

import 'package:flutter/material.dart';

import '../models/banner_item.dart';

class BannerCarousel extends StatefulWidget {
  const BannerCarousel({
    super.key,
    required this.banners,
    required this.carregando,
    this.onAbrirSimulador,
    this.onAbrirMapa,
  });

  final List<BannerItem> banners;
  final bool carregando;
  final VoidCallback? onAbrirSimulador;
  final VoidCallback? onAbrirMapa;

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  final PageController _pageController = PageController();
  Timer? _autoPlayTimer;
  int _paginaAtual = 0;

  @override
  void initState() {
    super.initState();
    _iniciarAutoPlay();
  }

  @override
  void didUpdateWidget(covariant BannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.banners.length != oldWidget.banners.length ||
        widget.carregando != oldWidget.carregando) {
      if (_paginaAtual >= widget.banners.length) {
        _paginaAtual = 0;
      }
      _iniciarAutoPlay();
    }
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _iniciarAutoPlay() {
    _autoPlayTimer?.cancel();
    if (widget.carregando || widget.banners.length <= 1) return;

    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients || widget.banners.length <= 1) {
        return;
      }
      final proxima = (_paginaAtual + 1) % widget.banners.length;
      _pageController.animateToPage(
        proxima,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _irParaPagina(int indice) {
    if (!_pageController.hasClients || widget.banners.isEmpty) return;
    final destino = indice % widget.banners.length;
    _pageController.animateToPage(
      destino < 0 ? widget.banners.length - 1 : destino,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
    );
    _iniciarAutoPlay();
  }

  VoidCallback? _acaoParaBanner(BannerItem banner) {
    switch (banner.acao) {
      case 'simulador':
        return widget.onAbrirSimulador;
      case 'mapa':
        return widget.onAbrirMapa;
      default:
        return null;
    }
  }

  double _alturaResponsiva(double maxWidth) {
    return (maxWidth / (1200 / 360)).clamp(115.0, 260.0);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.carregando) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final altura = _alturaResponsiva(constraints.maxWidth);
          return Container(
            height: altura,
            decoration: BoxDecoration(
              color: Colors.blueGrey.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      );
    }

    if (widget.banners.isEmpty) {
      return const SizedBox.shrink();
    }

    final temMultiplos = widget.banners.length > 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        final altura = _alturaResponsiva(constraints.maxWidth);

        return Container(
          height: altura,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0B3D91).withValues(alpha: 0.10),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: widget.banners.length,
                  onPageChanged: (index) {
                    setState(() => _paginaAtual = index);
                    _iniciarAutoPlay();
                  },
                  itemBuilder: (context, index) {
                    final banner = widget.banners[index];
                    final onTap = _acaoParaBanner(banner);

                    return MouseRegion(
                      cursor: onTap != null
                          ? SystemMouseCursors.click
                          : SystemMouseCursors.basic,
                      child: Material(
                        color: Colors.blueGrey.withValues(alpha: 0.06),
                        child: InkWell(
                          onTap: onTap,
                          child: Image.network(
                            banner.imagemUrl,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Container(
                                color: Colors.blueGrey.withValues(alpha: 0.08),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.blueGrey.withValues(alpha: 0.10),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.image_not_supported_outlined,
                                  color: Colors.blueGrey.shade400,
                                  size: 32,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
                if (temMultiplos) ...[
                  Positioned(
                    left: 10,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _NavArrowButton(
                        icon: Icons.chevron_left,
                        onPressed: () => _irParaPagina(_paginaAtual - 1),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _NavArrowButton(
                        icon: Icons.chevron_right,
                        onPressed: () => _irParaPagina(_paginaAtual + 1),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < widget.banners.length; i++) ...[
                            GestureDetector(
                              onTap: () => _irParaPagina(i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeInOut,
                                width: i == _paginaAtual ? 20 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: i == _paginaAtual
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.50),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            if (i < widget.banners.length - 1)
                              const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NavArrowButton extends StatelessWidget {
  const _NavArrowButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.35),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
    );
  }
}
