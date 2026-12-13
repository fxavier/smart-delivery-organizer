# Documentação técnica — Smart Delivery Organizer

Versão da app: 0.1.0 (MVP, fase piloto). Esquema da base de dados: v2.

Este documento descreve o sistema de ponta a ponta para quem o vai manter ou
evoluir. Os detalhes de cada área estão nos documentos de referência (em
inglês), indicados em cada secção. Os termos do domínio estão definidos em
[CONTEXT.md](../CONTEXT.md).

## 1. O que o sistema faz

Aplicação Flutter para estafetas em Portugal. O estafeta lê o código de barras
da encomenda, fotografa a etiqueta e a app lê o destinatário e a morada no
próprio telemóvel (OCR). Depois de o estafeta confirmar os dados, a encomenda
é guardada numa base de dados local e agrupada para entrega:

```
Lote → Bairro / zona postal → Rua → Prédio → Piso → Encomenda
```

Princípios que todo o código respeita:

| Princípio | Como |
| --- | --- |
| Offline | Sem backend, conta, analytics nem chamadas de rede no código da app. OCR, códigos de barras e posições das ruas funcionam no telemóvel |
| Nunca inventar dados | Um campo que o OCR não encontra fica vazio e gera um aviso; qualquer aviso marca a encomenda para revisão |
| Nada guardado sem confirmação | Durante a leitura só se escrevem registos de leitura (sem moradas). A encomenda só é gravada quando o estafeta confirma o formulário |
| Sem fotografias | A foto da etiqueta é um ficheiro temporário apagado depois do OCR, em todos os caminhos |
| Independente da transportadora | Otimizado para etiquetas DPD, mas o código de barras serve só para identificar; nunca é lido como morada |

## 2. Stack e versões

| Componente | Versão | Uso |
| --- | --- | --- |
| Flutter / Dart | 3.29.3 / 3.7.2 | Fixas; drift e bloc_test mais recentes exigem um Dart mais novo |
| flutter_bloc | 9.1.2 | Estado por ecrã (Cubit) |
| get_it | 9.3.0 | Injeção de dependências |
| drift + drift_flutter | 2.29.0 + 0.2.7 | SQLite, consultas reativas, migrações |
| mobile_scanner | 7.5.1 | Códigos de barras lineares |
| camera | 0.11.2+1 | Foto da etiqueta |
| google_mlkit_text_recognition | 0.15.0 | OCR no dispositivo (alfabeto latino) |
| equatable, uuid, intl | 3.0.0, 4.7.0, 0.19.0 | Igualdade de valor, ids UUID v4, datas pt_PT |
| bloc_test, mocktail | 10.0.1, 1.0.5 | Testes |

Plataformas:

| | Android | iOS |
| --- | --- | --- |
| Mínimo | minSdk 23 | iOS 15.5 (mínimo do ML Kit) |
| Build | compileSdk 36, AGP 8.9.1, Kotlin 2.1.0, Gradle 8.11.1, NDK 27.0.12077973 | Podfile, `IPHONEOS_DEPLOYMENT_TARGET` e `MinimumOSVersion` em 15.5 |
| Identificador | `com.smartdelivery.smart_delivery_organizer` | `com.smartdelivery.smartDeliveryOrganizer` |
| Estado | APK debug e release compilam; app testada num Samsung SM-A515F | Build não verificada; assinatura não configurada |

## 3. Arquitetura

Clean Architecture pragmática, organizada por funcionalidade. Cada
funcionalidade tem até três camadas:

| Camada | Conteúdo | Depende de |
| --- | --- | --- |
| `domain/` | Entidades imutáveis, regras em Dart puro, portas (interfaces) | Nada de Flutter (só `equatable`) |
| `data/` | Adaptadores das portas: repositórios drift, câmaras, ML Kit | `domain/`, `core/` |
| `presentation/` | Um Cubit por ecrã, o seu estado e o widget | Portas do domínio |

