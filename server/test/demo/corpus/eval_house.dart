import 'package:domain/domain.dart';
import 'package:server/src/demo/demo_catalog.dart';

/// A casa inventada da avaliação: o cadastro, o dia de hoje e os
/// lançamentos do mês, do mais novo ao mais antigo, como a listagem os
/// devolve.
abstract final class EvalHouse {
  /// Sexta-feira, 20/11/2026.
  static final today = LocalDate(2026, 11, 20);

  /// O cadastro com as categorias padrão do app.
  static final catalog = DemoCatalog({
    'categorias': [
      for (final (id, name) in _categories) {'id': id, 'nome': name},
    ],
    'cartoes': [
      {'id': 'card-ipe', 'nome': 'Cartão Ipê'},
      {'id': 'card-jabuti', 'nome': 'Jabuti'},
    ],
    'salarios': [
      {'id': 'ana', 'nome': 'Ana'},
      {'id': 'beto', 'nome': 'Beto'},
    ],
    'dividas': [
      {'id': 'debt-bank', 'credor': 'Banco do bairro'},
      {'id': 'debt-uncle', 'credor': 'Tio Zé'},
    ],
  });

  static const _categories = [
    ('groceries', 'Mercado'),
    ('street-market', 'Feira'),
    ('butcher', 'Açougue'),
    ('bakery', 'Padaria'),
    ('produce', 'Hortifrúti'),
    ('eating-out', 'Restaurante e lanche'),
    ('transport', 'Transporte'),
    ('health', 'Saúde e farmácia'),
    ('leisure', 'Lazer'),
    ('home', 'Casa'),
    ('other', 'Outros'),
    ('rent', 'Aluguel'),
    ('utilities', 'Água, luz e internet'),
    ('subscriptions', 'Assinaturas'),
    ('interest-and-fees', 'Juros e tarifas'),
  ];

  /// Os lançamentos do mês, como `listar_lancamentos` os devolve.
  static const entries = <Map<String, Object?>>[
    {
      'id': 'e-1',
      'data': '2026-11-20',
      'descricao': 'Padaria',
      'valor_centavos': 1250,
      'categoria': 'Padaria',
    },
    {
      'id': 'e-2',
      'data': '2026-11-19',
      'descricao': 'Mercado',
      'valor_centavos': 4500,
      'categoria': 'Mercado',
    },
    {
      'id': 'e-3',
      'data': '2026-11-19',
      'descricao': 'Uber',
      'valor_centavos': 1840,
      'categoria': 'Transporte',
    },
    {
      'id': 'e-4',
      'data': '2026-11-18',
      'descricao': 'Farmácia',
      'valor_centavos': 3000,
      'categoria': 'Saúde e farmácia',
    },
    {
      'id': 'e-5',
      'data': '2026-11-16',
      'descricao': 'Ifood',
      'valor_centavos': 5490,
      'categoria': 'Restaurante e lanche',
    },
    {
      'id': 'e-6',
      'data': '2026-11-13',
      'descricao': 'Bar',
      'valor_centavos': 9000,
      'categoria': 'Lazer',
    },
  ];
}
