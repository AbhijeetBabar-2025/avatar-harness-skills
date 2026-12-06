# Contributing

## Run the checks

Run `make check` from this directory. It runs the lint step and the full test suite. The suite spends no
tokens and makes no network calls. It needs bash, jq, python3 and make (Claude Code optional, for manifest validation). Every change must leave `make check` passing.

## Adding a guard rule

Write the tests first. Add a must-block case that fails today and a must-allow case that shows the rule does not
over-block. Add both to the template tests, watch the must-block case fail, then change the guard until both pass.

## Skill format

The tests enforce these rules for every skill in `skills/`:
- The front-matter `name` equals the folder name.
- The `description` starts with `Use when` or `Use to`.
- `SKILL.md` is under 200 lines.

## Guide figures

Every figure added to the practices guide needs a source tag. Do not add a number without one.

## Secrets

Never commit `.env` files, keys, tokens or other secrets.