```
lib/
  main.dart          formatação de datas pt_PT, DI, runApp
  app/               app.dart (MaterialApp, Material 3, pt_PT), di.dart, router.dart, theme.dart
  core/              database/ (drift), errors/ (AppException), utils/ (AddressNormalizer), widgets/
  features/
    scanning/        câmaras, OCR, extração, registos de leitura
    parcels/         Parcel, validação, regras de estado, pisos, confirmação/detalhe
    buildings/       Building, BuildingMatcher, repositório
    deliveries/      lotes, agrupamento, posições de ruas, dashboard, grupos
    settings/        ecrã de privacidade e atribuição OSM
assets/geo/          posições de ruas do distrito de Coimbra (OSM)
tool/                geradores: ícones (tool/icon), dados de ruas (tool/geo)
```

Os ecrãs e os cubits dependem das portas (`ParcelRepository`,
`BarcodeCamera`, `OcrService`, …), nunca do drift ou de um plugin. Por isso
toda a lógica é testável sem dispositivo.

### Injeção de dependências (`lib/app/di.dart`)

`configureDependencies({AppDatabase? database})` regista em `GetIt.instance`:

| Tipo | Ciclo de vida | Implementação |
| --- | --- | --- |
| `AppDatabase` | singleton, fechado em `getIt.reset()` | `AppDatabase()` ou a base injetada nos testes |
| `ParcelRepository`, `BuildingRepository`, `DeliveryBatchRepository`, `ScanLogRepository` | lazy singleton | `*RepositoryImpl` |
| `DeliveryGroupingService` | lazy singleton | `DeliveryGroupingService(positions: …)` |
| `ParcelDataExtractor` | lazy singleton | `const ParcelDataExtractor()` |
| `OcrService` | lazy singleton, `dispose` no reset | `MlKitOcrService` |

As tabelas de ruas (`assets/geo/*.tsv`) são carregadas no arranque. Se
falharem, a app arranca na mesma com `StreetPositions.empty` (ruas por ordem
alfabética) e regista o erro com `debugPrint`.

Os cubits não são registados: cada ecrã tem uma fábrica estática `create(...)`
que constrói o cubit a partir do `getIt`. As câmaras são criadas pelo
`ScannerPage`, por isso fechar o ecrã liberta-as.

### Navegação (`lib/app/router.dart`)

Rotas nomeadas resolvidas em `onGenerateRoute`. Um nome desconhecido ou um
argumento do tipo errado é um erro de programação e lança `ArgumentError`.

| Rota | Argumento | Ecrã |
| --- | --- | --- |
| `/` | — | Dashboard |
| `/scanner` | — | Leitor (`ScannerPage`) |
| `/parcel/confirm` | `ScanDraft` | Confirmação da encomenda |
| `/parcel` | id da encomenda | Detalhe da encomenda |
| `/groups` | — | Entregas agrupadas |
| `/batches` | — | Lotes de entregas |
| `/settings` | — | Definições |

### Interface

- Material 3, cor primária `#F45C23` (`lib/app/theme.dart`), ícone de
  carrinha gerado por `tool/icon/make_icons.py`.
- Locale fixo `pt_PT`. Os textos são literais pt-PT nos widgets e em
  `AppException.message`; não há ARB nem `AppLocalizations`.

Referência: [ARCHITECTURE.md](ARCHITECTURE.md).

## 4. Fluxo principal: ler, confirmar, gravar

```
ScannerCubit                                   ParcelConfirmationCubit
 1. código de barras (mobile_scanner)           7. formulário pré-preenchido
 2. valida o n.º de seguimento                  8. ParcelValidator
 3. verifica duplicado (todos os lotes)         9. estafeta corrige e confirma
 4. para o leitor, abre a câmara da etiqueta   10. grava no lote ativo +
 5. foto → OCR ML Kit → apaga a foto               resolve o prédio (1 transação)
 6. ParcelDataExtractor → ScanDraft
```

1. **Código de barras.** Só simbologias lineares (Code 128, Code 39, Code 93,
   Codabar, EAN, ITF, UPC). QR, Data Matrix e PDF417 são excluídos porque podem
   conter a morada. Leitura limitada a uma janela central. O valor tem de
   corresponder a `^[A-Z0-9%]{6,40}$` depois de `trim` e maiúsculas. O formato
   real dos códigos DPD ainda não foi confirmado em etiquetas físicas.
2. **Duplicados.** Procura sem distinguir maiúsculas em todos os lotes. Um
   duplicado mostra uma mensagem e escreve um registo `duplicate`.
