> **Como ler isto.** É o registro do que existe de verdade na Oracle Cloud,
> escrito quando o ambiente foi criado (22/09/2026). Nenhum segredo aqui: a
> chave privada de SSH nunca sai do PC do dono, e a chave da API da DeepSeek
> vive só como credencial do systemd na VM ([ADR-005](../architecture/adr/ADR-005-criptografia-em-repouso-e-dbtool.md)).
> O IP público é efêmero — quem tem a palavra final é o nome de DNS.

# Relatório completo — Infraestrutura Oracle Cloud do Cajui

**Data:** 22 de setembro de 2026
**Autor:** Marcos (com tutoria do assistente Claude, sessão de configuração de contas)
**Objetivo do documento:** registrar tudo o que foi criado, com o nome exato de cada recurso, seus endereços de rede, e principalmente **o porquê de cada escolha** — inclusive por que não se escolheu a alternativa óbvia — para que Marcos consiga entender, auditar e recriar esse ambiente sozinho no futuro.

---

## 1. Visão geral em uma frase

O Cajui roda numa única máquina virtual gratuita ("Always Free") dentro da Oracle Cloud, na região de Vinhedo (SP), acessível pela internet através de um IP público e de um nome de DNS dinâmico gratuito (DuckDNS), protegida por três camadas de firewall e por uma chave SSH, com backup cifrado num espaço de armazenamento privado separado — tudo com custo mensal de **R$ 0,00** dentro dos limites do plano gratuito.

---

## 2. Conta e região

| Campo | Valor | Por quê esta escolha | Por que não a alternativa |
|---|---|---|---|
| Provedor | Oracle Cloud Infrastructure (OCI) | É o único provedor de nuvem grande com um nível **"Always Free" permanente** (não só um trial de 12 meses como AWS/GCP/Azure) que inclui uma VM real, banco de dados e armazenamento | AWS/GCP/Azure só dão free tier por 12 meses; depois cobram. Não serviria para um app de uso contínuo com meta de R$ 0/mês |
| Tenancy (nome da conta) | `Codfy` | Identificador escolhido no cadastro | — |
| Região de origem (*home region*) | **Brazil Southeast (Vinhedo)** — código `sa-vinhedo-1` | (a) fica no Brasil — dados não saem do país e a latência é baixa; (b) é uma região mais **nova**, então historicamente tem mais vaga sobrando de VM Arm gratuita que São Paulo | São Paulo (`sa-saopaulo-1`) é a alternativa óbvia, mas por ser mais antiga e mais procurada, tem mais disputa por capacidade gratuita. **Esta escolha é irreversível** — a região de origem de uma conta Oracle não pode ser trocada depois |
| Availability Domain (AD) | `AD-1` | É o único que existe na região de Vinhedo | Regiões maiores (ex.: `us-ashburn-1`) têm 3 ADs; aqui não há escolha a fazer |
| Compartment | Raiz (`root`, apelido "Codfy") | Projeto pequeno, um usuário só — não há necessidade de organizar recursos em sub-compartimentos, que é um recurso pensado para equipes/empresas | Criar sub-compartimentos (ex.: "cajui-prod") adicionaria uma camada de organização sem benefício real neste tamanho de projeto |
| Autenticação em dois fatores (MFA) | Ativada, via app autenticador | Sem isso, uma senha vazada seria suficiente para apagar a VM inteira ou criar recursos pagos no cartão de Marcos | — |
| Plano de cobrança | **Pay As You Go** — upgrade solicitado nesta sessão, processamento em andamento (confirmação por e-mail pendente) | A Oracle **recolhe automaticamente** VMs do plano gratuito que ficam ociosas por 7 dias (CPU, rede e memória abaixo de 20% no percentil 95) — o que é exatamente o padrão de uso de um app financeiro pessoal. Contas Pay As You Go **não** entram nessa regra de recolhimento, e continuam custando R$ 0 desde que o uso fique dentro dos limites gratuitos | Ficar no "Free Trial" (30 dias) evita a decisão por enquanto, mas depois desse prazo, sem cartão cadastrado, a VM ficaria sujeita ao recolhimento por ociosidade a qualquer momento |
| Cartão cadastrado | Cartão de crédito físico Nubank (após o cartão virtual único ser recusado) | A Oracle faz uma pré-autorização de ~US$ 100 (~R$ 523) ao ativar o Pay As You Go, para validar que o cartão tem limite — **não é uma cobrança real**, é liberada automaticamente em alguns dias | O cartão virtual de uso único do Nubank falhou porque (a) já tinha sido consumido pela primeira verificação e (b) o limite disponível (R$ 100) era menor que a pré-autorização exigida (R$ 523) |
| Orçamento de segurança | `cajui-orcamento` — limite R$ 5,00 (equivalente a ~US$ 1 na cotação do dia), regra mensal | Rede de segurança: mesmo com Pay As You Go, um erro de configuração poderia gerar custo. O orçamento avisa **antes** de virar um problema real | — |
| Alertas do orçamento | E-mail para o dono da conta em **50%** (R$ 2,50) e **100%** (R$ 5,00) do gasto | Dois avisos em vez de um só: o de 50% dá tempo de investigar com calma antes de bater o teto | — |

