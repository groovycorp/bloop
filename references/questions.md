# Writing a question for a person

A question from `bin/qa ask` is read on the `/bloop:serve` Q&A page by someone who may know nothing about the code or the run. Often it is the product owner. Write it so that person decides in about a minute, without asking anyone what it means.

## The rules

1. **The decision first, then the recommendation.** The first line says what is being chosen and which option you recommend, with one reason. Readers scan the top and leave ([NN/g, inverted pyramid](https://www.nngroup.com/articles/inverted-pyramid/))
2. **Then just enough context.** Two or three sentences: the situation, what is blocked, why a person and not the agent must decide. A reader with no background cannot judge an option before this ([SCQA](https://managementconsulted.com/scqa-framework/))
3. **One sub-header per option, numbered.** `### 1. <label>`, the label word for word as in `--options`, its important words first. Readers often see only the first two words of a heading ([NN/g](https://www.nngroup.com/articles/first-2-words-a-signal-for-scanning/))
4. **The same five lines under every option, in the same order.** That is what makes options comparable. Give the option you do not recommend its strongest honest case ([MADR](https://adr.github.io/madr/))
5. **Consequences in the words of the customer and the business.** No file, service, table or function names. A term the reader may not know gets a few words of explanation in brackets ([GOV.UK](https://guidance.publishing.service.gov.uk/writing-to-gov-uk-standards/writing-guidelines/meet-user-needs/))
6. **Say how hard each option is to undo.** An easy undo can be decided fast. A hard one deserves care, and the reader should see which one this is
7. **Short.** Under 200 words without the diagram. At most 4 options. One idea per line, sentences under 20 words, active voice
8. **A diagram only when the options differ in flow**, meaning who gets what, in what order. Then one small mermaid diagram with business labels, right above the options. Skip it when the options differ in a number or a policy: a picture with nothing to show slows a newcomer down ([Mayer](https://u.osu.edu/multimedialearning/multimedia-learning-principles/)). `${CLAUDE_PLUGIN_ROOT}/references/diagram-rules.md` still applies

## The header

| Flag | What to write |
| --- | --- |
| `--title` | The decision in plain words, about 10 words, no code terms |
| `--options` | The labels, separated by `\|`, 2 to 4 words each. These are the answer buttons, and the chosen one is stored as the answer |
| `--recommended` | One of the labels, exactly. `bin/qa ask` refuses anything else |

Leave `--options` out only for an open question, such as a name or a number only the person knows. The body then says what kind of answer helps.

## The body

```markdown
**Decision:** <what is being chosen, in business words>. **We recommend 1**, because <one reason>.

**Why we're asking:** <the situation>. <what is blocked>. <why a person decides this>.

### 1. <label> (recommended)
- **Customer sees:** <what changes for the person using the product>
- **Business:** <money, effort, time>
- **Risk:** <what could go wrong, and who would notice>
- **Undo:** <easy or hard, and how>
- **Pick this if:** <what you must believe for this to be right>

### 2. <label>
<the same five lines>

**After you answer:** <what the run does next>. Or write your own answer.
```

## An example

~~~bash
"$CLAUDE_PLUGIN_ROOT/bin/qa" ask 2026-12-08-refunds --from plan \
  --title "Where should refunds for returned orders go?" \
  --options "Refund to card|Store credit" --recommended "Refund to card" <<'EOF'
**Decision:** where the money goes when a customer returns an order. **We recommend 1**, because customers expect it and it brings fewer complaints.

**Why we're asking:** Returns go live next week. The checkout can send the money either way. This is a business choice, not a technical one.

```mermaid
flowchart LR
  A[Customer returns an item] --> B{Refund}
  B -->|1| C[Money back on their card]
  B -->|2| D[Credit in their account] --> E[Spent in our shop]
```

### 1. Refund to card (recommended)
- **Customer sees:** the money back on their card in a few days.
- **Business:** the cash leaves the company.
- **Risk:** low. Most shops do this.
- **Undo:** easy. Store credit can be added later as an extra choice.
- **Pick this if:** trust matters more than keeping cash.

### 2. Store credit
- **Customer sees:** credit at once, usable only in this shop.
- **Business:** the cash stays, but unspent credit is money still owed.
- **Risk:** angry customers and card disputes (chargebacks, where the bank takes the money back).
- **Undo:** hard. Credit already given stays owed.
- **Pick this if:** cash is tight and customers come back often.

**After you answer:** we build that refund path and nothing else.
EOF
~~~

## Before you send it

* The first line names the decision and the recommendation
* Every label in `--options` has its `### N. <label>` heading, in the same order. `bin/qa ask` warns when one is missing
* No option mentions a file, a function or a table
* Every option says how hard it is to undo
