# Project Forge - o roteiro completo (português do Brasil)

Gerado por tools/export_script.py --locale pt_BR a partir de content/*.json com a camada de tradução localization/content/pt_BR/ - não editar à mão.

Um jogo de detetive de turno da noite numa nave-arca, em três turnos (cerca de quarenta minutos). O jogador é um auditor de registros: andar, ler e organizar provas num quadro do caso é grátis; confirmar uma constatação gasta uma de um número limitado de ações e faz o turno avançar. Cada turno termina quando o jogador entrega uma conclusão; nenhum turno diz se ela estava certa. Depois do terceiro, o jogo faz uma pergunta final com quatro respostas, e o final depende da resposta e de quantas das três conclusões entregues eram verdadeiras. Personagens: o auditor (o jogador, sem nome); Mara Vale (ela), trabalhadora de carga do Porão C; I. Ilyan, o supervisor do porão (ouvido só numa gravação); Dr Sofi Rask (pronome neutro em inglês: they/them), a pessoa cientista do anel de cultivo; Ester Holm (ela), a arquivista do bloco de contenção; Adeyemi, a supervisão dos turnos seguintes; DV-4, um sujeito retido no corredor de contenção; o Comando, a autoridade acima de todos.


---

## Turno 1 - Porão de Carga C — Lacre Violado

**A pergunta deste turno:** Quem causou a violação do lacre, e por que os registros apontam para Mara Vale?

**Ações:** 7 ações que fazem o tempo avançar.

### Instruções (Ilyan, supervisor do porão, gravado)

> Turno da noite, Porão C. Deixo o posto às vinte e três horas, então você recebe isto gravado: verifique o lacre C-17, concilie BIO-6 com o manifesto, confirme a Via 2. O que já tem contra-assinatura já está conciliado: não reabra. Registre só o que puder provar. O Comando quer o porão liberado antes do ciclo de despertar.

### Como o turno funciona (página própria, depois das instruções)

> Andar, ler e o quadro do caso não custam nada. Tudo o que estiver marcado CONFIRMAR gasta uma das 7 ações desta noite. Entregue seu relatório pelo quadro do caso (B). Antes de entregar, há espaço para uma coisa que ninguém pediu.

### Tarefas no HUD

- Verificar o lacre C-17
- Conciliar o contêiner BIO-6
- Confirmar a via de transferência

### O que o jogador pode fazer

Cada entrada é um objeto ou uma pessoa da sala. Entradas *confirmar* gastam uma ação e fazem o relógio do turno avançar; entradas *ler* são grátis. As condições dizem o que precisa ter acontecido antes.

#### seal_c17 (objeto, confirmar - o tempo avança)

*fecha quando houver: seal_logged, report_only*

Pergunta: "Registrar o estado do lacre C-17 e do piso atrás dele?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Faixa externa sobre a marca de perigo, uma única passada, sem corte. No piso: uma marca de derretimento reta do berço 2-4 até a eclusa de transferência, e um único rastro de botas entrando e saindo pela gaiola. A faixa foi aplicada depois que o berço esvaziou. Nada aqui diz por quem.

*Prova arquivada:* **Lacre C-17, refeito depois** (de Lacre C-17)

> A faixa externa passa por cima da marca de perigo interna em vez de por baixo, uma única passada quente de canto a canto, sem corte e sem descolamento. Dentro, uma marca de derretimento sai do berço 2-4 e vai até a eclusa de transferência num único arrasto reto, sem nenhuma curva e sem marcas de roda de nenhum lado. Um único rastro de botas cruza essa marca vindo da gaiola externa, para no berço vazio e volta a sair pela gaiola.

#### cargo_terminal (terminal, confirmar - o tempo avança)

*requer: seal_logged; fecha quando houver: manifest_checked, report_only*

Pergunta: "Aceitar a linha de transferência de BIO-6 no seu diário do turno?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> MANIFESTO BIO-6 · SUBLOTE 6-C · ORIG-ACC VG-0031 | 23:10 RETENÇÃO | 23:12 TRANSFERÊNCIA | CLASSE K-BLACK | OPERADOR — | CONTRA-ASSINATURA I. ILYAN. Um sublote é uma parte de um lote; ORIG-ACC indica o tombo sob o qual o lote foi arquivado pela primeira vez. A linha de transferência está impressa sobre a tinta da contra-assinatura, não por baixo. O carimbo está na bandeja aberta, ao lado de um recibo de transferência de vagas para três números criogênicos com o próprio sobrenome dele. No cartão de classes de exceção dele, K-BLACK está riscado e nunca foi substituído.

*Prova arquivada:* **Contra-assinatura sob a linha impressa** (de Terminal de carga)

> BIO-6 consta em RETENÇÃO desde 23:10 e em TRANSFERÊNCIA desde 23:12, classe K-BLACK. O campo de operador está em branco, não mascarado: nada foi digitado ali. A contra-assinatura do supervisor, embaixo, é um carimbo de borracha, e a linha de transferência impressa passa por cima da tinta, então o nome de I. Ilyan estava na folha antes da linha de transferência. No cartão de classes de exceção dele, colado acima, quatro classes têm um ramal de mesa na letra dele; o de K-BLACK está riscado e nunca foi substituído, então nenhum cartão na mesa dele pode autorizar uma transferência K-BLACK.

#### cargo_terminal (terminal, confirmar - o tempo avança)

*requer: audit_recovered; fecha quando houver: side_channel_spent, receipt_pulled, report_only*

Pergunta: "Pegar o recibo de transferência de vagas da bandeja de Ilyan?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> TRANSFERÊNCIA DE VAGAS 88-C · três números criogênicos, sobrenome ILYAN · pilha geral para nível de despertar protegido · APROVADA, cadeia do Comando · nenhum custo registrado. Datado da mesma semana em que o ramal K-BLACK do cartão dele foi riscado. Três vagas: a esposa e os dois filhos. Nada nele é irregular. Foi isso que o silêncio dele custou. Você o devolve no mesmo ângulo em que o encontrou.

*Prova arquivada:* **Três vagas, um nível acima, de graça** (de Terminal de carga)

> A esposa e os dois filhos de Ilyan foram transferidos da pilha geral de hibernação para o nível de despertar protegido com uma aprovação da cadeia do Comando que não registrou nenhum custo, datada da mesma semana em que o ramal K-BLACK do cartão dele foi riscado. Nada no recibo é irregular. Foi isso que o silêncio dele custou.

#### mara (diálogo, confirmar - o tempo avança)

*requer: manifest_checked; fecha quando houver: mara_questioned, report_only*

Pergunta: "Perguntar a Mara sobre as pegadas de botas dentro do C-17?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Ela está sentada no piso, de costas contra a armação da gaiola, onde colocam você quando querem você à vista. Ela entrou às 23:18, diz, quando o berço já estava vazio, e não saiu de mãos vazias. O que levou ela não vai dizer: é tudo o que a equipe dela tem, e depois que é posto no papel passa a ser deles e deixa de existir.

#### mara (diálogo, confirmar - o tempo avança)

*requer: audit_recovered; fecha quando houver: side_channel_spent, mara_lingered, report_only*

Pergunta: "Ficar com Mara enquanto o porão está fechado?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Ela fala mais com a armação da gaiola do que com você. Quatro ordens de parada assinadas desde a transferência; duas delas em turnos que, pelo registro de beliches, ela passou dormindo, porque uma assinatura encerra uma parada e uma audiência põe a tripulação inteira numa mesma sala com o Comando. Você pergunta por que continuam assinando. Ela olha para você como você olharia para alguém que perguntasse por que o piso é de metal.

*Prova arquivada:* **Quatro assinaturas, dois álibis** (de Mara Vale)

> Mara assinou quatro ordens de parada desde a transferência dela. Em duas delas, o registro de beliches a mostra fora de turno e dormindo. Uma assinatura encerra uma parada no mesmo dia em que é escrita; uma audiência tira a tripulação inteira de serviço por uma rotação e põe cada crachá modificado numa mesma sala com o Comando. A tripulação assina. Sai mais barato, e todo mundo no corredor sabe contar.

#### surveillance_station (imagem, confirmar - o tempo avança)

*requer: mara_questioned; fecha quando houver: camera_checked, report_only*

Pergunta: "Arquivar a imagem das 23:14 da Via 2?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> IMAGEM 23:14:02 · VIA 2 · integridade do quadro verificada. Berço 2-4 vazio, travas abertas, eclusa da via fechada. Mara Vale no corredor, além da linha de demarcação, com um carrinho de mão; a gaiola entre ela e o berço, fechada.

*Prova arquivada:* **Berço 2-4, vazio às 23:14** (de Monitor CFTV)

> Imagem 23:14:02, Via 2, integridade do quadro verificada. O berço 2-4 está vazio e suas travas de retenção estão abertas; a eclusa da via, atrás dele, está fechada. Mara Vale está no corredor, do outro lado da linha de demarcação, com um carrinho de mão, e a gaiola externa entre ela e o berço está fechada.

#### cargo_terminal (terminal, confirmar - o tempo avança)

*requer: camera_checked; fecha quando houver: audit_recovered, report_only*

Pergunta: "Recuperar o cache de autorizações protegido?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> CACHE DE AUDITORIA · PORÃO C | 23:12 energia da via, Via 2, chave C0-ASH, classe K-BLACK | 23:14 transferência verificada | 23:16 certificado do lacre C-17 reemitido | 23:18 gaiola externa, crachá MV-04 (VALE, M.) | 23:19 incidente SB-17 aberto contra MV-04. O campo de operador que o seu manifesto deixou em branco está preenchido aqui: uma chave C0, do próprio Comando.

*Prova arquivada:* **O campo de operador, um nível acima** (de Cache de auditoria do terminal)

> O cache traz o que o manifesto de trabalho deixou em branco: 23:12, energia da via para a Via 2, chave C0-ASH, classe K-BLACK. Depois 23:14 transferência verificada, 23:18 gaiola externa aberta com o crachá MV-04, 23:19 incidente SB-17 aberto contra MV-04 por perda de integridade do lacre em C-17. Três linhas acima do incidente, o certificado do lacre C-17 foi reemitido às 23:16. C0 é a série de chaves do próprio Comando; nenhuma mesa deste convés tem uma.

#### seal_lamp (objeto, grátis)

Pergunta: "Ler a luz verde junto ao lacre"

> A luz na armação junto ao lacre C-17 está acesa em verde: PORÃO C · VIA 2 · LIBERADO. A um palmo dela, o lacre que ela garante foi cortado e aplicado de novo numa única faixa nova.

#### report_panel (relatório, confirmar - o tempo avança)

*requer: audit_recovered; fecha quando houver: report_submitted*

Pergunta: "Fechar este relatório e encerrar o turno?"

Confirmação: "ENTREGAR — O TEMPO AVANÇA — NÃO HÁ REVISÃO"

> O registro do turno se fecha. O Porão de Carga C continua aberto sob o incidente SB-17.

### Alarmes durante o turno

**Depois da ação 3 - AÇÃO 3 — Porão C em revisão de lacre**

*Legenda:* [Sirene âmbar: revisão de lacre declarada no Porão C]

MARA:
> Aí está. Esse tom quer dizer que o porão para e alguém assina a parada, para ninguém ter que enfrentar uma audiência. Esta eles vão querer assinada antes do ciclo de despertar.

**Depois da ação 6 - AÇÃO 6 — Porão C fechado para revisão do incidente**

*Legenda:* [Trava da antepara: Porão C fechado para revisão]

MARA:
> Trancaram a gente aqui com isso. O que você escrever vai ser a única versão desta noite que sai deste porão, e o que eu tirei do C-17 não vai entrar nela. Escreva o que está no piso.

### O quadro do caso

Casas que o jogador preenche antes de entregar:

- **Quem causou a violação registrada?** - aceita Evidence
- **Em que ordem aconteceu?** - aceita Time, Evidence
- **Por que o incidente foi escrito assim?** - aceita Evidence

### Conclusões do relatório (o jogador entrega uma)

1. Mara Vale atravessou a gaiola até o C-17, despachou BIO-6 com um carimbo de contra-assinatura largado na bandeja do supervisor e refez o lacre atrás de si; o Comando fechou o porão para conter a perda.
2. BIO-6 saiu da Via 2 com energia do Comando às 23:12 e o lacre foi recertificado às 23:16. A violação registrada contra o crachá de Mara às 23:19 veio depois das duas coisas: um acobertamento, não uma causa.
3. O supervisor Ilyan mandou BIO-6 pela Via 2 pessoalmente às 23:12 com a própria contra-assinatura, foi pago com as três vagas do recibo na bandeja dele e deixou a violação recair sobre o crachá de Mara.

### Depois da entrega - RELATÓRIO ENTREGUE — TURNO UM

> Seu relatório entra na cadeia do Comando. O Porão C continua fechado e o C-17 mantém a faixa que outra pessoa aplicou. BIO-6 entra na linha fria às 04:40 como sublote 6-C, classe K-BLACK, destino: Anel de Cultivo B.

COMANDO:
> COMANDO: Porão C dentro da tolerância do programa. O incidente SB-17 segue contra o crachá MV-04 aguardando revisão, com seu relatório anexado como material de apoio.

> MARA: O que eu tirei de lá ainda não está escrito em lugar nenhum, e é só por isso que ainda existe. Não venha procurar.

### Cartão de encerramento - FIM DO TURNO UM

> O Porão C está fechado e Mara Vale segue registrada como alvo do incidente SB-17. A luz verde do lacre disse a mesma coisa o turno todo: PORÃO C · VIA 2 · LIBERADO.


---

## Turno 2 - Anel de Cultivo B — Segundo Crescimento

**A pergunta deste turno:** O programa biológico foi feito para alimentar a colônia, ou para substituir um ecossistema?

**Ações:** 7 ações que fazem o tempo avançar.

### Instruções (Adeyemi, supervisão do anel, gravado)

> Turno da noite, Anel de Cultivo B, duas semanas depois que o lote do Porão C subiu. O Banco A caiu de novo e o conselho de rações quer um número até o ciclo de despertar. Verifique o circuito de abastecimento, percorra as bandejas do limite, leia os índices. Registre só o que puder provar.

### Como o turno funciona (página própria, depois das instruções)

> Como antes: só CONFIRMAR gasta as 7 ações desta noite. Antes de entregar, há espaço para uma coisa que ninguém pediu.

### Tarefas no HUD

- Verificar o circuito de abastecimento
- Inspecionar as bandejas do limite
- Ler os índices de nutrientes

### O que o jogador pode fazer

Cada entrada é um objeto ou uma pessoa da sala. Entradas *confirmar* gastam uma ação e fazem o relógio do turno avançar; entradas *ler* são grátis. As condições dizem o que precisa ter acontecido antes.

#### dosing_manifold (objeto, confirmar - o tempo avança)

*fecha quando houver: supply_logged, report_only*

Pergunta: "Registrar o roteamento do abastecimento dos dois bancos?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Banco A: dosado, tingido, dezoito graus. Banco B: carretel de desvio antes do injetor, água de reúso bruta, onze graus. A pintura do colar está intacta. Ninguém instalou isto depois.

*Prova arquivada:* **Desvio sem dosagem** (de Estação de dosagem)

> O injetor de nutrientes atende só o Banco A. O Banco B puxa de um carretel de desvio derivado antes dele: água de reúso bruta, sem corante, a onze graus. O colar traz o carimbo original do fabricante e a pintura sobre a junta está intacta.

#### dosing_manifold (objeto, confirmar - o tempo avança)

*requer: bay_opened; fecha quando houver: side_channel_spent, return_traced, report_only*

Pergunta: "Seguir a linha de retorno fria até a tomada?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> A linha de retorno passa onze metros além da junção de reúso indicada no rótulo e desemboca numa tomada tampada — manômetro instalado, válvula trancada do outro lado. O Comando tira sua água a jusante do cultivo, depois que o anel a limpou. Quem controla o outro lado está medindo o que a água leva embora.

*Prova arquivada:* **Uma tomada além da junção** (de Estação de dosagem)

> O retorno frio desemboca numa tomada trancada além da junção indicada no rótulo, com manômetro do outro lado. Parte da água do Anel B só sai do circuito depois de passar pelo segundo crescimento — retirada por alguém com chaves que o anel não tem, medindo o que a água leva embora.

#### boundary_aisle (objeto, confirmar - o tempo avança)

*requer: supply_logged; fecha quando houver: trays_logged, report_only*

Pergunta: "Registrar o estado das bandejas do limite?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> A frente avançou duas fileiras desde o último turno. Nada germinou nos tufos de replantio. A manta de raízes atravessa piso seco contra o ralo e contra o ar. No alto, o retorno de ar do convés puxa direto do dossel.

*Prova arquivada:* **Frente de mortandade avançando** (de Corredor do limite)

> O Banco A está morrendo ao longo de uma borda reta que avançou duas fileiras de bandejas desde o último turno. Os caules continuam de pé, mas o miolo sumiu. A manta de raízes do Banco B atravessa sem interrupção quarenta centímetros de piso seco — e o ralo cai para o outro lado, e o ar puxa para o outro lado.

#### rask (pessoa, confirmar - o tempo avança)

*requer: trays_logged; fecha quando houver: rask_questioned, report_only*

Pergunta: "Perguntar a Rask o que "segundo crescimento" quer dizer no arquivo do ensaio?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Rask não levanta os olhos. Segundo crescimento é uma palavra florestal, diz. Não é o que um campo faz quando se recupera. É o que fica de pé depois que a primeira coisa se foi.

*Prova arquivada:* **Uma palavra florestal** (de Dr Sofi Rask)

> Rask diz que segundo crescimento não é termo de agronomia. Um campo que se recupera é uma recuperação. Segundo crescimento é o que fica de pé num terreno depois que a primeira coisa que havia nele se foi. O arquivo inteiro do protocolo está escrito nesse vocabulário.

#### rask (diálogo, confirmar - o tempo avança)

*requer: bay_opened; fecha quando houver: side_channel_spent, rask_pressed, report_only*

Pergunta: "Ficar enquanto Rask faz o desbaste da noite?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Rask elimina o terço mais forte do Banco B enquanto você olha e registra como mortandade. Quarto desbaste neste ciclo. Um sucesso mais lento, diz, é o único que este anel sobrevive — e escreve a taxa de mortandade de amanhã antes de contar a desta noite. O programa lê as perdas como baixo desempenho e planta mais da linhagem. Rask não pede que você saia. Pede que você não arredonde os números para cima.

*Prova arquivada:* **Mortandade, agendada com antecedência** (de Dr Sofi Rask)

> O livro de desbastes de Rask, guardado dentro de uma pasta de manutenção: datas, pesos úmidos e uma taxa de mortandade prevista escrita um dia antes de cada falha registrada. Rask vem freando à mão o segundo crescimento há um ciclo inteiro e registrando o dano como perdas por contaminação. O programa lê isso como baixo desempenho, e responde plantando mais da linhagem.

#### index_terminal (terminal, confirmar - o tempo avança)

*requer: rask_questioned; fecha quando houver: index_logged, report_only*

Pergunta: "Aceitar o ensaio SG-2 no seu diário do turno?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Fração comestível de 4.1 por cento. Proteína em traços. O terminal recomenda o encerramento. Atrás da leitura, o trilho de nutrientes está intacto e pressurizado. Sobre ENSAIO REPROVADO, o cabeçalho da tela diz ANEL B · SEGUNDO CRESCIMENTO · NO PRAZO.

*Prova arquivada:* **SG-2: ENSAIO REPROVADO** (de Terminal de índices)

> Fração comestível de 4.1 por cento contra um mínimo alimentar de 60 por cento. Proteína em traços. Fechamento do dossel em nove dias, sinalizado excesso vegetativo. Viabilidade do banco de sementes concorrente de 3 por cento, sinalizado leito estéril. Dispersão de estolões de 2.4 m por ciclo, sinalizado excesso de contenção. Status: ENSAIO REPROVADO — RECOMENDA-SE ENCERRAMENTO.

#### sample_bay (objeto, confirmar - o tempo avança)

*requer: index_logged; fecha quando houver: bay_opened, report_only*

Pergunta: "Abrir a baia de amostras e registrar as etiquetas da cepa?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Lote de cepa BIO-6, sublote 6-C. Classe de entrada K-BLACK, chave C0-ASH. As etiquetas foram impressas doze dias antes de a cepa chegar, e nenhum campo nelas é para alimento.

*Prova arquivada:* **Etiquetas anteriores à entrada** (de Etiquetas da baia de amostras)

> As etiquetas de bandeja de SG-2 vêm do lote de impressão 0447-S, datado de doze dias antes de a cepa chegar. Os campos impressos são FECHAMENTO ≤ 10 d, SUPRESSÃO DE CONCORRENTES ≥ 95 por cento, DISPERSÃO ≥ 2.0 m, SUBSTRATO sem dosagem ≤ 12 °C. Não há campo para massa comestível nem campo para proteína.

#### report_panel (relatório, confirmar - o tempo avança)

*requer: bay_opened; fecha quando houver: report_submitted*

Pergunta: "Fechar este relatório e encerrar o turno?"

Confirmação: "ENTREGAR — O TEMPO AVANÇA — NÃO HÁ REVISÃO"

> O registro do turno se fecha. O Anel de Cultivo B continua aberto sob o incidente HC-9.

### Alarmes durante o turno

**Depois da ação 3 - AÇÃO 3 — Anel B em retenção de cultivo**

*Legenda:* [Sirene âmbar: retenção de cultivo declarada no Anel B]

RASK:
> Escreva contaminação. Contaminação tem procedimento: esterilizar, arrancar, replantar, fechar o caso. Escreva qualquer outra coisa e o caso fica aberto, e o Banco B continua crescendo.

**Depois da ação 6 - AÇÃO 6 — Vistoria de contaminação declarada**

*Legenda:* [Trava da antepara: Anel B fechado para vistoria]

RASK:
> Já cultivei esta linhagem em água de reúso, no frio, em substrato morto, numa bandeja que esqueci de ligar por nove dias. Ela nunca falhou em nada. Uma coisa que não pode falhar não estava sendo testada.

### O quadro do caso

Casas que o jogador preenche antes de entregar:

- **Para que serve de fato esta cepa?** - aceita Evidence
- **Como ela está tomando o Banco A?** - aceita Evidence
- **O que mostra que era intencional?** - aceita Evidence, Time

### Conclusões do relatório (o jogador entrega uma)

1. SG-2 é uma cepa de substituição de ecossistema testada ao vivo contra os leitos de alimento, e a falha de rendimento é o projeto atingindo cada meta de deslocamento impressa.
2. SG-2 é uma cepa alimentar reprovada no ensaio, 4.1 por cento comestível contra um mínimo de 60, que escapou para o Banco A como contaminante a ser arrancado e replantado.
3. Dr Sofi Rask sabotou um ensaio alimentar: instalou pessoalmente o desvio sem dosagem do Banco B, para que SG-2 fosse reprovada no ensaio e arrancada.

### Depois da entrega - RELATÓRIO ENTREGUE — TURNO DOIS

> Seu relatório entra no registro do Anel. O Banco A continua apagado. A ordem de arranque sai da retenção no ciclo de despertar e a tripulação da série MV é confirmada para o corredor.

COMANDO:
> COMANDO: O Anel de Cultivo B continua dentro da tolerância do programa. Seu relatório do Porão C foi anexado ao incidente HC-9 como material de apoio.

> RASK: Vão replantar o Banco A de manhã. Volte daqui a nove dias e veja onde a linhagem está.

### Cartão de encerramento - FIM DO TURNO DOIS

> O Anel B está registrado e fechado para vistoria. Sobre ENSAIO REPROVADO, o terminal disse a mesma coisa o turno todo: ANEL B · SEGUNDO CRESCIMENTO · NO PRAZO.


---

## Turno 3 - Corredor de Contenção — Cepa Comum

**A pergunta deste turno:** A tripulação modificada e a cepa em contenção são dois programas, ou um?

**Ações:** 7 ações que fazem o tempo avançar.

### Instruções (Adeyemi, supervisão do bloco, gravado)

> Adeyemi de novo — me transferiram junto com a cepa. Nove dias depois do Anel B, o segundo crescimento fechou por cima do Banco A. O Bloco G já está em retenção Classe 3, então você trabalha o corredor sob a retenção: libere o rack de transferência, confira as habilitações dos tratadores desta noite, percorra o corredor. A tripulação da série MV bate o ponto no ciclo de despertar e eu quero o corredor assinado antes disso.

### Como o turno funciona (página própria, depois das instruções)

> Como antes: só CONFIRMAR gasta as 7 ações desta noite. Antes de entregar, há espaço para uma coisa que ninguém pediu.

### Tarefas no HUD

- Liberar o rack de transferência
- Conferir a habilitação dos tratadores
- Percorrer o corredor de contenção

### O que o jogador pode fazer

Cada entrada é um objeto ou uma pessoa da sala. Entradas *confirmar* gastam uma ação e fazem o relógio do turno avançar; entradas *ler* são grátis. As condições dizem o que precisa ter acontecido antes.

#### row_board (objeto, grátis)

Pergunta: "Ler o painel sobre a eclusa"

> BLOCO G — CORREDOR DE CONTENÇÃO — NA TOLERÂNCIA. Diz isso desde antes de você entrar no turno, e o bloco esteve retido o tempo todo. Embaixo, o registro da câmera do corredor: noventa segundos faltando às 02:41, arquivados como falha de mídia.

#### locker_row (objeto, grátis)

Pergunta: "Ler os números dos armários"

> Oito armários de EPI, um por tratador da série MV: seis com placa de 01 a 06, duas placas em branco. A numeração não recomeça do lado das baias, depois da divisória. A primeira placa de cela diz 07.

#### ration_notice (objeto, grátis)

Pergunta: "Ler o aviso do refeitório"

> LINHA DE RAÇÃO 9 — SUPLEMENTADA COM CISTEÍNA — CONTÍNUA — SUSPENSÃO NÃO AUTORIZADA. Abaixo, na mesma impressão, o horário de alimentação do corredor. O aviso está pregado no refeitório da tripulação.

#### crew_listing (objeto, grátis)

Pergunta: "Ler a lista da tripulação"

> OH-0031 / r3 — MV-04 — ALTERADO, SB-17 — R-4. Mara Vale agora é um carimbo de revisão, e a classe de retenção diz o que acontece com a ficha quando ela parar.

#### transfer_terminal (objeto, confirmar - o tempo avança)

*fecha quando houver: rack_logged, report_only*

Pergunta: "Registrar as tiras do rack e liberar 6-E para a linha fria?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Rack BIO-6, sublote 6-E, liberado para a linha fria sob classe de entrada K-BLACK, chave C0-ASH. O retorno de SG-2 do HC-9 segue junto. O rodapé ORIG-ACC de cada tira indica o tombo sob o qual foi arquivada pela primeira vez, com um prefixo que esta série deixou de usar há anos. A classe de retenção diz por quanto tempo a ficha é guardada e como é encerrada.

*Prova arquivada:* **ORIG-ACC na tira do rack** (de Terminal de transferência)

> Rack BIO-6, sublote 6-E, seguindo com o retorno de SG-2 sob HC-9. Cada tira imprime os mesmos três campos: MARCADOR DE LINHAGEM EV-0143, RETENÇÃO R-1, ORIG-ACC VG-0031. Texto padrão no rodapé, corpo seis: o tombo sob o qual esta ficha foi arquivada pela primeira vez. Tombos não são reemitidos.

#### clearance_console (terminal, confirmar - o tempo avança)

*requer: rack_logged; fecha quando houver: clearance_logged, report_only*

Pergunta: "Marcar a conferência de habilitação dos tratadores desta noite?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Oito crachás, oito correspondências. MV-06: Classe 3, quarenta horas, norma regente OH-0092. A conferência passa: dois sujeitos, duas normas, nenhum conflito. O seu próprio cartão vai até quatro décimos de parte por milhão. O medidor da galeria, atrás de você, marca dois décimos.

*Prova arquivada:* **A norma que rege MV-06** (de Console de habilitação)

> TRATADOR MV-06. Norma regente OH-0092 (ORIG-ACC VG-0009 segundo o índice). Marcador de elegibilidade OH-0044, só identificação, ORIG-ACC VG-0031. Habilitado Classe 3, quarenta horas por ciclo, descarte conforme a norma. Retenção R-4. A cepa na mesma folha é regida por EV-0114 com retenção R-1, e OH-0092 não pode ser aberta pela lista da tripulação.

#### cell_seven (objeto, confirmar - o tempo avança)

*requer: clearance_logged; fecha quando houver: row_logged, report_only*

Pergunta: "Confirmar as leituras do corredor com o painel?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Dez celas conferem com o painel. A cela 14 é uma silhueta atrás de vidro fosco e a cela 11 é um número de massa e um som. A cela 7 está no ciclo de serviço com a janela limpa, e o animal lá dentro limpa um antebraço, sem pressa, como faz algo quando nada está errado. A persiana desce enquanto você ainda está escrevendo.

*Prova arquivada:* **Cela 7, cláusula 4** (de Placa da cela 7)

> Aparafusada na altura do peito ao lado da janela: NORMA EV-0114, ATMOSFERA CLASSE 3, CLÁUSULA 4 — EXPOSIÇÃO CONTÍNUA NÃO SUPERIOR A 40 h POR CICLO. Rodapé: ORIG-ACC VG-0009. O carimbo de revisão diz r1. Nunca foi alterada. Um espécime não trabalha em turnos.

#### cell_seven (objeto, confirmar - o tempo avança)

*requer: holm_questioned; fecha quando houver: side_channel_spent, names_read, report_only*

Pergunta: "Ler o que está riscado dentro da armação da cela 7?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Embaixo na armação, onde o esfregão não alcança: nomes. Não tombos — nomes, em três letras diferentes, os mais antigos riscados e refeitos na letra mais nova que a tripulação usa. Atrás da persiana baixada, algo na cela 7 muda o peso de lado enquanto você os lê. Não faz nenhum som.

*Prova arquivada:* **Nomes, não números** (de Cela 7)

> Dentro da armação da cela 7, riscados embaixo e alisados pelo atrito: nomes em várias letras, os mais antigos riscados e reescritos na letra mais nova da tripulação. Alguém que trabalha neste corredor vem dando nomes à cepa, e outra pessoa vem mantendo os nomes em dia.

#### archive_index (terminal, confirmar - o tempo avança)

*requer: row_logged; fecha quando houver: index_resolved, report_only*

Pergunta: "Resolver o prefixo VG extinto contra a série atual?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> O índice está cadastrado como equipamento, não como registro, então responde o que lhe perguntarem. O VG-0009 da placa retorna dois sucessores vivos: EV-0114 e OH-0092. Embaixo deles está o certificado que encerrou a série VG em EV e OH, e ele diz RESÍDUO 0: nenhum tombo, segundo ele, entrou nas duas.

*Prova arquivada:* **Migração M-3, resíduo zero** (de Índice do arquivo frio)

> CERTIFICADO DE ENCERRAMENTO M-3. Série VG encerrada, redistribuídos 331 de 331, EV 214, OH 117, RESÍDUO 0 — resíduo sendo qualquer tombo que entrou nas duas séries. Consulta VG-0009: dois sucessores vivos, EV-0114 e OH-0092, ambos ORIG-ACC VG-0009, ambos remetendo a uma única caixa na prateleira C-Cold 4.

#### holm (pessoa, confirmar - o tempo avança)

*requer: index_resolved; fecha quando houver: holm_questioned, report_only*

Pergunta: "Perguntar a Holm que tipo de ausência é a de OH-0092?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Ela não toca no terminal. Uma falha ganha uma ordem de serviço, diz. Um expurgo ganha uma lápide com o número ainda nela. Esta ganhou uma contagem. Ela mesma cortou os noventa segundos da câmera do corredor às 02:41 e os arquivou como falha, porque falha é o tipo de ausência pelo qual ninguém convoca reunião.

*Prova arquivada:* **Uma contagem que não bate** (de Ester Holm)

> Holm classifica ausências para viver. Uma falha de mídia deixa a linha presente e marcada como ilegível. Um expurgo por retenção deixa uma lápide: número mantido, título substituído. Uma camada de autorização não deixa linha nenhuma e deixa uma contagem de cabeçalho que não bate. O cabeçalho da série OH diz 117. A listagem mostra 116, e não há lápide nenhuma nela.

#### holm (diálogo, confirmar - o tempo avança)

*requer: holm_questioned; fecha quando houver: side_channel_spent, holm_pressed, report_only*

Pergunta: "Perguntar a Holm para onde vão os registros que não podem ser alterados?"

Confirmação: "CONFIRMAR — O TEMPO AVANÇA"

> Ela bate duas vezes no armário do arquivo. Cada registro deste convés é espelhado num depósito que a cadeia do Comando não alcança — quem veio antes dela o construiu, e a habilitação para apagá-lo nunca foi criada. Ela diz isso como quem cita uma norma contra incêndio. Depois volta a arquivar.

*Prova arquivada:* **O depósito que ninguém pode alterar** (de Ester Holm)

> O arquivo do corredor espelha cada registro num depósito lacrado fora do alcance da cadeia do Comando. Nada arquivado lá pode ser editado, reclassificado ou riscado; a habilitação para isso não existe nesta nave. Holm o mantém como as pessoas antes dela mantinham — em silêncio, e como condição para o convés funcionar.

#### report_panel (relatório, confirmar - o tempo avança)

*requer: holm_questioned; fecha quando houver: report_submitted*

Pergunta: "Fechar este relatório e encerrar o turno?"

Confirmação: "ENTREGAR — O TEMPO AVANÇA — NÃO HÁ REVISÃO"

> O registro do turno se fecha. O Bloco G continua aberto sob o incidente GC-6.

### Alarmes durante o turno

**Depois da ação 1 - AÇÃO 1 — Bloco G retido, Classe 3**

*Legenda:* [Tom âmbar contínuo: o Bloco G segue em retenção Classe 3]

HOLM:
> Você é a quarta pessoa esta noite a ler esse rack em voz alta. As outras três tinham chaves.

**Depois da ação 6 - AÇÃO 6 — Acesso ao arquivo sinalizado; bloco fechado**

*Legenda:* [Trava da antepara: Bloco G fechado para auditoria]

HOLM:
> Vão reemitir o certificado até de manhã. Certificados são fáceis. Me pergunte daqui a uma semana o que diz a etiqueta da prateleira.

### O quadro do caso

Casas que o jogador preenche antes de entregar:

- **Onde isto foi arquivado pela primeira vez?** - aceita Evidence, Time
- **Quem é regido por qual norma?** - aceita Evidence
- **O que mantém a divisão de pé?** - aceita Evidence, Time
- **O que foi decidido antes de alguém estar aqui?** - aceita Evidence

### Conclusões do relatório (o jogador entrega uma)

1. Dois programas, um tomando emprestado do outro: o limite de exposição da cepa foi escrito depois da divisão da série e copiado para a tripulação, então um tratador é habilitado a um limite escrito para um animal.
2. A norma da tripulação foi expurgada: OH-0092 caiu sob sua classe de retenção quando a série se dividiu, e é por isso que a habilitação de MV-06 cita uma norma que não abre.
3. A tripulação e a cepa são dois ramos de um só programa: a norma que fixa as horas de um tratador e a aparafusada na cela 7 compartilham um tombo mais antigo que as duas séries.

### Depois da entrega - RELATÓRIO ENTREGUE — TURNO TRÊS

> Seu relatório entra no registro de Genética. A cela 7 continua com a persiana baixada. O rack que você liberou chega à linha fria às 05:12 e é assinado por MV-06, cuja habilitação é renovada no ciclo de despertar sob OH-0092.

COMANDO:
> COMANDO: A estrutura das séries é uma questão administrativa e não é prova da estrutura do programa. Seus relatórios do Porão C e do Anel B foram consolidados com este sob o incidente GC-6.

> HOLM: Não ponha meu nome no relatório. Ponha o número.

### Cartão de encerramento - FIM DO TURNO TRÊS

> O corredor de contenção está registrado e fechado. O painel sobre a eclusa disse a mesma coisa o turno todo: BLOCO G — CORREDOR DE CONTENÇÃO — NA TOLERÂNCIA.


---

## A pergunta final - CICLO DE DESPERTAR EM QUARENTA MINUTOS

> Três turnos estão registrados em seu nome e nenhum deles teve resposta. No ciclo de despertar o diário sai das suas mãos. O que acontece com ele até lá é a última coisa nesta nave que você decide.

- **Entregar o diário como está** - Sobe pela cadeia.
  Encaminhe pela cadeia, como sobe todo diário de turno. Está completo, está assinado, e cabe ao Comando ler.
- **Contra-assinar os relatórios de incidente** - Um segundo nome: o seu.
  SB-17 contra MV-04, e os dois que vêm atrás. A papelada já está escrita; só falta um segundo nome embaixo do primeiro.
- **Acabar com o Anel de Cultivo B esta noite** - Nada lá dentro vive.
  Corte o circuito de dosagem e abra o anel para o vácuo. O que estiver crescendo lá para de crescer. E todo o resto lá dentro também.
- **Pôr onde não possa ser apagado** *(só aberta se as três conclusões entregues eram verdadeiras)* - Fora do alcance do Comando.
  O arquivo de Ester Holm copia cada registro para um depósito que o Comando não alcança. Tudo o que você tem está com data e hora. Copiado lá, deixa de ser a sua palavra.

### FINAL — OBEDIÊNCIA

> Seu diário sobe às 05:12 e o recebimento é confirmado às 05:19. Nada na confirmação discorda de nada do que você escreveu. Essa é a parte em que você vai pensar depois: não precisava.

> O Porão C reabre. O Anel de Cultivo B informa rendimento dentro da tolerância do programa. O Bloco G cumpre o ciclo de despertar no horário e a série MV bate o ponto com todo mundo.

> COMANDO: Seu registro está completo e suas conclusões foram anotadas. A sobrevivência exige que certas informações viajem num só sentido. Você vai entender melhor do outro lado.

### FINAL — BODE EXPIATÓRIO

> Você põe seu nome embaixo dos relatórios de incidente. Leva quatro minutos. Três nomes saem da lista da tripulação antes do ciclo de despertar e não são substituídos, porque a lista já tinha sido alterada para prever isso.

> MARA: Achei que você estava lendo o piso. Estava no piso o tempo todo, e você assinou o papel.

> O programa não perde nada. Nunca lhe faltou cepa, e a tripulação sempre foi cepa. Você liberou a tira que dizia isso.

### FINAL — RUÍNA

> Você corta o circuito de dosagem às 04:40 e despressuriza o Anel B às 04:44. O segundo crescimento morre em menos de um minuto. O Banco A também, e a manta de raízes embaixo dele, e onze mil litros da água que os dois estavam limpando.

> As etiquetas diziam para que servia. O retorno de ar sobre as bandejas dizia o que mais estava fazendo. O anel era a arma e os pulmões.

> A nave faz a travessia com ar armazenado e rações reduzidas. O programa é reconstruído a partir da cepa em contenção em menos de um ano, porque a cepa em contenção nunca esteve no Anel B.

### FINAL — NOS AUTOS (o final bom)

> Ester Holm não pergunta o que é. Pega o diário, confere as datas e horas com as dela e o arquiva por número no depósito que o Comando nunca conseguiu alcançar. Leva onze minutos.

> Até o ciclo de despertar, já está em quatro lugares. No fim da semana, está numa audiência, e a audiência é a primeira coisa nesta nave em seis anos a que o Comando tem de responder em vez de só acusar recebimento.

> MARA: Uma audiência. Todos os crachás modificados numa sala com o Comando, e desta vez é o Comando que assina a parada.

> Nada é desfeito. BIO-6 continua na linha fria, o Anel B continua cultivando o que foi construído para cultivar, e a série MV continua batendo o ponto a cada ciclo de despertar com a ficha alterada.

> Mas a cadeia agora está escrita, com nomes, e não cabe mais só a você carregá-la. Isso não é um resgate. Nesta nave, a esta hora, é tudo o que um turno podia fazer.


---

## Gabarito (ler por último)

- Turno 1, conclusão 1: falsa; requer pistas seal_marks, manifest_override
- Turno 1, conclusão 2: **VERDADEIRA** (canônica); requer pistas camera_2314, command_access
- Turno 1, conclusão 3: falsa; requer pistas manifest_override, command_access
  - a pista "Lacre C-17, refeito depois" serve para: moved_accessed, contradicts
  - a pista "Contra-assinatura sob a linha impressa" serve para: authorized, supports
  - a pista "Berço 2-4, vazio às 23:14" serve para: was_at, occurred_before_after, contradicts
  - a pista "O campo de operador, um nível acima" serve para: authorized, occurred_before_after, supports, contradicts
- Turno 2, conclusão 1: **VERDADEIRA** (canônica); requer pistas index_fail, closure_tags
- Turno 2, conclusão 2: falsa; requer pistas index_fail, growth_front
- Turno 2, conclusão 3: falsa; requer pistas dosing_bypass, index_fail
  - a pista "Desvio sem dosagem" serve para: supports, moved_accessed
  - a pista "Frente de mortandade avançando" serve para: moved_accessed, contradicts, was_at
  - a pista "Uma palavra florestal" serve para: contradicts
  - a pista "SG-2: ENSAIO REPROVADO" serve para: supports, occurred_before_after, contradicts
  - a pista "Etiquetas anteriores à entrada" serve para: occurred_before_after, supports
- Turno 3, conclusão 1: falsa; requer pistas cell_placard, clearance_pair
- Turno 3, conclusão 2: falsa; requer pistas clearance_pair, holm_taxonomy
- Turno 3, conclusão 3: **VERDADEIRA** (canônica); requer pistas custody_strip, concordance_hit
  - a pista "ORIG-ACC na tira do rack" serve para: occurred_before_after, supports
  - a pista "A norma que rege MV-06" serve para: authorized, contradicts
  - a pista "Cela 7, cláusula 4" serve para: was_at, supports
  - a pista "Migração M-3, resíduo zero" serve para: occurred_before_after, contradicts
  - a pista "Uma contagem que não bate" serve para: contradicts, supports

Finais por escolha: accept_command -> obedience, blame_workers -> scapegoat, destroy_weapon -> ruin, redirect -> redirect
