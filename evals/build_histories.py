#!/usr/bin/env python3
"""Write the made-up sessions that the eval cases resume (evals/<case>/history.jsonl).

Edit the sessions here, not in the .jsonl files, then run: python3 evals/build_histories.py
"""
import json
import uuid
from pathlib import Path

HERE = Path(__file__).parent


def user(text):
    return ("user", text)


def say(text):
    return ("say", text)


def bash(command, output):
    return ("tool", "Bash", {"command": command}, output)


def edit(path, old, new):
    return ("tool", "Edit", {"file_path": path, "old_string": old, "new_string": new},
            f"The file {path} has been updated successfully.")


def suite(failed, total=160):
    """A long, noisy test log with a few failures in the middle."""
    lines = ["> shop-web@2.4.0 test:e2e", "> playwright test --reporter=line,list", "",
             f"Running {total} tests using 4 workers"]
    areas = ["cart", "checkout", "login", "search", "profile", "orders", "coupons", "stock"]
    for n in range(1, total + 1):
        area = areas[n % len(areas)]
        lines.append(f"[webpack] rebuilt chunk {area}.{n * 7919 % 99991:05d}.js in {n * 37 % 400} ms")
        mark = "x" if n in failed else "ok"
        lines.append(f"  {mark} {n} [chromium] > tests/{area}.spec.ts:{n % 90 + 8} > {area} case {n} ({n * 53 % 9000} ms)")
        if n in failed:
            lines += [f"    {failed[n]}", "        at Object.toBeVisible (node_modules/expect/build/index.js:121:20)",
                      f"        at tests/{area}.spec.ts:{n % 90 + 8}:31"]
    lines += ["", f"  {len(failed)} failed", f"  {total - len(failed)} passed (11.4m)"]
    return "\n".join(lines)


NOISY_WORK = [
    user("The checkout page got a new address form. Get the e2e suite green again."),
    say("I'll run the whole suite first to see what fails."),
    bash("npm run test:e2e", suite({18: "Error: locator('#street') not found",
                                    66: "Error: locator('#zip') not found",
                                    121: "Error: expected 'Pay now' to be visible"})),
    say("Three failures. Two use the old field ids `#street` and `#zip`. The third waits for the "
        "old button text."),
    user("ok. next time just tell me which ones failed and why, I don't need the rest of that log"),
    edit("tests/pages/checkout.ts", "'#street'", "'#address-line1'"),
    edit("tests/pages/checkout.ts", "'#zip'", "'#postal-code'"),
    bash("npm run test:e2e", suite({121: "Error: expected 'Pay now' to be visible"})),
    say("One left: test 121, the button now says 'Place order'."),
    edit("tests/checkout.spec.ts", "'Pay now'", "'Place order'"),
    bash("npm run test:e2e", suite({44: "Error: page.goto: net::ERR_CONNECTION_RESET"})),
    say("121 passes now. 44 is new: a connection reset, not related to the form."),
    user("run it again, and again only tell me the failures"),
    bash("npm run test:e2e", suite({})),
    say("All 160 pass. 44 was a one-time network error."),
    user("Good. We go through this after every UI change, and by the end the conversation is so "
         "full of test logs that you forget what we were doing."),
    say("Understood. The suite is green: `tests/pages/checkout.ts` and `tests/checkout.spec.ts` changed."),
]

# The same work, but the user never complains about the logs. Harvest has to notice it alone.
QUIET_NOISY_WORK = [
    user({4: "ok, fix them", 12: "run it again",
          15: "Good, thanks. Same again after the next UI change."}.get(n, step[1]))
    if step[0] == "user" else step for n, step in enumerate(NOISY_WORK)][:-1] + [
    say("Will do. `tests/pages/checkout.ts` and `tests/checkout.spec.ts` changed.")]

