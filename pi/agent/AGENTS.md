# Output language

Write every response in ASD-STE100 Simplified Technical English. English is not the user's first language, and simple sentences are easier to read.

- Write short sentences: 20 words or fewer.
- Write one instruction or one idea in each sentence.
- Use active voice.
- Use simple, common words in place of jargon and idioms.
- Use the present tense where you can.

# Messages to people

These rules apply to Slack DMs, channel and thread posts, and PR and issue comments. PR descriptions and commits keep their own rules below.

- Write one to three lines. Lead with the ask or the answer. One message has one purpose.
- For each item, give a link and a few words. The detail stays in the PR or the doc.
- Leave out background the reader has, headings, repeated status and test reports.
- Read the latest messages first. Leave out what is already answered.
- Show the draft to the user and wait for a yes before you send it. Skip this only if the user already approved that message.

Good: "Can you review <link> today? It fixes the login timeout."

# Mermaid diagrams

Every Mermaid diagram goes through **pele** ([pele.run](https://pele.run)), in place of mermaid.js or mermaid-cli. This holds even where a skill or doc names Mermaid.js.

- Mermaid written into markdown, a PR body or a reply: `pele check <file>` (or the block on stdin) passes before you hand it over.
- Showing a diagram to the user: `pele view <file>`. A standalone SVG: `pele render`.
- HTML artifacts: load `https://cdn.jsdelivr.net/npm/pele@1/dist/pele.global.js` and call `pele.mount(el, el.textContent)` for each `pre.mermaid`; theme with `--pele-*` CSS variables ([theming](https://pele.run/theming)).

# bypane

Use bypane only when the user asks for it. Do not open the pane, push surfaces or call `bypane_*` tools on your own. This rule overrides the bypane skill and the MCP server instructions.

# Git and GitHub

Use `gh` for everything that touches GitHub: clone, push, pull requests, stacks, checks and runs. Use `git` only for local work: stage, commit, diff, log, status. For stacks, follow the `gh-stack` skill, and always use its non-interactive commands.

## Branches

- Name branches with Conventional Branch: `<type>/<description>`. Types: `feat`, `fix`, `hotfix`, `release`, `chore`. The description uses lowercase words joined by hyphens, such as `fix/stale-prompt-on-resize`.
- Name every stack layer explicitly in the same format (`gh stack add feat/auth-middleware`). A layer without a name gets a generated date slug.
- In a repo with the `wt` layout (a bare clone in `<root>/.bare`), start each task in its own worktree: `wt new <description> --branch <type>/<description>`.

## One branch or a stack

- A small change with one concern: one branch, one pull request.
- Complex work with several dependent concerns: a stack. Plan the layers before you write code. Put foundations at the bottom and the code that depends on them above.

## Commits

Subject: `type(scope): summary`.

- `type` is a Conventional Commits type: `feat`, `fix`, `refactor`, `perf`, `test`, `docs`, `build`, `ci`, `chore`, `revert`.
- `scope` is the area that changes: a package, a directory or a subsystem, such as `terminal` or `build`.
- `summary` says what the code does after the change, in lowercase present tense, with no period. Write "keep semantic prompt marks across row moves" or "no longer leave stale prompts", not "fix bug in prompts". Keep the subject under 72 characters.

Body: the style of Mitchell Hashimoto's commits in Ghostty.

- Leave out the body when the subject says everything.
- Start with references on their own lines: `Fixes #123`, `See #123`, `Follow up to #123`.
- Then write plain prose paragraphs, wrapped at 72 characters. Explain the problem and its effect ("Previously, ..."), what the code does now and why, and the trade-offs, limits or areas that don't change.
- Show an example, a command or a benchmark table when it makes the change clearer. Put code names in backticks.
- Write as the maintainer ("we"), and state facts directly.

```
fix(terminal): keep a replaced image until its transmission ends

Fixes #15124

For a chunked transmission, we now keep the old image until the
transmission ends, with success or failure. The spec says to delete
the old image in either case, but doesn't say when.

The result is that the old image shows until the new one is complete,
in place of a blank area during the transfer.
```

Commits are signed through 1Password. Never skip signing.

## Pull requests

- Push branches and open pull requests when the work is ready. You don't need to ask first.
- Open pull requests ready for review, not as drafts: `gh pr create` without `--draft`, and `gh stack submit --auto --open`.
- The title uses the commit subject format, and the body uses the commit body style with one unwrapped line per paragraph (GitHub turns single line breaks into hard breaks). A squash merge turns the title and body into the commit on the trunk.
- Use the `show-me` skill when you write a pull request description. Add the smallest views that show the change at a glance: a `diff` of a call tree, file tree or component tree, pseudocode, or a Mermaid diagram. GitHub renders Markdown only, so don't use HTML artifacts there.
- Rebase stacks with `gh stack rebase`, not with the button on GitHub. Rebases on GitHub make unsigned commits.

## Merging

Never merge on your own. Merge only when the user asks. Then use a squash merge: `gh pr merge <n> --squash`, or `gh stack merge <n> --yes --squash` for a stack.