3. **Uma câmara de cada vez.** mobile_scanner e `camera` não podem ter a câmara
   ao mesmo tempo. Todas as operações de câmara passam por uma fila sequencial
   no `ScannerCubit`. A câmara da etiqueta fecha logo após a foto, quando a app
   vai para segundo plano e quando o ecrã fecha.
4. **OCR.** ML Kit no dispositivo, fora do isolate da UI. O resultado é
   convertido em `OcrResult` (texto, blocos, linhas, caixas, confiança). A
   confiança por linha só existe em Android; em iOS nunca há aviso de baixa
   confiança.
5. **Extração** (Dart puro, determinística): código postal do destinatário →
   rua e número na linha acima → nome acima da rua → piso, porta, entrada e
   bairro no texto depois do número e nas linhas entre a rua e o código
   postal. As secções do remetente são ignoradas (`label_layout.dart`).
6. **Sem foto ou OCR falhado.** O estafeta pode "Continuar sem foto" ou
   introduzir tudo à mão; o número de seguimento lido é mantido.
7. **Gravação.** Campos obrigatórios: destinatário, rua, número da porta,
   código postal `NNNN-NNN` e localidade. Sem número de seguimento ou piso só
   há aviso. O piso é canonizado (`FloorExtractor.canonicalise`). Sem lote
   ativo a gravação falha com "Crie ou selecione um lote de entregas
   primeiro.".

Referência: [SCANNING_WORKFLOW.md](SCANNING_WORKFLOW.md), incluindo os limites
conhecidos da extração (§4.7).

## 5. Modelo de domínio

```
DeliveryBatch 1 ──< Parcel >── 0..1 Building
ScanLog      (auditoria; só número de seguimento)
AppSettings  (chave/valor; active_batch_id)
```

| Entidade | Essencial |
| --- | --- |
| `Parcel` | Uma encomenda. Número de seguimento único quando existe; morada como confirmada; `floor` canónico; `apartment`, `entrance`, `neighbourhood` opcionais; `status`; `requiresReview`; `batchId`; `buildingId` (nulo se a morada é incompleta) |
| `Building` | Local de entrega identificado pela chave do prédio |
| `DeliveryBatch` | Sessão diária. Existindo lotes, há sempre exatamente um ativo |
| `ScanLog` | Um registo por resultado de leitura, com códigos de erro fixos. Apagado após 30 dias |

**Chave do prédio** (`BuildingMatcher.keyFor`):

```
RUA NORMALIZADA | NÚMERO | NNNN-NNN | LOCALIDADE [| ENTRADA]
```

`AddressNormalizer` passa a maiúsculas, retira acentos e pontuação, expande
abreviaturas (`R.` → `RUA`, `Av.` → `AVENIDA`, …) e retira partículas (`da`,
`de`, …): "Rua da Sofia" e "R. Sofia" coincidem. `100` e `100A` são prédios
diferentes. Se faltar qualquer parte ou o código postal for inválido, a chave
é nula e a encomenda nunca é juntada automaticamente. O estafeta pode
reatribuir o prédio à mão no detalhe da encomenda.

**Pisos canónicos:** `CAVE`, `CAVE2`…, `RC`, `LOJA`, `SOBRELOJA`, `1`, `2`, …;
nulo = "Piso desconhecido". Ordenação: caves (mais funda primeiro), R/C, Loja,
Sobreloja, andares, texto não reconhecido, desconhecido.

**Estados da encomenda** (validados no repositório):

| De | Para |
| --- | --- |
| pendente | em distribuição, entregue, falhada, devolvida |
| em distribuição | entregue, falhada, devolvida |
| entregue | pendente |
| falhada | pendente, em distribuição, devolvida |
| devolvida | pendente |

Referência: [DOMAIN_MODEL.md](DOMAIN_MODEL.md).

## 6. Agrupamento e ordem de entrega

`DeliveryGroupingService.groupByArea(parcels, {batch})` é Dart puro, sem I/O,
e é chamado pelo `DeliveryGroupsCubit` sempre que mudam as encomendas, a
pesquisa ou o filtro de estado.

**Área de um prédio** (um prédio nunca é dividido):

