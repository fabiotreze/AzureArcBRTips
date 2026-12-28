# Guia de Estilo — Azure Security Posture and Exposure

Padrão interno de formatação deste workbook (não é uma diretriz oficial da Microsoft — nenhuma existe para a autoria de Workbooks; verificado contra 15 páginas do Microsoft Learn em 2026-12-26). Vale para todas as abas, nos dois idiomas.

## 1. Orçamento de tamanho (restrição rígida)

Workbooks do Azure têm limite de tamanho salvo de ~2 MB (erro HTTP 413 acima disso) — [confirmado](https://learn.microsoft.com/en-us/azure/azure-monitor/visualize/workbooks-limits#saved-size-limit). Arquivos atuais: PT-BR 1,72 MB (82%), EN 1,76 MB (84%) — ambos já próximos do teto.

- Medir o delta em bytes de cada mudança (antes vs. depois) antes de aplicar.
- Preferir alterar um item existente a duplicá-lo (ex.: não clonar uma query ARM inteira só para adicionar um filtro; buscar uma forma mais econômica primeiro).
- Meta: ficar abaixo de ~90% do limite (~1,9 MB), com margem para mudanças futuras.

## 2. Tiles numéricas (`visualization: "tiles"`, formatter 12 "Big Number")

- Sempre definir `min` e `max` explícitos em `formatOptions`. Sem eles, a barra é escalada em relação às outras linhas da mesma renderização — um valor baixo ao lado de um alto fica invisível.
- Usar paleta em gradiente (`greenRed` quando mais = pior, `redGreen` quando mais = melhor), nunca `"blue"` fixo.
- `thresholdsGrid` com nomes de cor simples (`"orange"`, `"green"`) **não tem efeito visual** nesse formatter — confirmado empiricamente. Não usar aqui; usar `min`/`max` + paleta em gradiente no lugar.
- Definir o `max` por métrica com base nos valores observados e alguma folga, nunca um número único copiado entre tiles sem relação.

## 3. Títulos de tile/query (`content.title`)

- Conteúdo: "o quê · navegação curta" (ex.: `ver Seção → Painel`). Meta: até 100 caracteres.
- Nunca embutir estado de seleção dinâmica (`{SelX}`) ou instrução de interação ("clique para limpar") no título — mover para uma nota markdown separada abaixo, com visibilidade condicional ao parâmetro de seleção (padrão já usado em `sel_iacusto`).

## 4. Separadores

- `·` — separador neutro dentro da mesma frase/título (convenção dominante: 302 usos já neste workbook).
- `→` — só para navegação ("ver Seção → Painel").
- `:` — rótulo/código (`SE:01`) ou introdução de valor ("Selecionado:").
- `—` (travessão) — não usar como separador geral (só 9 usos inconsistentes encontrados); substituir por `·`.

## 5. Texto informativo (notas markdown, avisos)

- Limite: 500 caracteres por bloco Markdown, incluindo links e quebras de linha. Divida textos maiores em tópicos ou mova-os para uma seção dedicada com uma indicação curta.
- `Orientações = On` deve acrescentar contexto ao que já está visível — não deve dobrar a quantidade de texto na tela.

### Exceções

O teste de padrão confere esta lista com a edição em português. Se um bloco for removido ou reduzido a 500 caracteres ou menos, retire sua linha.

| Nome do item | Motivo para manter o bloco completo |
|---|---|
| `perguntas_onde_responder` | Tabela comparativa de seis fontes com escopo, evidência, navegação e notas de interpretação. |
| `waf_legend` | Tabela de referência dos 12 códigos WAF Security, sua cobertura e onde encontrá-los. |
| `orientacao_s_8_1_azure_policy` | Explica juntos Deny e DenyAction, modos de imposição, denominador da conformidade e limites de cobertura do VM insights. |
| `m8_3_fonte_arm` | Procedimento ARM de leitura com comando copiável, paginação, respostas vazias e erros, e uma referência. |
| `orientacao_s_2_3_key_vault_auditing` | Distingue avaliação do Defender, configuração ARM e logs recebidos, com cinco links de referência. |
| `h_12_api_grants_on` | Endpoints copiáveis e diferenças entre permissões de aplicativo e delegadas, com paginação e limites de autorização. |
| `cr1_n_on` | Padrões literais de função, limite da inspeção e por que exclusões e acesso efetivo exigem revisão separada. |
| `h_idp_on` | Distingue risco de usuário de risco de entrada e explica o filtro de tempo e os limites de exportação e retenção. |
| `h_17_on` | Limiar do sinal de entrada, interpretação da consulta vinculada e limites da fonte, com quatro referências. |
| `h_3_8_on` | Separa alcance observado, anomalias e evidência de controle, com limites sobre o que conexões e bloqueios demonstram. |
| `kql_dns_copiavel` | Trecho completo de KQL de DNS para copiar. |
| `orientacao_s_platform_services_app_service_function_a` | Escopo do inventário de certificados, limites de origem e vínculo, com cinco referências. |
| `kql_bits_copiavel` | Trecho completo de KQL de BITS para copiar. |
| `guia_ativa_remediation` | Duas tabelas de referência distinguem os rótulos de leitura dos sinais nativos de cada fonte. |
| `rodape_referencias` | Avisos obrigatórios de IA e independência com texto fixo, mais os links de aviso legal, guia e histórico. |

## 6. Negrito

- Negrito só nas 1-3 palavras-chave de uma frase, nunca num título ou frase inteira.

## Checklist de revisão antes de considerar qualquer mudança concluída

1. JSON alterado + testado ao vivo no portal.
2. Delta de tamanho em bytes medido (Regra 1).
3. CHANGELOG atualizado (bilíngue, com bump de versão).
4. README / REFERENCE-MODEL / REFERENCES revisados — atualizados se a mudança afeta o que já está escrito neles.
5. Template ARM ressincronizado (quando aplicável).
6. Suite de testes automatizados passando.
7. Commit + PR.
