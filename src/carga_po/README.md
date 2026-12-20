
# Carga de pedidos de compra via BAPI

Módulo MM. Pacote `ZPORTFOLIO_LET_CARGA_PO`.

## O problema

A criação de pedidos pela ME21N atende o dia a dia, mas não atende volume.

Isso aparece em dois momentos. Na migração de um sistema legado, quando a carteira de pedidos em aberto precisa existir no SAP no dia da virada. E na rotina, quando uma área recebe uma lista grande do fornecedor e precisa transformá-la em pedidos.

Nos dois casos a digitação manual é lenta e introduz erros que só aparecem depois, com o pedido já gravado.

## O que o programa faz

Lê um arquivo texto, valida cada linha, agrupa as linhas em pedidos, cria cada pedido pela `BAPI_PO_CREATE1` e grava o resultado em tabela de log.

A tela de seleção tem dois campos: o caminho do arquivo, com busca pelo F4, e um checkbox de simulação marcado por padrão. Com a simulação ligada, a BAPI valida tudo e descarta o resultado.

É assim que se roda carga: simula, devolve o log de erros para quem montou o arquivo corrigir, repete até zerar, e só então roda valendo.

## O layout do arquivo


| Pos | Campo | Tipo | Tam | Exemplo |
|---|---|---|---|---|
| 1 | Referência de agrupamento | CHAR | 10 | `001` |
| 2 | Tipo de documento | CHAR | 4 | `NB` |
| 3 | Fornecedor | CHAR | 10 | `17300001` |
| 4 | Organização de compras | CHAR | 4 | `1710` |
| 5 | Grupo de compradores | CHAR | 3 | `001` |
| 6 | Empresa | CHAR | 4 | `1710` |
| 7 | Material | CHAR | 40 | `TG11` |
| 8 | Quantidade | NUM | 13,3 | `10` |
| 9 | Unidade de medida | CHAR | 3 | `PC` |
| 10 | Centro | CHAR | 4 | `1710` |

Exemplo com dois pedidos, o primeiro com dois itens:

```
001;NB;17300001;1710;001;1710;TG11;10;PC;1710
001;NB;17300001;1710;001;1710;TG11;5;PC;1710
002;NB;17300001;1710;001;1710;TG11;20;PC;1710
```

## Como cabeçalho e item convivem num arquivo plano

Um pedido tem um cabeçalho e N itens. Fornecedor, empresa e organização de compras são do cabeçalho; material, quantidade e centro são do item. Num arquivo com uma linha por item, nada diz onde um pedido termina e outro começa.

A primeira coluna resolve isso. É uma referência que só existe dentro do arquivo: linhas com a mesma referência viram um pedido. Os campos de cabeçalho se repetem em todas as linhas do grupo e o programa lê os da primeira.

Essa referência não é o número do pedido. O número é gerado pelo SAP e volta no log.

## Objetos

| Objeto | Tipo | Transação | Função |
|---|---|---|---|
| `ZLET_S_CARGA_PO` | Estrutura | SE11 | uma linha do arquivo, já com tipos SAP |
| `ZLET_TT_CARGA_PO` | Tipo de tabela | SE11 | o arquivo inteiro em memória |
| `ZLET_LOG_PO` | Tabela transparente | SE11 | log de cada carga |
| `ZCX_LET_CARGA` | Classe de exceção | SE24 | linha inválida, com número da linha e motivo |
| `ZCL_LET_CARGA_PO` | Classe | SE24 | leitura, validação, agrupamento, BAPI e log |
| `Z_LETICIA_CARGA_PO` | Programa executável | SE38 | tela de seleção, modo simulação e ALV |

## Estrutura de `ZLET_LOG_PO`

| Campo | Chave | Conteúdo |
|---|---|---|
| `MANDT` | sim | mandante |
| `DATA_CARGA` | sim | data |
| `HORA_CARGA` | sim | hora |
| `REF` | sim | referência no arquivo |
| `ARQUIVO` | | caminho do arquivo lido |
| `EBELN` | | pedido criado |
| `STATUS` | | S sucesso, E erro |
| `MENSAGEM` | | retorno da BAPI |
| `USUARIO` | | quem rodou |

## Decisões de desenho

**A classe não conhece tela.** `ZCL_LET_CARGA_PO` devolve a tabela de log. Quem monta o ALV é o programa.

**Modo simulação.** A `BAPI_PO_CREATE1` tem o parâmetro `TESTRUN`. Ligado, ela percorre toda a validação e descarta o resultado. O programa expõe isso como checkbox, marcado por padrão.

**O log fica em tabela, não só na tela.** Carga roda uma vez e o resultado precisa sobreviver ao fechamento da janela. Quem rodou, quando, com qual arquivo, qual pedido saiu e qual erro apareceu ficam gravados. Em simulação não grava, porque simulação não altera o sistema.

**Todas as mensagens de erro, não só a primeira.** A BAPI costuma devolver a causa seguida de um resumo genérico. Guardar só a primeira às vezes guarda só o resumo. O log concatena todas.

**Formato externo e formato interno.** O que o usuário digita não é o que o banco guarda. Fornecedor vem no arquivo sem zeros à esquerda e passa por conversão ALPHA. Unidade de medida vem como `PC`, mas a chave interna pode ser outra, e a conversão é feita pela `CONVERSION_EXIT_CUNIT_INPUT`. Sem isso a BAPI trata a unidade como diferente da unidade base do material e pede fator de conversão.

**Validação antes da BAPI.** Número de colunas e quantidade numérica são verificados na leitura. Arquivo mal formado é apontado com o número da linha, pela `ZCX_LET_CARGA`, em vez de virar dump no meio da carga.

**Agrupamento com `LOOP AT ... GROUP BY`.** A alternativa clássica é `AT NEW`, que exige a tabela ordenada e preenche com asterisco os campos à direita do nível de controle. O `GROUP BY` agrupa linhas não adjacentes e não altera o conteúdo.

**A BAPI não grava sozinha.** Ela monta o documento e devolve. A persistência depende do `BAPI_TRANSACTION_COMMIT` explícito. Em caso de erro, `BAPI_TRANSACTION_ROLLBACK` antes de seguir para o próximo pedido, para que uma falha não contamine o pedido seguinte.

## Transações utilizadas

SE11, SE24, SE38, SE21, SE16, ME21N, ME23N, OMSF

