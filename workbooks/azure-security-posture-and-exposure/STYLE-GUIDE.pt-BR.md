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

- Meta: até 500 caracteres por bloco. Acima disso: dividir em bullets ou mover para uma seção/aba dedicada (ex.: Referências), deixando um ponteiro curto no lugar.
- `Orientações = On` deve acrescentar contexto ao que já está visível — não deve dobrar a quantidade de texto na tela.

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