---

## 3. Máquina virtual (Compute Instance)

| Campo | Valor | Por quê | Por que não a alternativa |
|---|---|---|---|
| Nome | `cajui-server` | Identifica o propósito imediatamente entre outros recursos futuros | — |
| Shape (tamanho da máquina) | **`VM.Standard.E2.1.Micro`** — processador AMD, 1/8 de OCPU, 1 GB de RAM | É o shape **x86 sempre gratuito**, disponível quase sempre (baixa disputa). Foi usado como **plano B** depois que a VM Arm gratuita (`VM.Standard.A1.Flex`) deu erro de "out of host capacity" (sem vaga) no momento da criação | A escolha original era `VM.Standard.A1.Flex` (Arm, 1 OCPU / 4 GB) — maior e mais rápida, mas sem vaga disponível na hora. Como o Cajui usa só ~20 MB de memória, mesmo o E2.1.Micro (1 GB) sobra com folga; não valeu a pena esperar ou ficar tentando de novo |
| Imagem (sistema operacional) | **`Canonical Ubuntu 24.04`**, build `2026.08.25-0`, arquitetura **x86_64** | (a) Ubuntu tem `glibc`, biblioteca que o backend do Cajui (compilado em Dart) precisa — Alpine Linux usa `musl` e não funcionaria sem recompilar tudo; (b) LTS = recebe atualizações de segurança por anos; (c) x86_64 porque o shape escolhido (E2.1.Micro) é AMD, não Arm | A imagem `Canonical Ubuntu 24.04 Minimal aarch64` seria a certa **se** a VM fosse Arm — não é compatível com o shape AMD que acabamos usando. Também existe `Alpine Linux` em outros provedores, mas foi descartado desde o ADR-003 do projeto por causa do `glibc` |
| Boot volume (disco) | 50 GB, performance "Balanced" (10 VPU/GB) | Bem dentro do limite gratuito de 200 GB; "Balanced" é o nível de performance **incluído de graça** — não há custo extra por escolher isso | Um disco maior (ex.: 100 GB) não traria benefício real e reduziria a folga do limite gratuito de armazenamento à toa |
| Criptografia do disco | Gerenciada pela própria Oracle (chave automática) | Simplicidade, sem custo, sem precisar gerenciar chaves manualmente num cofre (*vault*) — que seria overengineering para este projeto | Criptografia com chave própria (*customer-managed keys*) exigiria criar e manter um Vault, complexidade desnecessária aqui |
| Usuário de acesso | `ubuntu` | Usuário padrão que a Oracle já cria nas imagens Ubuntu, com permissão de `sudo` | — |
| Domínio de disponibilidade / *fault domain* | `AD-1` / `FD-2` | Escolhidos automaticamente pela Oracle ("deixar a Oracle escolher o melhor") | — |

---

## 4. Rede — topologia completa, IPs e máscaras

