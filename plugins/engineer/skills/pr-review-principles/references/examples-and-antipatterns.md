# Reply wording and worked rounds

## Reply wording

| Rule                                        | Fails                                                                      | Holds                                                     |
| ------------------------------------------- | -------------------------------------------------------------------------- | --------------------------------------------------------- |
| Plain verbs, real file and line             | "Refatorei para garantir que a validação seja tratada de forma apropriada" | "Movi a validação pro `StoreDriverRequest`"               |
| Disagreement is a question with evidence    | "No, I'm not going to do that"                                             | "Fui de X por causa de Y — tem um caso que eu não cobri?" |
| Say what changed, nothing before it         | "You're absolutely right! Great catch." + a paragraph                      | "**Done** — `Rule::unique` no `driver_id`."               |
| Answer what the comment meant, not its tone | matching a sharp remark with a defence                                     | the one line the remark was asking for                    |
| Match language and register                 | a three-paragraph English answer to a one-line pt-BR remark                | one line, pt-BR                                           |

## Examples

**CodeRabbit round on a PR with CODEOWNERS.** Fetch finds 9 threads. Six are approval, coverage, and Renovate notices — discarded, never mentioned. Three survive: missing `Rule::unique` matching a sibling FormRequest (**apply**), "extract this into a service" (**disagree** — 40-line class, pattern does not exist here), and an N+1 on a 12-row page (**defer**, ticketed). Apply the fix, run `pest --filter=DriverStore`, and commit; then react `+1`/`-1`, post one factual line per thread (citing the commit SHA for the fix), resolve the bot threads, and push. Four-line report.

**A colleague asks a question.** `question` on line 88, no change asked. Verdict **answer**. Draft reply, get approval, post — no reaction, no resolve, no code changes. Report states exactly that.

**"Não entendi esse cálculo."** **Apply**, not answer. Rename the two unclear variables and add a one-line why-comment for the rounding. Reply in one sentence pointing to the change; leave the thread open for the reviewer to close.

## Sources

- [Google eng-practices — handling comments](https://google.github.io/eng-practices/review/developer/handling-comments.html) (fix unclear code in code; frame disagreements as evidence-backed questions)
- [Graphite — resolving comments and conversations](https://graphite.com/guides/resolving-comments-conversations-github) (low bot signal-to-noise; reviewer owns thread resolution)
