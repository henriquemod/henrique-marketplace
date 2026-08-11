# Evidência de staging e o comentário do Jira

Detalhe do Passo 6 do `SKILL.md`. Leia ao montar a seção `## 📁 Evidências` do PR e ao escrever o
comentário de report no ticket.

## Evidência de staging no PR

Vale quando o fix é verificável em dados. O acesso ao banco de staging é read-only — **nunca DML** —
e serve para dar ao revisor **entidades reais que ele consiga abrir na tela V2 de staging e ver o
comportamento novo**.

A regra de paridade que você provou no Passo 2 vira uma consulta. Se o ticket é "para usuário com
característica X o acesso passa a ser Y", busque no staging alguns IDs que satisfazem X e liste em
`## 📁 Evidências` os IDs com a rota `/admin/<slug>/<id>` de cada um — algo como *"Usuários 4821,
5093, 5110 em staging têm a característica X e evidenciam a mudança nesta tela"*.

Escolha 2–3 casos que exercitam o fix, de preferência incluindo uma fronteira: um que passa a ter o
comportamento e, se fizer sentido, um que continua sem — para o revisor ver que o gate discrimina
certo.

Fix que não mapeia para nenhuma entidade consultável (mudança puramente visual/textual sem estado
no banco): diga na seção que não há entidade para apontar e como validar na mão.

Na mesma seção entra o **manifesto do Passo 5b em texto**: o que cada print/saída prova e qual
degrau da cascata foi usado. Imagem não sobe para o GitHub — não existe API pública de upload de
anexo em comentário —, então o PR carrega o texto e aponta que os arquivos estão anexados no
ticket. Nunca invente URL de imagem nem prometa anexo que o PR não tem.

## Como escrever o comentário do Jira

É um **registro no histórico do ticket**, não uma resposta pessoal. Quem reportou em geral nem
acompanha o Jira — não trate por nome, não abra com "Oi/Olá <fulano>", não escreva "conforme você
pediu/reportou". Fale do ajuste, não de quem pediu: descreva o estado da tela ("o botão voltou a
aparecer"), não a pessoa.

O comentário conta **o que muda para quem usa a tela**, não como o código foi mexido — sem nome de
classe, arquivo, coluna de banco ou termo de framework; a parte técnica já está no PR. Português,
direto e impessoal, no tom de "resolvido, é isto que a tela faz agora". Inclua:

- **O que foi feito**, em uma ou duas frases de negócio: o que voltou a funcionar / o que foi
  ajustado, do ponto de vista da tela.
- **O que esperar na V2** agora (o comportamento que a pessoa vai encontrar), se ajudar a validar.
- **Divergência consciente**, se houver: quando a V2 ficou de propósito diferente do que o Nova
  fazia (ou do que o ticket pediu), explique em linguagem de produto *o que* muda e *por quê* — a
  defesa técnica fica no PR. Divergência sempre entra aqui, porque o PR é esquecido e o Jira é o
  histórico.
- **Pedido deferido ou achado que não é nosso** (Passo 3c), se houver: quando você recusou parte do
  pedido por contrariar regra de negócio, diga em linguagem de produto *o que não foi feito* e *por
  que* (a tela já está correta / mudar quebraria a regra). Quando a causa é uma alteração recente de
  outro time, registre o achado — o que mudou, quando e por quem — e deixe claro que segue para o
  time certo. É o registro que fecha essa parte do ticket sem virar pergunta.
- **Uma linha sobre os anexos**, dizendo o que cada um mostra em linguagem de produto ("print da
  tela em anexo com o botão de volta na linha"), nunca o caminho do arquivo. Se o Passo 5b voltou
  `PARCIAL` ou `NÃO PROVADO`, diga o que não deu para verificar e o motivo — é informação, não
  fracasso a esconder.
- **Link do PR** para quem quiser o detalhe técnico.

Exemplo de tom (não copie literalmente — adapte ao ticket):

> Ajuste aplicado ✅ — o botão de remover desconto voltou a aparecer em cada linha da aba
> **Descontos** na V2, como já existia na versão antiga. Ao remover, o desconto sai do contrato na
> hora e o saldo é recalculado. Em anexo, a tela antiga e a nova lado a lado mostrando o botão.
> Deixei em Review; PR técnico: <link>.