```
                            INTERNET
                                │
                                ▼
        Internet Gateway "Internet Gateway vcn-20260921-1822"
                         Status: Enabled
                                │
                                ▼
     Route Table "Default Route Table for vcn-20260921-1822"
        regra única:  0.0.0.0/0  →  Internet Gateway
                                │
                                ▼
        VCN "vcn-20260921-1822"        CIDR: 10.0.0.0/16
        (rede virtual privada — 65.536 endereços internos possíveis)
                                │
                                ▼
    Subnet "cajui-subnet-publica"      CIDR: 10.0.0.0/24
    (sub-rede PÚBLICA — 256 endereços; "pública" = pode ter IP público)
                                │
                                ▼
              VNIC (placa de rede) da instância cajui-server
        ┌───────────────────────┴───────────────────────┐
        │                                                │
  IP privado                                        IP público
  10.0.0.10/32                                <IP público, no console>
  (fixo, só existe                             (EFÊMERO — muda
   dentro da VCN)                          se a VM for parada e
                                            ligada de novo; por
                                          isso usamos DNS dinâmico)
```

### Por que essas máscaras de rede
- **VCN em `/16`** (10.0.0.0 – 10.0.255.255): dá margem enorme para crescer — se um dia o Cajui precisar de mais de uma sub-rede (ex.: separar banco de dados), há espaço de sobra. Custo de deixar essa margem: zero, é só um número maior no papel.
- **Sub-rede em `/24`** (10.0.0.0 – 10.0.0.255, 256 endereços): é o tamanho "padrão de livro-texto" para uma sub-rede — mais que suficiente para uma VM só, e qualquer pessoa que conheça redes reconhece esse padrão de cara.

### Por que IP público **efêmero**, e não **reservado**
A Oracle oferece dois tipos de IP público:
- **Efêmero**: grátis, mas muda se a VM for desligada e ligada de novo (não muda com um simples *reboot*).
- **Reservado**: fixo para sempre, também gratuito dentro de uma cota pequena, mas precisa de um passo extra de reserva.

Escolhemos **efêmero** porque o projeto já usa **DNS dinâmico (DuckDNS)** — que existe exatamente para lidar com IP variável, atualizando o apontamento sozinho. Ter um IP fixo seria redundante com essa solução já planejada.

### As três camadas de firewall (defesa em profundidade)

**Camada 1 — Security List** (`Default Security List for vcn-20260921-1822`) — o firewall da **rede**, na Oracle:

| Direção | Origem/Destino | Protocolo | Porta | Motivo |
|---|---|---|---|---|
| Entrada | `0.0.0.0/0` (qualquer IP) | TCP | 22 | SSH — acesso remoto para administrar a VM |
| Entrada | `0.0.0.0/0` | TCP | 80 | HTTP — necessário para o Let's Encrypt emitir/renovar o certificado HTTPS |
| Entrada | `0.0.0.0/0` | TCP | 443 | HTTPS — o site do Cajui em si |
| Entrada | `0.0.0.0/0` | ICMP tipo 3, código 4 | — | "Path MTU Discovery" — evita que pacotes grandes demais travem silenciosamente |
| Entrada | `10.0.0.0/16` (só dentro da VCN) | ICMP tipo 3 | — | Diagnóstico interno de rede |
| Saída | `0.0.0.0/0` | Todos | Todas | Padrão — a VM pode iniciar qualquer conexão de saída (ex.: falar com a API da DeepSeek) |

**Camada 2 — Network Security Group** (`ig-quick-action-NSG`), criado pela ação automática "Connect public subnet to internet":
- Só tem uma regra: saída liberada para `0.0.0.0/0`, todos os protocolos.
- **Não tem regra de entrada própria — e isso não é um problema.** A Oracle combina Security List + NSG em modo "união": se qualquer um dos dois libera o tráfego, ele passa. Confirmado na documentação oficial da Oracle (ver seção de fontes).

**Camada 3 — iptables, dentro do próprio Ubuntu:**
- As imagens Ubuntu da Oracle já vêm com um firewall interno que bloqueia tudo, exceto a porta 22 (SSH), por padrão.
- Comandos rodados para liberar 80 e 443 (ver seção "Cola de comandos").
- **Por que uma terceira camada, se as outras duas já liberam?** Defesa em profundidade: se um dia a Security List ou o NSG forem alterados por engano, o iptables interno ainda protege a máquina.

