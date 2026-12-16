import 'package:latlong2/latlong.dart';

class InfoUf {
  const InfoUf({
    required this.sigla,
    required this.nome,
    required this.coordenada,
  });

  final String sigla;
  final String nome;
  final LatLng coordenada;
}

const Map<String, InfoUf> kCoordenadasPorUf = {
  'AC': InfoUf(
    sigla: 'AC',
    nome: 'Acre',
    coordenada: LatLng(-9.9754, -67.8249),
  ),
  'AL': InfoUf(
    sigla: 'AL',
    nome: 'Alagoas',
    coordenada: LatLng(-9.6498, -35.7089),
  ),
  'AP': InfoUf(
    sigla: 'AP',
    nome: 'Amapá',
    coordenada: LatLng(0.0349, -51.0694),
  ),
  'AM': InfoUf(
    sigla: 'AM',
    nome: 'Amazonas',
    coordenada: LatLng(-3.1190, -60.0217),
  ),
  'BA': InfoUf(
    sigla: 'BA',
    nome: 'Bahia',
    coordenada: LatLng(-12.9714, -38.5014),
  ),
  'CE': InfoUf(
    sigla: 'CE',
    nome: 'Ceará',
    coordenada: LatLng(-3.7319, -38.5267),
  ),
  'DF': InfoUf(
    sigla: 'DF',
    nome: 'Distrito Federal',
    coordenada: LatLng(-15.7975, -47.8919),
  ),
  'ES': InfoUf(
    sigla: 'ES',
    nome: 'Espírito Santo',
    coordenada: LatLng(-20.3155, -40.3128),
  ),
  'GO': InfoUf(
    sigla: 'GO',
    nome: 'Goiás',
    coordenada: LatLng(-16.6869, -49.2648),
  ),
  'MA': InfoUf(
    sigla: 'MA',
    nome: 'Maranhão',
    coordenada: LatLng(-2.5307, -44.3068),
  ),
  'MT': InfoUf(
    sigla: 'MT',
    nome: 'Mato Grosso',
    coordenada: LatLng(-15.6014, -56.0979),
  ),
  'MS': InfoUf(
    sigla: 'MS',
    nome: 'Mato Grosso do Sul',
    coordenada: LatLng(-20.4697, -54.6201),
  ),
  'MG': InfoUf(
    sigla: 'MG',
    nome: 'Minas Gerais',
    coordenada: LatLng(-19.9167, -43.9345),
  ),
  'PA': InfoUf(
    sigla: 'PA',
    nome: 'Pará',
    coordenada: LatLng(-1.4558, -48.4902),
  ),
  'PB': InfoUf(
    sigla: 'PB',
    nome: 'Paraíba',
    coordenada: LatLng(-7.1195, -34.8450),
  ),
  'PR': InfoUf(
    sigla: 'PR',
    nome: 'Paraná',
    coordenada: LatLng(-25.4284, -49.2733),
  ),
  'PE': InfoUf(
    sigla: 'PE',
    nome: 'Pernambuco',
    coordenada: LatLng(-8.0476, -34.8770),
  ),
  'PI': InfoUf(
    sigla: 'PI',
    nome: 'Piauí',
    coordenada: LatLng(-5.0892, -42.8016),
  ),
  'RJ': InfoUf(
    sigla: 'RJ',
    nome: 'Rio de Janeiro',
    coordenada: LatLng(-22.9068, -43.1729),
  ),
  'RN': InfoUf(
    sigla: 'RN',
    nome: 'Rio Grande do Norte',
    coordenada: LatLng(-5.7945, -35.2110),
  ),
  'RS': InfoUf(
    sigla: 'RS',
    nome: 'Rio Grande do Sul',
    coordenada: LatLng(-30.0346, -51.2177),
  ),
  'RO': InfoUf(
    sigla: 'RO',
    nome: 'Rondônia',
    coordenada: LatLng(-8.7612, -63.9004),
  ),
  'RR': InfoUf(
    sigla: 'RR',
    nome: 'Roraima',
    coordenada: LatLng(2.8235, -60.6758),
  ),
  'SC': InfoUf(
    sigla: 'SC',
    nome: 'Santa Catarina',
    coordenada: LatLng(-27.5954, -48.5480),
  ),
  'SP': InfoUf(
    sigla: 'SP',
    nome: 'São Paulo',
    coordenada: LatLng(-23.5505, -46.6333),
  ),
  'SE': InfoUf(
    sigla: 'SE',
    nome: 'Sergipe',
    coordenada: LatLng(-10.9472, -37.0731),
  ),
  'TO': InfoUf(
    sigla: 'TO',
    nome: 'Tocantins',
    coordenada: LatLng(-10.1840, -48.3336),
  ),
};
