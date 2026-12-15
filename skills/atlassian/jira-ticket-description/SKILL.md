---
name: jira-ticket-description
description: Write short, plain Jira ticket descriptions from research, notes, or analysis. Use when asked to write, fill in, or rewrite a ticket description. Use jira-acli for the Jira write itself.
license: MIT
metadata:
  author: Roy Hermens
  version: "1.0.0"
---

# Jira Ticket Description

Write a description that tells the implementer why the ticket exists and what to build. Nothing else.

## Workflow

1. Read the ticket with `jira-stream fetch --ticket KEY`. Note the summary and any existing description.
2. If a description exists, keep its content. Only rewrite it when the user asks.
3. Collect the facts from the conversation, notes, or code. Verify claims about the code before writing them.
4. Write the description in the language of the ticket summary. Default to Dutch.
5. Write it to Jira with [jira-acli](../jira-acli/SKILL.md), as ADF via `--description-file`. See [ADF template](references/adf-template.md).
6. Report the description text back to the user in a few lines.

## Structure

```text
<Probleem: 1–2 zinnen. Huidige situatie en waarom dat een probleem is.>

- <Actie 1>
- <Actie 2>

[Nog onderzoeken:
<Open vraag>]
```

- Use one opening paragraph and one bullet list. Add `Nog onderzoeken:` only for real open questions.
- Keep the list to 1–4 bullets. Each bullet is one action.
- Mention a dependency on another ticket only when the order is required.

## Content rules

- Keep one number that justifies the ticket, such as "tot ~3 minuten" or "tot 512 s". Drop percentiles, averages, and breakdowns.
- Give business context when it explains the impact, such as "Ponto werkt met pieken".
- Name exact identifiers in code marks: queue names, modules, functions, config keys.
- Describe what to build, not how to implement it. Leave env vars, method names, and test plans to the implementer.
- Do not add expected gains, "Resultaat", or "Winst" lines.
- Do not add hazards or caveats you inferred. Ask the user instead. Example: a cache TTL is unnecessary when data only changes through migrations that restart the service.
- Do not add sampling caveats, measurement method, or sources.
- Do not paste Mermaid or other diagram code. Jira does not render it. Ask the user to attach an image.

## Example

Too much:

> De processor draait met concurrency 1. Bij pieken wachten jobs tot ~3 minuten (p95 185 s).
> - Stel `concurrency` in.
> - Check of het Python-model parallelle requests verwerkt. Zo niet, dan levert dit max ~1,5× op.
> - Winst: wachttijd ÷ concurrency.

Right:

> De `transaction-categorization`-processor draait met concurrency 1 (BullMQ-default).
> Bij pieken wachten jobs tot ~3 minuten in de queue, en doordat Ponto met pieken werkt, heeft dit veel effect.
> - Stel `concurrency` in op de processor.
> - Leid de concurrency af van de Mongo `maxPoolSize`. Houd ruimte over voor de andere processors en de API.