---

## 5. Chave de acesso (SSH)

| Item | Valor | Por quê |
|---|---|---|
| Algoritmo | `ed25519` | O algoritmo mais moderno disponível — chave pequena, extremamente segura, mais rápido que RSA |
| Arquivo privado | `C:\Users\Marcos\.ssh\cajui_vm` | Protegido por *passphrase*; **nunca sai do computador de Marcos**; sem ele, ninguém entra na VM |
| Arquivo público | `C:\Users\Marcos\.ssh\cajui_vm.pub` | Enviado para a Oracle na criação da VM; pode ser compartilhado sem risco — é a "fechadura", não a "chave" |
| Por que chave, e não senha | Senhas podem ser adivinhadas por robôs tentando o dia inteiro (*brute force*); uma chave de 256 bits, na prática, não | — |

---

## 6. Armazenamento de backup (Object Storage)

| Campo | Valor | Por quê | Por que não a alternativa |
|---|---|---|---|
| Nome do bucket | `cajui-backup` | Nome autoexplicativo | — |
| Visibilidade | **Privada** (confirmada na criação) | Guarda backup de dados financeiros — jamais deve ser acessível publicamente | Um bucket "público" existiria para servir arquivos estáticos de um site, por exemplo — não é o caso aqui |
| Tier de armazenamento | Standard | Dados de backup são acessados raramente, mas "Standard" ainda está dentro do limite gratuito de 10 GB (mais 10 GB de "Archive", totalizando os 20 GB gratuitos do projeto) | O tier "Archive" seria mais barato para dados nunca acessados, mas tem custo e demora para restaurar — não compensa na escala de um backup pessoal pequeno |
| Criptografia | Gerenciada pela Oracle | Camada extra: o arquivo de backup **já sai da VM cifrado** (ver ADR-005 do projeto); a criptografia do bucket é uma segunda camada, sem custo adicional | — |

---

## 7. Segurança do sistema operacional

| Ferramenta | O que faz | Por quê |
|---|---|---|
| `apt update && apt upgrade` | Aplica as atualizações de segurança pendentes na hora | Uma VM recém-criada pode já ter dias/semanas de atualizações acumuladas |
| `unattended-upgrades` | Aplica **sozinho**, no futuro, as atualizações de segurança que saírem | Sem isso, seria preciso lembrar de atualizar manualmente — um app financeiro não pode depender disso |
| `fail2ban` | Detecta tentativas repetidas de login (SSH) e **bloqueia o IP** de quem tenta | Protege contra ataques de força bruta, mesmo com a chave SSH sendo praticamente impossível de adivinhar — reduz o barulho de tentativas na VM |

---

## 8. Nome de internet (DNS dinâmico)

| Campo | Valor | Por quê | Por que não a alternativa |
|---|---|---|---|
| Serviço | **DuckDNS** (`duckdns.org`) | Gratuito, simples, permite atualizar o IP automaticamente por script | Comprar um domínio próprio (ex.: `cajui.com.br`) teria custo recorrente, indo contra a meta de R$ 0/mês |
| Login | Via GitHub (OAuth) | O DuckDNS não tem cadastro por e-mail/senha — só login social. OAuth é seguro: não compartilha a senha do GitHub, só um identificador básico, e pode ser revogado a qualquer momento | — |
| Nome escolhido | `cajui-finance.duckdns.org` | `cajui` sozinho já estava em uso por outra pessoa (nomes no DuckDNS são globais); `cajui-finance` identifica o projeto sem expor o nome pessoal de Marcos num endereço público | Evitou-se usar `cajui-marcos` para não vincular o nome pessoal a um endereço público — boa prática de privacidade, já que qualquer um pode consultar quem é dono de um subdomínio que aponte para ele |
| Aponta para | O IP público atual da VM (confirmado propagado via `nslookup`). O número não fica no repositório: está no console da Oracle, na instância | É o IP que o DuckDNS precisa apontar | — |
| Token de atualização | Gerado, guardado no gerenciador de senhas de Marcos | Funciona como uma senha: quem tiver o token pode mudar o apontamento do domínio. Nunca deve ir para o repositório ou para o app |
| Por que precisa de nome, e não só o IP | O **Let's Encrypt** (que vai emitir o certificado HTTPS do Cajui, na fase de deploy) só emite certificado para **nomes de domínio**, nunca para IP puro — e um certificado preso a um IP quebraria assim que o IP mudasse | — |

