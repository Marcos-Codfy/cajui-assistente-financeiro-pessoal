import 'package:design_system/design_system.dart';

/// O nome, no Android, do app de cada banco. O manifesto declara os mesmos em
/// `<queries>`; um teste confere que as duas listas batem.
abstract final class BankAppPackages {
  static const _bySkin = <CajuiCardSkin, List<String>>{
    CajuiCardSkin.nubank: ['com.nu.production'],
    CajuiCardSkin.neon: ['br.com.neon'],
    CajuiCardSkin.itau: ['com.itau'],
    CajuiCardSkin.mercadoPago: ['com.mercadopago.wallet'],
    CajuiCardSkin.inter: ['br.com.intermedium'],
    CajuiCardSkin.c6: ['com.c6bank.app'],
    CajuiCardSkin.picpay: ['com.picpay'],
    CajuiCardSkin.santander: ['com.santander.app'],
    CajuiCardSkin.bradesco: ['com.bradesco'],
    CajuiCardSkin.bancoDoBrasil: ['br.com.bb.android'],
    CajuiCardSkin.caixa: ['br.com.gabba.Caixa', 'br.gov.caixa.tem'],
    CajuiCardSkin.pagbank: ['br.com.uol.ps.myaccount'],
    CajuiCardSkin.next: ['br.com.bradesco.next'],
    CajuiCardSkin.btg: ['com.btg.pactual.banking'],
    CajuiCardSkin.xp: ['br.com.xp.carteira'],
    CajuiCardSkin.sicoob: ['br.com.sicoobnet'],
    CajuiCardSkin.sicredi: ['br.com.sicredimobi.smart'],
    CajuiCardSkin.digio: ['br.com.digio'],
  };

  /// Os apps do banco de [skin]; vazio quando a cor não é de banco.
  static List<String> of(CajuiCardSkin skin) => _bySkin[skin] ?? const [];

  /// Todos os apps procurados.
  static Set<String> get all => {for (final names in _bySkin.values) ...names};
}
