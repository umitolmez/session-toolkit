# session-toolkit

Users get an update only when `version` in `.claude-plugin/plugin.json` goes up. Raise it in every
pull request that changes what users get (`skills/`, `plugin.json`): patch for a fix, minor for new
behavior, major for a change that breaks how it is used. A change to only tests, evals or docs
needs no new version. Do not add `version` to `marketplace.json`: one place is enough.

Before pushing, run both:

```
bash tests/test.sh
claude plugin validate .
```

Do not rename the plugin or the marketplace. If a plugin rename is unavoidable, add `renames`
to `.claude-plugin/marketplace.json`.

When `harvest.py` prints a new kind of text, pass it through `cut()`, or through `reply()` if it
answers a question. Add a test with a secret that no pattern recognizes, such as `barevalue1`.

The website is `site/`: plain HTML, no build step, deployed by `pages.yml` on every push to `main`.
`site/index.html` and `site/tr/index.html` have the same structure, so change both. When behavior in
`SKILL.md` or the README changes, check that the website still says the same.