---

## 9. Sites e páginas usados nesta configuração

| Site | Para quê |
|---|---|
| `https://cloud.oracle.com` | Console principal da Oracle Cloud — onde tudo foi criado |
| `https://www.oracle.com/cloud/free/` | Página de cadastro da conta gratuita |
| `https://www.duckdns.org` | Nome de DNS dinâmico gratuito |
| `https://platform.deepseek.com` | Plataforma da IA usada pelo Cajui (Parte 2 desta sessão) |

---

## 10. Cola de comandos

```powershell
# Gerar o par de chaves SSH (no Windows, uma única vez)
ssh-keygen -t ed25519 -C "cajui-vm" -f "$env:USERPROFILE\.ssh\cajui_vm"

# Conectar na VM
ssh -i "$env:USERPROFILE\.ssh\cajui_vm" ubuntu@SEU_IP_PUBLICO
```

```bash
# Dentro da VM: primeira configuração
sudo apt update && sudo apt upgrade -y
sudo apt install -y unattended-upgrades fail2ban

# Liberar as portas web no firewall interno (iptables)
sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 80 -j ACCEPT
sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 443 -j ACCEPT
sudo netfilter-persistent save
```

```
# Operação do dia a dia (uma vez o servidor do Cajui estiver instalado — fase futura)
systemctl status cajui                     # ver se está no ar
journalctl -u cajui --since today          # ver os logs de hoje
sudo systemctl restart cajui               # reiniciar o serviço
```

---

## 11. O que ficou pendente

1. **Confirmação por e-mail** do upgrade para Pay As You Go (estava "in progress" ao final desta sessão).
2. **Migrar para a VM Arm** (`VM.Standard.A1.Flex`, 1 OCPU / 4 GB) se um dia sobrar capacidade gratuita — opcional, o E2.1.Micro atual já é suficiente.
3. Instalação do **Caddy** (servidor web) e do **servidor do Cajui** propriamente dito — isso é trabalho do script de deploy do projeto, em uma fase futura (Fase 7), fora do escopo desta sessão de configuração de contas.

---

## Fontes consultadas nesta sessão