1. o bairro das suas encomendas (o primeiro não vazio, por ordem de piso);
2. senão, o bairro que o lote inteiro dá para a mesma rua, zona postal de 4
   dígitos e localidade, só se for único;
3. senão, a zona postal ("Zona postal 1100");
4. senão, "Sem bairro".

A inferência usa o lote inteiro, não só o que está filtrado, para que um
filtro nunca mude uma encomenda de área. Bairros comparam-se sem maiúsculas,
acentos, "Bairro"/"Bº" nem partículas iniciais.

**Ordem:** áreas por tipo (bairros, zonas postais, "Sem bairro") e depois por
nome. Dentro da área, ruas por **ordem de percurso**; prédios por número da
porta; pisos pela ordem canónica; encomendas por porta (ordem natural, `2` < `10`), nome do destinatário, hora de leitura e id. A ordem é total: nunca depende da ordem de entrada.

**Ordem de percurso (proximidade).** Só para o distrito de Coimbra, offline:

- `StreetPositions` mapeia a localidade da etiqueta para o concelho
  (`Souselas` → Coimbra) e procura a rua nesse concelho.
- Começa pela rua mais a norte e segue sempre para a rua mais próxima ainda
  não visitada (distância em linha reta, fórmula equiretangular). Não é
  distância por estrada nem rota ótima.
- Ruas sem posição vêm no fim, por nome. Fora de Coimbra a ordem é alfabética.
- Uma localidade ou rua ambígua (nomes iguais depois de normalizar, em
  concelhos diferentes ou a mais de 300 m) fica sem posição: nunca uma
  posição errada.

Complexidade O(n log n) para o agrupamento; o percurso é O(r²) no número de
ruas por área. Testado com 600 encomendas.

Referência: [GROUPING_RULES.md](GROUPING_RULES.md).

## 7. Persistência

Drift sobre SQLite, ficheiro `smart_delivery.sqlite` na pasta de documentos da
app. Consultas num isolate em segundo plano.

| Tabela | Colunas principais | Restrições |
| --- | --- | --- |
| `delivery_batches` | id, name, delivery_date (`yyyy-MM-dd`), created_at | PK id |
| `buildings` | id, street, building_number, postal_code, city, entrance, normalized_key | `normalized_key` UNIQUE |
| `parcels` | id, tracking_number, barcode_format, recipient_name, street, building_number, postal_code, city, floor, apartment, entrance, neighbourhood (v2), status, scanned_at, requires_review, batch_id, building_id | `tracking_number UNIQUE COLLATE NOCASE` (vários NULL permitidos); FK batch `ON DELETE CASCADE`; FK building `ON DELETE SET NULL`; índices em batch_id e building_id |
| `scan_logs` | id, tracking_number, scanned_at, scan_status, error_message | Sem nomes nem moradas |
| `app_settings` | key, value | Só `active_batch_id` |

Convenções:

- Ids UUID v4 em texto, gerados pelos repositórios. Enums guardados pelo nome.
  Datas em segundos unix; `delivery_date` como dia de calendário, para não
  mudar com o fuso horário.
- `beforeOpen` ativa `PRAGMA foreign_keys = ON` e apaga registos de leitura
  com mais de 30 dias.
- Escritas em várias linhas correm numa transação: gravar encomenda + resolver
  prédio; apagar lote + apagar prédios órfãos.
- Duplicados: verificação na transação (autoridade) + `UNIQUE` como rede de
  segurança.

**Migrações.** `schemaVersion = 2`. A v2 adiciona `parcels.neighbourhood`
(`if (from < 2) addColumn`), com teste sobre um ficheiro v1 real. Antes da
primeira versão publicada que mude o esquema, fazer o snapshot com
`dart run drift_dev make-migrations`. Instalações de desenvolvimento
anteriores à v1 final têm de ser desinstaladas.

## 8. Erros

Todos os erros que chegam à UI são subtipos da classe selada `AppException`
(`lib/core/errors/app_exception.dart`), cada um com mensagem pt-PT: permissão
de câmara negada, câmara indisponível, código não reconhecido, falha de OCR,
número duplicado, encomenda incompleta, sem lote ativo, mudança de estado
inválida, não encontrado, erro de base de dados, leitura interrompida.

