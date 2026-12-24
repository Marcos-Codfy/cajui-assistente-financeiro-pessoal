import 'package:server/src/demo/demo_catalog.dart';

/// Uma casa inventada com um item de cada tipo no cadastro, para as frases
/// que o corrigem e apagam.
final registryCatalog = DemoCatalog({
  'categorias': [
    {'id': 'home', 'nome': 'Casa'},
    {'id': 'leisure', 'nome': 'Lazer'},
    {'id': 'groceries', 'nome': 'Mercado'},
    {'id': 'other', 'nome': 'Outros'},
  ],
  'cartoes': [
    {
      'id': 'card-ipe',
      'nome': 'Cartão Ipê',
      'parcelas': [
        {'parcela_id': 'debt-tv', 'compra': 'Televisão', 'parcela': '4 de 10'},
      ],
    },
    {'id': 'card-jabuti', 'nome': 'Jabuti'},
  ],
  'dividas': [
    {'id': 'debt-zeca', 'credor': 'Loja do Zeca'},
    {'id': 'debt-bank', 'credor': 'Banco Araçá'},
  ],
  'contas_fixas': [
    {'id': 'rent', 'nome': 'Aluguel'},
    {'id': 'net', 'nome': 'Internet'},
  ],
});
