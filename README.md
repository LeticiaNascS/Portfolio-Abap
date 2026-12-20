# Portfólio ABAP

Objetos ABAP que desenvolvi em um ambiente SAP S/4HANA 2023, versionados com abapGit.

Cada projeto tem um README dentro da sua própria pasta, com o problema que ele resolve, os objetos criados e as decisões de desenho.

## Sobre

Venho da área financeira. Trabalhei com contas a pagar e a receber e com rotinas fiscais e contábeis, usando SAP Business One como usuária final.

Hoje sou desenvolvedora de software em um dos maiores atacadistas do Centro-Oeste, onde construo soluções para a operação.

ABAP é a stack que venho somando a isso.

## Projetos

| # | Projeto | Módulo | Documentação |
|---|---|---|---|
| 1 | Relatório de partidas em aberto com controle de conferência | FI | [src/partidas](src/partidas) |
| 2 | Carga de pedidos de compra via BAPI | MM | [src/carga_po](src/carga_po) |

## Organização

O abapGit espelha a hierarquia de pacotes do SAP. Cada projeto é um subpacote, e cada subpacote vira uma pasta.

```
src/
├── package.devc.xml            pacote raiz
├── partidas/                   projeto 1
└── carga_po/                   projeto 2
```

O tipo de cada objeto está no nome do arquivo, não na pasta:

| Sufixo | Objeto |
|---|---|
| `.prog.abap` | programa executável |
| `.clas.abap` | classe |
| `.tabl.xml` | tabela transparente ou estrutura |
| `.ttyp.xml` | tipo de tabela |
| `.doma.xml` | domínio |
| `.dtel.xml` | elemento de dados |
| `.devc.xml` | pacote |

## Ambiente

- SAP S/4HANA 2023
- Versionamento com abapGit

## O que estes projetos demonstram

- Modelagem no Dicionário ABAP: domínio, elemento de dados, estrutura, tipo de tabela, tabela transparente
- Programação orientada a objetos: classes, visibilidade, atributos de instância e estáticos, eventos
- Classes de exceção próprias, com dados de contexto para diagnóstico
- Open SQL com join e leitura em tabela interna tipada
- Separação entre regra de negócio e apresentação: as classes não conhecem tela
- Integração via BAPI, com simulação, log persistido e controle de LUW
- Leitura de arquivo do frontend e conversão entre formato externo e interno