`guardDb` / `guardDbStream` (`lib/core/database/db_guard.dart`) envolvem
todas as chamadas aos repositórios e traduzem erros do driver. O detalhe de
diagnóstico guarda o código SQLite e a operação, **nunca o SQL nem os valores**
(têm nomes e moradas).

## 9. Privacidade e segurança

- Dados pessoais tratados: nome, morada e número de seguimento do
  destinatário. Fotos não são guardadas; o texto OCR original aparece no
  formulário mas não é gravado.
- Android: o manifesto final pede só `CAMERA`. `INTERNET`,
  `ACCESS_NETWORK_STATE`, `RECORD_AUDIO` e armazenamento externo são removidos.
  Backups desativados (`allowBackup`, `dataExtractionRules`).
- Base de dados **não encifrada** no piloto (decisão documentada);
  recomendação: SQLCipher antes de uso alargado ou telemóveis partilhados.
- Retenção: encomendas ficam até o estafeta apagar o lote; registos de
  leitura 30 dias.
- Em aberto: excluir a base dos backups do iOS, política de retenção, DPIA e
  restantes requisitos do RGPD. A app **não** se declara conforme ao RGPD.

Referência: [PRIVACY.md](PRIVACY.md).

## 10. Dados geográficos (distrito de Coimbra)

| Ficheiro | Conteúdo |
| --- | --- |
| `assets/geo/coimbra_streets.tsv` | concelho, rua, lat, lon — cerca de 7 300 ruas em 17 concelhos |
| `assets/geo/coimbra_places.tsv` | localidade, concelho — cerca de 1 213 localidades |

Gerados por `tool/geo/build_coimbra_streets.py` a partir do extrato Geofabrik
de Portugal (pyosmium + shapely). Regras do gerador:

- Uma rua só entra se todos os troços com esse nome no concelho formarem um
  único grupo (ligação a 300 m) com extensão até 2 km. Caminhos e trilhos
  contam para a ambiguidade, mas não para a posição.
- Uma localidade só entra se, no nível mais alto em que aparece em Portugal,
  pertencer a um único concelho do distrito. Nomes de uniões de freguesias são
  divididos.
- A saída é determinística (`--self-test` verifica as regras).

Atualizar:

```bash
pip install osmium shapely
curl -LO https://download.geofabrik.de/europe/portugal-latest.osm.pbf
python3 tool/geo/build_coimbra_streets.py portugal-latest.osm.pbf
```

Lacuna conhecida: Lousã, Penacova, Tábua, Pomares e Bom Sucesso também
existem fora do distrito num nível inferior; uma etiqueta de, por exemplo,
Lousa (Castelo Branco) seria procurada na Lousã. Licença: dados ©
OpenStreetMap contributors, ODbL (atribuição nas Definições).

## 11. Testes e qualidade

```bash
flutter analyze   # flutter_lints + strict-casts, strict-raw-types, unawaited_futures, …
flutter test      # todos os testes, sem câmara, dispositivo nem rede
python3 tool/geo/build_coimbra_streets.py --self-test
```

| Camada | O quê |
| --- | --- |
| Unitários | Normalizador, chave do prédio, validação, estados, extratores, agrupamento, posições de ruas |
| Repositório | drift real em memória: FKs, UNIQUE/NOCASE, transações, cascata, lote ativo, purga de registos, migração v1 → v2 |
| Adaptadores | Mapeamento ML Kit → `OcrResult`, erros de câmara → `AppException`, apagar ficheiro temporário |
| Cubits | Sequências de estado com portas simuladas (mocktail, bloc_test) |
| Widgets | Ecrãs com cubits reais sobre repositórios falsos |
| Smoke | DI e router reais sobre base em memória |

Último resultado: 377 testes a passar e `flutter analyze` sem problemas.

Processo seguido: TDD (cada teste novo visto a falhar primeiro) e revisão
independente antes de cada merge.

Só num dispositivo real se verifica: leitura de etiquetas DPD reais, passagem
entre câmaras, permissões, qualidade do OCR, remoção da foto temporária,
desempenho com centenas de encomendas e funcionamento sem rede.

Referência: [TESTING.md](TESTING.md).

