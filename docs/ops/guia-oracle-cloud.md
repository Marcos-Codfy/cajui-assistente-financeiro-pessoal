# Guia — Oracle Cloud para o Cajui, do zero

Para quem nunca mexeu com nuvem. Cada passo diz **o que fazer** e **por quê**, para que da próxima vez dê para fazer sem ajuda. Os nomes de botão mudam de tempos em tempos; o que não muda é o conceito — se a tela estiver diferente, procure pela ideia, não pela palavra exata.

Fatos conferidos na documentação da Oracle em 2026-09-20. Decisão de arquitetura por trás deste guia: [ADR-011](../architecture/adr/ADR-011-hospedagem-a-custo-zero.md).

## O que vamos montar, e por quê

O Cajui precisa de um computador que fique ligado na internet o tempo todo, para guardar seus dados fora do celular e para falar com a IA sem expor a chave dela. Esse computador alugado chama-se **VM** (máquina virtual). A Oracle oferece uma VM pequena **de graça, para sempre** — o nível *Always Free*. É nela que o servidor do Cajui vai morar.

| Peça | O que é | Para que serve no Cajui |
|---|---|---|
| Conta (*tenancy*) | Seu espaço na Oracle Cloud | Dona de tudo o que for criado |
| Região de origem (*home region*) | O datacenter onde sua conta "mora" | Os recursos gratuitos **só existem nela** |
| VM (*instance*) | O computador alugado | Roda o servidor do Cajui |
| Rede (*VCN*) e IP público | O "endereço" da VM na internet | É por onde o app acha o servidor |
| Chave SSH | Um par de arquivos que substitui a senha | É como você entra na VM |
| Balde (*bucket*) | Uma pasta na nuvem, fora da VM | Guarda o backup cifrado |

O que é gratuito para sempre, hoje: VM Arm (**Ampere A1**) com até **2 núcleos e 12 GB de memória** no total, até **200 GB de disco**, **20 GB** de armazenamento de objetos e **10 TB** de tráfego por mês. O servidor do Cajui usa 20 MB de memória: sobra muito.

## 1. Antes de começar

Tenha à mão: um e-mail que você usa de verdade, o celular (para o código de confirmação) e um **cartão de crédito**.

**Por que pedem cartão se é grátis?** Para confirmar que você é uma pessoa de verdade. A Oracle faz uma cobrança pequena de verificação e **estorna**; nada é cobrado enquanto você ficar nos limites gratuitos. Cartão pré-pago e cartão virtual de uso único costumam ser recusados.

## 2. Criar a conta

