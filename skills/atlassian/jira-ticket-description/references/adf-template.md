# ADF template

Write the description as an Atlassian Document Format (ADF) JSON file. Then run:

```bash
acli jira workitem edit --key KEY --description-file description.json --yes
```

Minimal structure: one paragraph, one bullet list, inline code marks.

```json
{
  "type": "doc",
  "version": 1,
  "content": [
    {
      "type": "paragraph",
      "content": [
        { "type": "text", "text": "De " },
        { "type": "text", "text": "counterpart-identification", "marks": [{ "type": "code" }] },
        { "type": "text", "text": "-processor draait met concurrency 1." }
      ]
    },
    {
      "type": "bulletList",
      "content": [
        {
          "type": "listItem",
          "content": [
            { "type": "paragraph", "content": [{ "type": "text", "text": "Stel concurrency in op de processor." }] }
          ]
        }
      ]
    }
  ]
}
```

- Use `{ "type": "hardBreak" }` inside a paragraph for a line break.
- Write the file to a temporary directory, not the repository.