- [Creating an Instance — Oracle Cloud Infrastructure Documentation](https://docs.oracle.com/en-us/iaas/Content/Compute/Tasks/launchinginstance.htm)
- [Choosing Whether an Ephemeral Public IP Is Assigned at Instance Creation](https://docs.oracle.com/en-us/iaas/Content/Network/Tasks/assign-public-ip-instance-launch.htm)
- [Public IP Addresses — Oracle Cloud Infrastructure Documentation](https://docs.oracle.com/en-us/iaas/Content/Network/Tasks/managingpublicIPs.htm)
- [Always Free Resources — Oracle Cloud Infrastructure Documentation](https://docs.oracle.com/en-us/iaas/Content/FreeTier/resourceref.htm)
- [Block Volume Performance — Oracle Cloud Infrastructure Documentation](https://docs.oracle.com/iaas/Content/Block/Concepts/blockvolumeperformance.htm)
- Comunidade Oracle Cloud Customer Connect (sobre o bug de estimativa de custo em recursos Always Free-eligible)

---

# Parte 2 — DeepSeek (IA do Cajui)

## 12. Conceitos básicos

| Termo | Explicação simples |
|---|---|
| **API** | Um jeito de um programa (o servidor do Cajui) pedir um serviço a outro (a DeepSeek) pela internet — sem tela, programa falando com programa |
| **Token** | A unidade de cobrança — um pedaço de palavra. Cobra-se pelo texto enviado (entrada) e pela resposta (saída) |
| **Chave de API** | Uma senha longa que identifica quem paga a conta. Quem tiver a chave gasta o crédito |
| **Pré-pago** | Recarrega-se um saldo antes de usar; sem fatura-surpresa — quando acaba, a API simplesmente para de responder e o Cajui volta a usar regras locais |

## 13. Conta e crédito

| Campo | Valor | Por quê |
|---|---|---|
| Conta | Criada com o e-mail de Marcos | Conta isolada, uso só para a IA do Cajui |
| Crédito inicial | **US$ 2,00**, via PayPal, confirmado em 21/09/2026 | Pequeno de propósito — o serviço é pré-pago, então esse valor já é o teto de gasto até recarregar de novo |
| Estimativa de duração do crédito | Vários meses de uso normal do Cajui (120 comprovantes/mês + conversa = menos de meio milhão de tokens/mês, ordem de grandeza de centavos de dólar) | Cálculo detalhado em `docs/ops/guia-deepseek.md` e a ser refeito com números reais na Fase 8 (`docs/ops/ai-cost-estimate.md`) |

## 14. Chave de API

| Campo | Valor | Por quê |
|---|---|---|
| Nome da chave | `Cajui` | Nome por uso — se vazar um dia, dá para saber exatamente qual apagar sem derrubar outra coisa |
| Valor completo | Visto **uma única vez** na criação, guardado no gerenciador de senhas de Marcos | A DeepSeek nunca mais mostra o valor completo — só a forma mascarada (`sk-b2e63*****f923`) |
| Onde ela pode morar | **Somente** como credencial cifrada do systemd, no servidor da Oracle (configurado na Fase 7) — e uma cópia no gerenciador de senhas | Nunca no app Android/web, nunca em `.env` versionado, nunca no repositório, nunca em chat/e-mail — qualquer um desses lugares pode vazar a chave para quem consegue ler o código ou o histórico |

## 15. Preços (modelo `deepseek-flash`, conferido em 22/09/2026 na documentação oficial)

| | Fora do pico | No pico |
|---|---|---|
| Entrada, já vista antes (*cache hit*) | US$ 0,003 / milhão de tokens | US$ 0,006 |
| Entrada nova (*cache miss*) | US$ 0,15 / milhão | US$ 0,30 |
| Saída | US$ 0,60 / milhão | US$ 1,20 |

Pico: 01:00–04:00 e 06:00–10:00 UTC, dias úteis (excluindo feriados chineses) — no horário de Brasília, aproximadamente 22:00–01:00 e 03:00–07:00. Preços **idênticos** aos verificados em 20/09/2026 — nada mudou em dois dias.

## 16. Monitoramento e segurança do gasto

| Recurso | Estado | Por quê |
|---|---|---|
| Página "Usage" | Mostra saldo (US$ 2,00), custo total (US$ 0,00 — nada usado ainda) e histórico por dia/chave | Permite acompanhar o consumo real depois que o servidor estiver rodando |
| Alerta de saldo baixo | **Ativado**, em US$ 1 (metade do crédito) | Rede de segurança: avisa por e-mail antes do crédito acabar de vez — mesmo espírito do orçamento criado na Oracle |
| Teto próprio do Cajui | Limite mensal de tokens, configurável dentro do próprio app (a implementar) | Segundo teto, independente do da DeepSeek — se um falhar, o outro segura |

## 17. Se a chave vazar um dia

1. Na plataforma DeepSeek, apagar a chave `Cajui` imediatamente — para de funcionar na hora.
2. Criar outra, com outro nome (ex.: `Cajui-2`).
3. Trocar a credencial no servidor e reiniciar o serviço (procedimento no runbook do projeto).
4. Conferir a página "Usage" em busca de gasto fora do padrão (horário estranho, volume muito acima do normal).

---

## Fontes consultadas — Parte 2

- [Models & Pricing — DeepSeek API Docs](https://api-docs.deepseek.com/quick_start/pricing) (conferido em 22/09/2026, idêntico à conferência de 20/09/2026)
