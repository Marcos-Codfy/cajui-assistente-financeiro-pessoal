<div align="center">

<sub>**Português** · [English](README.en.md)</sub>

<img src="../../docs/brand/assets/app-icon.svg" width="72" alt="Ícone do Cajui: o cajuí, fruto do Cerrado, em terracota." />

# Cajui · Design system

**Os componentes, as cores, os sons e as animações do app Cajui, num pacote Flutter.**

O pacote vem com uma gallery: um site que mostra cada componente funcionando e cada tela do app em todos os estados.
O app não define cor, estilo de texto ou duração por conta própria. Ele usa o que está aqui, e uma verificação
automática reprova o código que foge disso.

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="../../docs/media/design-system/widget.png" />
  <img src="../../docs/media/design-system/widget-chegada.webp" width="300" alt="Demonstração na gallery: o widget de vidro sobre a aurora na tela inicial; o toque no número abre o app crescendo de dentro do widget, a aurora acende atrás dos números e o véu de vidro se desfaz." />
</picture>

<sub>A chegada pelo widget, gravada na gallery: o app cresce de dentro do vidro e os números atravessam o véu.</sub>

**[Ver a gallery ao vivo](https://cajui-design-system.vinicius-codfy.workers.dev/)** · [README do projeto](../../README.md) ·
[Marca](../../docs/brand) · [Tokens](../../docs/design/tokens.md) · [Componentes](../../docs/design/components.md)

</div>

---

**Para quem avalia:** [Em 30 segundos](#em-30-segundos) · [Visual](#visual) · [O que tem dentro](#o-que-tem-dentro) ·
[Decisões de projeto](#decisões-de-projeto) · [Qualidade](#qualidade)<br />
**Para quem desenvolve:** [Usando](#usando) · [Rodando a gallery](#rodando-a-gallery) · [Estrutura](#estrutura)

## Em 30 segundos

- **Fonte única:** trocar a cor de todos os botões principais do app é mudar um token. Um verificador próprio
  reprova `Color(`, `TextStyle(` e Material dentro do app.
- **Feito para um app de dinheiro:** valor com algarismos tabulares que alinham em coluna, saldo negativo em barro e
  não em vermelho, e dinheiro e vale-alimentação sempre separados, até na cor.
- **Animação que mostra o que aconteceu:** ao pagar uma conta, o selo se desenha e o aviso mostra quanto tempo há para
  desfazer; ao marcar uma parcela, o anel avança. Há três níveis (`full`, `lite`, `reduced`), e quem pede movimento
  reduzido no sistema vê só o estado final.
- **Som como token:** cada família de controle tem o seu som, masterizado para o alto-falante do celular. O som começa
  desligado, e a vibração tem uma chave à parte.
- **Acessível por teste:** cada par de cor em uso tem o contraste da WCAG medido nos dois temas, cada controle tem área
  de toque mínima e nome para o leitor de tela, e o foco do teclado aparece num anel próprio.
- **Uma gallery no formato dos design systems de empresa:** o menu segue a ordem Comece aqui → Fundamentos → Componentes → Padrões → Telas do app. Cada componente tem a sua página, com exemplo vivo, quando usar e quando não usar, variações, estados, propriedades, código para copiar, acessibilidade e faça e evite ([Botão](https://cajui-design-system.vinicius-codfy.workers.dev/#/botao)). Há também [Como usar](https://cajui-design-system.vinicius-codfy.workers.dev/#/como-usar), padrões como [Formulários](https://cajui-design-system.vinicius-codfy.workers.dev/#/formularios) e as telas do app em todos os estados, lado a lado ([Estados das telas](https://cajui-design-system.vinicius-codfy.workers.dev/#/estados-das-telas)), com tema escuro, som e um endereço para cada página.

## Visual

<p align="center">
  <img src="../../docs/media/design-system/mosaico.png" width="960" alt="Quatro páginas da gallery: a página Widget, com o painel de vidro sobre a aurora na tela inicial de um celular; a Conversa, com as falas da Juju e as listas de compras; o Carrossel 3D dos números do mês; e a Mesa de som, com cada som de toque e o seu uso." />
  <br /><sub>A gallery: o widget de vidro, a conversa, o carrossel 3D e a mesa de som.</sub>
</p>

## O que tem dentro

| Camada | O que é |
| --- | --- |
| **Tokens** | Paleta crua (não exportada) e papéis semânticos: superfície, texto, ação, borda, intenção, dados e marca. Espaço, raio, sombra, profundidade, duração, curva e mola |
| **Tipografia** | Fraunces para a voz (títulos e o número-manchete) e Geist para os dados, com algarismos tabulares |
| **Componentes** | Botão, chip e escolha em chips, chave, contador, campos, cartão, linha de lista, linha de conta com "Paguei", medidor, valor que rola, fala da conversa, cartão de confirmação, aviso, aviso com desfazer, esqueleto, gráfico mês a mês, anel com fatias tocáveis, anel de progresso, cartão de crédito 3D com a cor do banco, marca do banco, carteira, carrossel, tela-base e o vidro (aurora, painel e esfera) |
| **Movimento** | Entrada da tela, câmera entre telas, rolagem em profundidade, número que conta e voa, inclinação, a chegada pelo vidro e o monitor que baixa o nível quando o aparelho perde quadros |
| **Som** | Tokens por significado (`tap`, `card`, `key`, `saved`, `notice`…), três famílias que ligam separadas e uma pequena variação na velocidade, para o mesmo som não soar igual duas vezes seguidas. Na conversa por voz, a troca de vez só vibra |
| **Ícones** | Desenhados em código, no mesmo traço de 1,75 com pontas redondas |

## Decisões de projeto

### Vidro sem desfoque no widget

O widget da tela inicial é de vidro sobre uma aurora, mas o Android não deixa um widget desfocar o papel de parede. Por
isso o vidro foi feito sem desfoque: a aurora (`CajuiAurora`) é toda luz difusa, sem
borda, e o vidro (`CajuiGlassPanel`) é só um véu translúcido com borda de luz. Ele parece fosco porque o que está atrás
já não tem contorno. A réplica da gallery e o `home_widget.xml` do app usam os mesmos valores.

### Som que se ouve no celular

Os sons de toque vieram de gravações que escolhi, e no celular quase não se ouviam. O alto-falante de um celular
quase não toca abaixo de 300–400 Hz, e o clique do botão tinha 99% da energia entre 150 e 300 Hz. O
[`level_sounds.py`](../../tool/sound/level_sounds.py) masteriza cada arquivo para o alto-falante:

1. gera harmônicos dos graves, e o ouvido reconstrói a nota;
2. corta o subgrave;
3. satura de leve até o alvo da família, medido como o celular ouve (ponderação K da ITU-R BS.1770, sem nada abaixo de
   400 Hz).

Quando a saturação deixou o clique áspero, o botão ganhou outra gravação, mais macia, e o alvo dele subiu com menos
saturação. Um teste reprova o som que voltar a sumir.

### Cor de saldo negativo

O saldo negativo aparece em barro, e não em vermelho: escolhi um tom que informa sem soar como bronca. A comparação lado a lado está na própria gallery (página
[Cor da falta](https://cajui-design-system.vinicius-codfy.workers.dev/#/cor-da-falta)), e o vermelho ficou reservado para o que é erro de verdade.

### Cores de banco sem logotipo

Os cartões usam a cor e as iniciais do banco, nunca o logotipo, que pertence a cada empresa. As cores foram ajustadas
quando necessário para o texto continuar legível, e um teste confere o contraste de todas. O app pode passar uma imagem
própria para a marca, se tiver direito de uso.

### Confirmar antes de gravar

Quando o assistente propõe incluir ou apagar algo, o cartão de confirmação mostra o que ele entendeu, linha por linha,
e nada muda até o toque. Os botões travam por um instante depois do primeiro toque, para um toque duplo não gravar a
mesma compra duas vezes.

### Níveis de animação

Cada efeito declara o que faz em cada nível: no `lite` saem o sombreador e o desfoque, e a paralaxe fica simples; no
`reduced` as transições viram uma fusão de 120 ms e o número aparece parado, já no valor final. Um monitor de quadros
rebaixa o nível sozinho se o aparelho não acompanhar.

## Qualidade

| Item | Situação |
| --- | --- |
| Testes | No pacote e na gallery, incluindo o contraste de cada par nos dois temas, o nível de cada som e a abertura de cada página e de cada estado de tela |
| Cobertura | Medida a cada envio; abaixo do mínimo definido na integração contínua, o envio é reprovado |
| Analisador | `very_good_analysis`, zero aviso |
| Tamanho | Arquivos e funções curtos e um tipo público por arquivo, conferidos por um verificador próprio |
| Origem | Cada arquivo empacotado (som, fonte) tem a origem e a licença em [`assets/CREDITS.md`](assets/CREDITS.md) |

---

## Usando

```dart
import 'package:design_system/design_system.dart';

CajuiTheme(
  data: CajuiThemeData.light(),
  child: CajuiFeedbackScope(
    feedback: const SilentFeedback(),
    child: CajuiButton(label: 'Lançar', onPressed: () {}),
  ),
);
```

Cores, texto e medidas vêm sempre de `CajuiTheme.of(context)` e dos tokens (`CajuiSpacing`, `CajuiRadius`,
`CajuiDurations`…). Os componentes não tocam som: avisam o `CajuiFeedback` do que aconteceu, e quem monta o app decide
se há som, vibração ou nada.

## Rodando a gallery

```bash
cd packages/design_system/gallery
flutter run -d chrome
```

Ou o build de produção, na mesma pasta: `flutter build web --release --wasm --no-web-resources-cdn` compila a gallery em
`build/web`, e `wrangler deploy` publica no Cloudflare.

## Estrutura

<details>
<summary><b>Árvore de pastas</b></summary>

```text
lib/src/
  tokens/          paleta crua e papéis semânticos, espaço, raio, sombra, tempo, curva, mola
  typography/      a escala tipográfica
  theme/           CajuiTheme e os dois temas
  components/      cada componente numa pasta (o vidro em glass/)
  motion/          entrada, câmera, profundidade, contagem, chegada pelo vidro, níveis
  interaction/     o toque, o anel de foco e a família de som de cada controle
  feedback/        o contrato de som e vibração
  sound/           tokens de som, preferências e o tocador
  icons/           os ícones desenhados em código
  illustrations/   o cajuí da abertura, pintado em código
  accessibility/   o cálculo de contraste da WCAG e a auditoria dos pares
  format/          o valor em reais, escrito sempre do mesmo jeito
  app/             a superfície do app, as rotas e os textos do Flutter em português
assets/            fontes e sons, com a origem em CREDITS.md
gallery/           o sample navegável
```

</details>

<div align="center">

<sub>Parte do <a href="../../README.md">Cajui</a> · feito por <a href="https://github.com/Marcos-Codfy">Marcos Vinicius
Muniz Arruda</a> · Palmas-TO · 2026</sub>

</div>