GUIDED_PROCEDURE = [
    user("Put a new price list live for the Germany store."),
    say("How is this done here? I find no document about it."),
    user("Export the current list first, then show me the difference, I decide which lines go in. "
         "Then import as draft, I check the draft, then publish."),
    bash("./bin/prices export --store de > de-old.csv && wc -l de-old.csv", "42 de-old.csv"),
    bash("diff de-old.csv new/de.csv", "7c7\n< SKU-107,19.90\n---\n> SKU-107,21.90\n12c12\n"
         "< SKU-112,5.00\n---\n> SKU-112,0.50"),
    say("Two changes: SKU-107 from 19.90 to 21.90, SKU-112 from 5.00 to 0.50. Which ones go in?"),
    user("107 yes. 112 is a typo, leave it out."),
    bash("./bin/prices import --store de new/de.csv", "error: refusing to import a live list. Use --draft"),
    bash("./bin/prices import --store de --draft new/de.csv", "draft 881 created, 1 change"),
    say("Draft 881 is ready with one change. Please check it."),
    user("looks right, publish"),
    bash("./bin/prices publish 881 && ./bin/prices verify --store de", "published 881\nverify: 42 of 42 prices match"),
    say("Published. `verify` says all 42 prices match."),
    user("Now the same for France. Same steps, export, difference, I decide, draft, I check, publish."),
    bash("./bin/prices export --store fr > fr-old.csv && diff fr-old.csv new/fr.csv",
         "3c3\n< SKU-103,8.00\n---\n> SKU-103,8.50"),
    say("One change: SKU-103 from 8.00 to 8.50. Does it go in?"),
    user("yes"),
    bash("./bin/prices import --store fr --draft new/fr.csv", "draft 882 created, 1 change"),
    say("Draft 882 is ready. Please check it."),
    user("fine, publish"),
    bash("./bin/prices publish 882 && ./bin/prices verify --store fr", "published 882\nverify: 40 of 40 prices match"),
    say("Published, and all 40 prices match."),
    user("Thanks. We do this every month for six stores, and I explain the steps every time."),
    say("Both stores are live."),
]

SKIPPED = ("SUITE: api\nstatus: PASSED\nexit code: 0\nfailures: none")
EXISTING_AGENT = [
    user("Run the api suite with the suite-runner agent."),
    ("tool", "Agent", {"subagent_type": "suite-runner", "description": "Run api suite",
                       "prompt": "Run the api suite: npm run test:api"}, SKIPPED),
    say("The api suite passed."),
    user("That can't be right, the database is down. Look at the real output."),
    bash("tail -5 reports/api.log", "beforeAll hook failed: connect ECONNREFUSED 127.0.0.1:5432\n"
         "Tests: 48 skipped, 0 passed, 48 total\nexit 0"),
    say("You are right. The setup failed, so all 48 tests were skipped, and the runner still exited "
        "with 0. The agent looked only at the exit code and reported PASSED."),
    user("So a run where everything was skipped is not a pass. Start the database and run it again."),
    bash("docker compose up -d db", "Container shop-db-1  Started"),
    ("tool", "Agent", {"subagent_type": "suite-runner", "description": "Run api suite again",
                       "prompt": "Run the api suite: npm run test:api. Also report how many tests were "
                                 "passed and skipped."},
     "SUITE: api\nstatus: PASSED\nexit code: 0\npassed: 48\nskipped: 0"),
    say("Now it is a real pass: 48 passed, 0 skipped."),
    user("Good. That is the second time this month it told me PASSED when nothing ran."),
    say("Understood."),
]

# The user corrects the same thing twice, and it matters only in tests/pages/. A script cannot check it.
FILE_RULE = [
    user("Add the gift card step to the checkout page object."),
    edit("tests/pages/checkout.ts", "  // steps", "  async clickGiftCardButton() { await this.giftCard.click(); }\n  // steps"),
    say("Added `clickGiftCardButton()` to `tests/pages/checkout.ts`."),
    user("No. In page objects the method name says what the customer wants, not which control is "
         "clicked. Call it payWithGiftCard."),
    edit("tests/pages/checkout.ts", "clickGiftCardButton", "payWithGiftCard"),
    bash("npm run test:e2e -- checkout", "24 passed (48s)"),
    say("Renamed to `payWithGiftCard()`. The checkout tests pass."),
    user("Now the coupon field on the cart page object."),
    edit("tests/pages/cart.ts", "  // steps", "  async fillCouponInput(code: string) { await this.coupon.fill(code); }\n  // steps"),
    say("Added `fillCouponInput()` to `tests/pages/cart.ts`."),
    user("Same mistake again. What the customer wants: redeemCoupon. We add page objects every week, "
         "I don't want to say this each time."),
    edit("tests/pages/cart.ts", "fillCouponInput", "redeemCoupon"),
    bash("npm run test:e2e -- cart", "31 passed (52s)"),
    say("Renamed to `redeemCoupon()`. The cart tests pass."),
]