## 12. Compilar e executar

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # só depois de mudar tabelas drift
flutter run --release        # telemóvel ligado; a câmara exige dispositivo físico
flutter build apk --release
```

- Android: ativar a depuração USB; `flutter devices` deve listar o telemóvel.
- iOS: exige um Xcode que suporte a versão de iOS do iPhone, uma equipa de
  assinatura e um bundle id único, e o Modo de programador no iPhone. Com uma
  conta gratuita a instalação expira ao fim de 7 dias.
- `lib/core/database/app_database.g.dart` está no repositório.

## 13. Limitações e trabalho pendente

| Área | Estado |
| --- | --- |
| Formato do código DPD | `%` aceite mas não confirmado em etiquetas reais |
| Extração | Por afinar com etiquetas DPD reais (ver SCANNING_WORKFLOW §4.7) |
| iOS | Build e assinatura por verificar; backups do iOS por excluir |
| Android release | Assinado com chaves de debug; application id ainda o do modelo |
| Encriptação | Adiada (SQLCipher recomendado antes de uso alargado) |
| Proximidade | Só distrito de Coimbra, linha reta; cobertura não medida com etiquetas reais |
| Localização | Textos inline, sem framework de tradução |
| Dados | Sem apagar uma encomenda isolada; retenção por decidir |
| Prédio reatribuído | Editar a morada depois volta a calcular o prédio e desfaz a reatribuição manual |

Lista completa: [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md).

## 14. Diagramas

Em [docs/diagrams/](diagrams/). Cada `.drawio.png` traz o diagrama embutido:
abre-se no draw.io e fica editável. O `.drawio` ao lado é a fonte.

| Diagrama | Mostra |
| --- | --- |
| [C4 nível 1 — contexto](diagrams/01-c4-contexto.drawio.png) | Estafeta, app e sistemas externos (etiqueta, telemóvel, ML Kit, OpenStreetMap) |
| [C4 nível 2 — contentores](diagrams/02-c4-contentores.drawio.png) | App, plugins, SQLite e dados geográficos no telemóvel; gerador na máquina de desenvolvimento |
| [C4 nível 3 — componentes](diagrams/03-c4-componentes.drawio.png) | Ecrãs/Cubits, serviços de domínio, adaptadores e plataforma, com dependências |
| [Arquitetura de alto nível](diagrams/04-arquitetura-alto-nivel.drawio.png) | Camadas e regra de dependência; composição em `di.dart` |
| [Arquitetura de baixo nível](diagrams/05-arquitetura-baixo-nivel.drawio.png) | Classes por funcionalidade × camada e dependências entre funcionalidades |
| [Fluxo de dados](diagrams/06-fluxo-de-dados.drawio.png) | Da etiqueta ao ecrã de grupos, com os armazenamentos (SQLite, registos, foto temporária, assets) |
| [Sequência de leitura](diagrams/07-sequencia-leitura.drawio.png) | Chamadas entre ecrã, Cubit, câmaras, OCR, extrator e repositórios |
| [Classes — domínio](diagrams/08-classes-dominio.drawio.png) | Parcel, ParcelDraft, Building, DeliveryBatch, ScanLog, validador, chave do prédio |
| [Classes — agrupamento](diagrams/09-classes-agrupamento.drawio.png) | DeliveryGroupingService, StreetPositions e a hierarquia AreaGroup → FloorGroup |
| [Classes — portas e adaptadores](diagrams/10-classes-portas-adaptadores.drawio.png) | Interfaces do domínio e implementações drift / plugins |
| [Classes — leitura e extração](diagrams/11-classes-leitura.drawio.png) | ScannerCubit, ScannerState, OcrResult, extratores, ExtractedParcelData |
| [Modelo de dados (ERD)](diagrams/12-modelo-dados-erd.drawio.png) | Tabelas SQLite v2, chaves, índices e regras de apagamento |
| [Máquinas de estados](diagrams/13-maquinas-de-estados.drawio.png) | Estados da encomenda e do leitor |
| [Fluxograma do agrupamento](diagrams/14-fluxograma-agrupamento.drawio.png) | Decisão da área de cada prédio e ordem de entrega |

Os diagramas descrevem o código em `main` à data da sua criação; ao mudar a
arquitetura, editar o `.drawio` correspondente e exportar de novo
(`drawio -x -f png -e -s 2 -o X.drawio.png X.drawio`).
