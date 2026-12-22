# session-toolkit

Every push to `main` is a release, because `plugin.json` has no `version`.

Before pushing, run both:

```
bash tests/test.sh
claude plugin validate .
```

Do not rename the plugin or the marketplace. If a plugin rename is unavoidable, add `renames`
to `.claude-plugin/marketplace.json`.

When `harvest.py` prints a new kind of text, pass it through `cut()`, or through `reply()` if it
answers a question. Add a test with a secret that no pattern recognizes, such as `barevalue1`.
