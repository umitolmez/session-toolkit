# session-toolkit

Every push to `main` is a release, because `plugin.json` has no `version`.

Before pushing, run both:

```
bash tests/test.sh
claude plugin validate .
```

Do not rename the plugin or the marketplace. If a plugin rename is unavoidable, add `renames`
to `.claude-plugin/marketplace.json`.