1. Abra `https://www.oracle.com/cloud/free/` e clique em **Start for free**.
2. Preencha país (**Brasil**), nome e e-mail. Confirme o e-mail pelo link que chega.
3. Escolha uma senha forte e **guarde num gerenciador de senhas**. Esta conta controla um servidor com seus dados financeiros.
4. **Nome da conta na nuvem** (*cloud account name*): um apelido, como `cajui-marcos`. Você vai digitá-lo toda vez que entrar — anote.
5. **Região de origem** — a decisão que **não dá para mudar depois**:
   - Escolha **Brazil East (São Paulo)** ou **Brazil Southeast (Vinhedo)**. **Por quê:** fica perto de você (o app responde mais rápido) e seus dados ficam no Brasil.
   - As VMs gratuitas às vezes esgotam numa região (erro *out of capacity*). Se isso acontecer na hora de criar a VM, veja a [seção 9](#9-quando-algo-der-errado). Vinhedo costuma ter mais folga que São Paulo.
6. Endereço e cartão. Confira a cobrança de verificação no app do banco: ela some em alguns dias.
7. Aguarde o e-mail "sua conta está pronta". Pode levar de minutos a algumas horas.

Você ganha também **US$ 300 de crédito por 30 dias** para testar serviços pagos. **Não precisa usar.** Passados os 30 dias, a conta continua no gratuito, sem fazer nada.

## 3. Proteger a conta — antes de criar qualquer coisa

No console (`cloud.oracle.com`), abra o menu do perfil (canto superior direito) → **My profile** → **Security** e ligue a **autenticação em dois fatores** com um app autenticador.

**Por quê:** quem entra nesta conta pode apagar sua VM ou criar máquinas caras no seu cartão. Senha sozinha não basta.

## 4. Converter para pagamento por uso — recomendado

Menu → **Billing & Cost Management** → **Upgrade and Manage Payment** → **Pay As You Go**.

**Por que fazer, se queremos R$ 0?** Porque a Oracle **recolhe VMs gratuitas ociosas**: se em 7 dias o uso de processador, de rede e de memória ficar abaixo de 20%, a VM pode ser desligada e tomada de volta. O servidor de uma pessoa só **é** ocioso quase o tempo todo. Contas em *pagamento por uso* não entram nessa regra — e continuam sem pagar nada enquanto ficarem dentro dos limites gratuitos.

**O risco, e como travar:** com a conta paga, criar algo fora do gratuito gera cobrança. Proteja-se:

1. Menu → **Billing & Cost Management** → **Budgets** → **Create budget**: valor de **US$ 1**, com alerta por e-mail em 50% e 100%. **Por quê:** se algo começar a custar, você sabe no primeiro dólar, não na fatura.
2. Ao criar qualquer recurso, confira o selo **Always Free-eligible** na tela.

Se preferir não converter, tudo funciona igual; o risco é a VM ser recolhida. O deploy do Cajui recria tudo a partir do backup, mas dá trabalho. **A decisão é sua.**

## 5. Criar a chave SSH, no seu computador

**O que é:** um par de arquivos. A **chave privada** fica só com você e nunca sai do seu computador; a **chave pública** vai para a VM. É como um cadeado (público) e a única chave que o abre (privada). **Por quê:** senha pode ser adivinhada por robôs que tentam o dia inteiro; chave, na prática, não.

No PowerShell:

```powershell
ssh-keygen -t ed25519 -C "cajui-vm" -f "$env:USERPROFILE\.ssh\cajui_vm"
```

Quando pedir *passphrase*, **digite uma senha**: ela protege a chave se alguém copiar o arquivo. Nascem dois arquivos: `cajui_vm` (privada — **nunca envie a ninguém, nunca ponha no repositório**) e `cajui_vm.pub` (pública — pode mostrar).

## 6. Criar a VM

Menu → **Compute** → **Instances** → **Create instance**.

| Campo | Escolha | Por quê |
|---|---|---|
| Name | `cajui-server` | Para achar depois |
| Image | **Canonical Ubuntu 24.04**, versão **aarch64** (Arm) | O servidor do Cajui precisa de um Linux com *glibc* — Ubuntu tem; Alpine não. O LTS recebe correções de segurança por anos |
| Shape | **Ampere → VM.Standard.A1.Flex**, **1 OCPU, 6 GB** | É a máquina Arm gratuita. Metade da cota basta e deixa a outra metade livre |
| Networking | Criar uma rede nova (*VCN*), sub-rede **pública**, **Assign a public IPv4 address** | Sem IP público, o app não acha o servidor |
| SSH keys | **Upload public key** → escolha `cajui_vm.pub` | É a chave pública do passo 5 |
| Boot volume | Deixe o padrão (cerca de 47 GB) | Cabe no gratuito, e o Cajui usa poucos MB |

Confira o selo **Always Free-eligible** e clique em **Create**. Em um ou dois minutos a VM fica verde (*Running*). **Anote o IP público.**

## 7. Abrir as portas da web — em dois lugares

Por padrão só a porta 22 (SSH) está aberta. O Cajui precisa da **80** (usada para emitir o certificado) e da **443** (HTTPS).

**Lugar 1 — o firewall da Oracle.** Na página da VM → **Virtual cloud network** → **Security Lists** → a lista padrão → **Add Ingress Rules**: origem `0.0.0.0/0`, protocolo TCP, porta de destino `80`. Repita para `443`.

**Lugar 2 — o firewall do próprio Ubuntu.** As imagens Ubuntu da Oracle já vêm com regras que bloqueiam tudo menos o SSH. Esta é a pegadinha que mais faz gente perder uma tarde:

```bash
sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 80 -j ACCEPT
sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 443 -j ACCEPT
sudo netfilter-persistent save
```

**Por que dois firewalls?** Defesa em camadas: um protege a rede, o outro protege a máquina. Se só um estiver aberto, nada passa.

## 8. Primeiro acesso

```powershell
ssh -i "$env:USERPROFILE\.ssh\cajui_vm" ubuntu@SEU_IP_PUBLICO
```

Na primeira vez ele pergunta se você confia na máquina: responda `yes`. Dentro da VM:

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y unattended-upgrades fail2ban
```

**Por quê:** a primeira linha aplica as correções de segurança pendentes; a segunda liga as **atualizações automáticas** e o `fail2ban`, que bloqueia quem fica tentando entrar. A partir daqui, o `scripts/deploy.sh` do projeto (Fase 7) instala o Caddy e o servidor do Cajui sozinho.

## 9. Quando algo der errado

| Sintoma | O que é | O que fazer |
|---|---|---|
| *Out of host capacity* ao criar a VM | Acabaram as máquinas Arm gratuitas naquela região, por enquanto | Tente outro *availability domain*; tente de novo em algumas horas; ou use a VM **VM.Standard.E2.1.Micro** (AMD, também gratuita) — o Cajui compila para ela com o mesmo comando |
| `ssh` responde *Permission denied (publickey)* | Chave errada ou usuário errado | O usuário é `ubuntu`; confira o caminho depois do `-i` |
| `ssh` trava e dá *timeout* | A porta 22 não está alcançável | A VM está *Running*? Tem IP público? |
| O site não abre, mas o SSH funciona | Esqueceu um dos dois firewalls | Refaça o passo 7, os **dois** lugares |
| A VM sumiu ou está *Stopped* sem você mexer | Recolhimento por ociosidade | Passo 4. Recrie a VM e rode o deploy: os dados voltam do backup |

## 10. Operar no dia a dia

| Quero… | Como |
|---|---|
| Ver se o servidor está no ar | `systemctl status cajui` |
| Ver o que aconteceu | `journalctl -u cajui --since today` |
| Reiniciar o servidor | `sudo systemctl restart cajui` |
| Reiniciar a VM inteira | Console → a instância → **Reboot** |
| Ler meus dados | `sudo dbtool cat --month 2026-09` ([ADR-005](../architecture/adr/ADR-005-criptografia-em-repouso-e-dbtool.md)) |
| Conferir se custou algo | Console → **Billing** → **Cost Analysis**: tem de estar em zero |

## O que nunca fazer

- **Nunca** envie a chave privada (`cajui_vm`, sem `.pub`) por mensagem, e-mail ou repositório. Se vazar: gere outra e troque na VM.
- **Nunca** ligue login por senha no SSH.
- **Nunca** crie recurso sem o selo *Always Free-eligible* sem saber quanto custa.
- **Nunca** cole senha, chave ou número de cartão numa conversa, num documento ou numa captura de tela.

## Glossário

| Termo | Em português claro |
|---|---|
| Tenancy | Sua conta na Oracle Cloud |
| Compartment | Uma pasta para organizar recursos. Use a raiz |
| OCPU | Um núcleo de processador |
| Shape | O "tamanho" da máquina: quantos núcleos, quanta memória |
| VCN · subnet | A rede privada da sua VM, e um pedaço dela |
| Security List | O firewall da rede |
| Ingress · egress | Tráfego que entra · que sai |
| Boot volume | O disco da VM |
| Availability domain | Um prédio de datacenter dentro da região |