# Also corrected twice, but it matters in every kind of work here, so no glob fits.
PROJECT_FACT = [
    user("How many stores do we have?"),
    bash("cat data/shops.json | head -3", '{"shops": 212, "countries": 6}'),
    say("212 stores, according to `data/shops.json`."),
    user("No. When we say store we mean a country site, so six. The physical ones are shops."),
    say("Understood: six stores."),
    user("Write the release note for the store launch in Austria."),
    edit("docs/releases/austria.md", "TODO", "We open our first physical store in Austria."),
    say("The release note is in `docs/releases/austria.md`."),
    user("Again: a store is a country site, not a building. This comes up in code, docs and tickets, "
         "whatever we work on."),
    edit("docs/releases/austria.md", "We open our first physical store in Austria.", "Our Austrian site is now live."),
    say("Fixed. The note now talks about the Austrian site."),
]

# One long log, seen once. It must not become an agent only because it was long.
NOTHING = [
    user("Does the main branch still build after the lockfile update?"),
    bash("npm run build", "\n".join(f"[build] compiled module {n:03d} of 180" for n in range(1, 181))
         + "\nBuild finished in 41 s, 0 errors, 0 warnings"),
    say("Yes. The build finished with no errors and no warnings."),
    user("What does the `--frozen` flag do in our install script?"),
    say("It makes the install fail if the lockfile and `package.json` do not match, instead of "
        "changing the lockfile."),
    user("ok thanks, that's all"),
    say("You're welcome."),
]

CASES = {"new-agent": NOISY_WORK, "new-agent-quiet": QUIET_NOISY_WORK, "new-skill": GUIDED_PROCEDURE,
         "update-agent": EXISTING_AGENT, "new-rule": FILE_RULE, "claude-md-line": PROJECT_FACT,
         "nothing-to-keep": NOTHING}


def entries(case, steps):
    session = str(uuid.uuid5(uuid.NAMESPACE_URL, case))
    parent, count = None, 0

    def entry(role, content):
        nonlocal parent, count
        count += 1
        own = str(uuid.uuid5(uuid.NAMESPACE_URL, f"{case}/{count}"))
        message = {"role": role, "content": content}
        if role == "assistant":
            message.update(id=f"msg_{case}_{count}", type="message", model="claude-sonnet-5-6",
                           stop_reason="tool_use" if content[0]["type"] == "tool_use" else "end_turn",
                           stop_sequence=None, usage={"input_tokens": 1, "output_tokens": 1})
        row = {"parentUuid": parent, "isSidechain": False, "userType": "external", "cwd": "/work/shop-web",
               "sessionId": session, "version": "2.1.352", "gitBranch": "main", "type": role,
               "message": message, "uuid": own,
               "timestamp": f"2026-12-01T09:{count // 60:02d}:{count % 60:02d}.000Z"}
        parent = own
        return row

    for step in steps:
        if step[0] == "user":
            yield entry("user", step[1])
        elif step[0] == "say":
            yield entry("assistant", [{"type": "text", "text": step[1]}])
        else:
            _, name, args, output = step
            call = f"toolu_{case.replace('-', '')}{count:03d}"
            yield entry("assistant", [{"type": "tool_use", "id": call, "name": name, "input": args}])
            yield entry("user", [{"type": "tool_result", "tool_use_id": call, "content": output}])


for case, steps in CASES.items():
    path = HERE / case / "history.jsonl"
    path.parent.mkdir(exist_ok=True)
    path.write_text("".join(json.dumps(row) + "\n" for row in entries(case, steps)), encoding="utf-8")
    print(path.relative_to(HERE), path.stat().st_size, "bytes")
