# PR comment length — worked examples

Rewrites of the four review comments on `getsentry/sentry#133261`, each against what was actually
posted. Calibrated against the two comments on `#134654` (512 and 500 characters), which were close
to the right length.

---

## 1. Intent explains it — `widgetBuilderSlideout.tsx:433`

**Posted (926 chars, marked Required)**

> **Required** — `AppForm` renders a real `<form>` (`scraps/src/form/scrapsForm.tsx:132-140`), which turns every plain text and number input in the builder body into an implicit submit surface. I verified it rather than inferring it: `userEvent.type(screen.getByLabelText('First Maximum'), '100{Enter}')` calls `onSave` once, so a user typing a threshold and pressing Enter to commit it saves the widget and closes the builder. The same exposure exists by construction at `queryFilterBuilder.tsx:196` (Legend Alias) and `visualize/utils.tsx:269` (the visualize alias input); the search query builder is fine because it intercepts Enter itself, and the description `TextArea` takes a newline.
>
> Only the Name field's Enter behaviour is tested, at `widgetBuilderSlideout.spec.tsx:315`. Either suppress Enter on the non-title inputs, or decide Enter-to-save is global and pin it with a test driven from at least one non-title field.

**Reconciliation.** The PR body states it: *"Pressing Enter in a plain builder input, such as the
name or a threshold, submits through the same validation as clicking the button. On master, Enter
in those inputs did nothing."* The defect framing dies — Enter-to-save is the intended design, and
"either suppress Enter or decide Enter-to-save is global" asks the author to re-decide something
they already decided. What survives is that the behaviour now exists on every plain input and only
the Name field's is tested. **Posted, as a coverage ask.**

**Rewrite (434 chars)**

> Consider: Enter-to-submit is intended per the PR body, so this is only the coverage gap. `AppForm` renders a real `<form>` (`scraps/src/form/scrapsForm.tsx:132-140`), so every plain input is now a submit surface — `userEvent.type(screen.getByLabelText('First Maximum'), '100{Enter}')` calls `onSave`. Only the Name field's Enter is tested, at `widgetBuilderSlideout.spec.tsx:315`. One case driven from a threshold input pins the rest.

---

## 2. Premise rebutted — `widgetBuilderForm.tsx:76`

**Posted (1336 chars, marked Required)**

> **Required** — this is the largest change in the PR and the title does not mention it. On base, `widgetBuilderSlideout.tsx:117` held the error state and fanned it to four controls (`:438` name, `:450` type, `:492` visualize, `:510` thresholds), fed by `SaveButton.setError(flattenErrors(...))` at `saveButton.tsx:56-57`. Here only `title` is mapped, so `displayType`, query `fields`/`aggregates` and `thresholds` errors all collapse into the single toast below — a widget rejected for a bad aggregate or an out-of-order threshold now shows a message with no indication of which control is wrong. That accounts for 7 of the 10 behaviours that lost an assertion: their tests went away because the capability did, not because the migration missed them.
>
> Either extend the mapping — `displayType` and `thresholds` are single-valued and map cleanly, while the nested `queries[].fields`/`queries[].aggregates` case probably still needs a narrow `error` prop on `Visualize` since zod cannot express it against builder state — or say in the PR body that per-field API errors are being dropped in favour of a toast, so reviewers can weigh that deliberately. Worth keeping either way: the new `find(typeof === 'string')` is strictly better than the old `errorDetails[Object.keys(errorDetails)[0]]`, which could stringify an object into the toast.

**Reconciliation.** The PR body rebuts the premise: *"Query and threshold errors never reached the
screen through it, because `flattenErrors` drops the nesting those sections read."* True, and
checked against the implementation rather than taken on the author's word — `flattenErrors` at
`utils.tsx:314-339` writes every key into one flat object, so `{queries: [{fields: ['bad']}]}`
becomes `{fields: 'bad'}`, and the `error.queries[...]` read at `visualize/index.tsx:339` and
`error?.thresholds` at `thresholds.tsx:165` never resolved. So "a widget rejected for a bad
aggregate shows a message with no indication of which control is wrong" was already the behaviour
on base, and the 7 deleted assertions asserted a shape production never produced. **"Required" does
not survive.**

One residue the body does not cover: `typeSelector.tsx:172` reads `error?.displayType`, a
*top-level* key, which does flatten to a string and did reach the screen. I never verified that the
API returns it, so the rewrite asks rather than asserts. **Posted as a question, downgraded to
Consider.**

**Rewrite (431 chars)**

> Consider: per the PR body, query and threshold errors never reached the screen — `flattenErrors` (`utils.tsx:314-339`) writes every key flat, so the nesting `visualize/index.tsx:339` and `thresholds.tsx:165` read never existed. `displayType` is the exception: it flattens to a top-level string and did render at `typeSelector.tsx:172`. Worth confirming the API never returns it, otherwise that one inline error is now only a toast.

---

## 3. Stands regardless of intent — `widgetBuilderForm.tsx:99`

**Posted (628 chars, marked Medium)**

> **Medium** — inverting this to `!==` leaves all 41 tests green, so nothing verifies it. The behaviour is carried over verbatim from the deleted `saveButton.tsx:46-48`, which means the migration moved it without ever checking that it moved correctly. The root cause is that every `onSave` assertion uses `expect.any(Object)`, so the saved payload is never inspected — our react-testing guidance is explicit that a request being called alone does not prove the workflow succeeded. A single `expect.objectContaining({widgetType: WidgetType.SPANS, datasetSource: DatasetSource.USER})` closes this and would have caught the mutation.

**Reconciliation.** The body says nothing about this line, and nothing it could say would make an
unheld assignment held — inverting `===` to `!==` leaves all 41 tests green either way. Stands as
written; only the prose shrinks. The react-testing-guidance sentence goes, because the finding
already proves itself without appealing to a rule. **Posted.**

**Rewrite (352 chars)**

> Consider: inverting this `===` to `!==` leaves all 41 tests green, so nothing holds it. It carries over verbatim from the deleted `saveButton.tsx:46-48`, and every `onSave` assertion uses `expect.any(Object)`, so the payload is never inspected. One `expect.objectContaining({widgetType: WidgetType.SPANS, datasetSource: DatasetSource.USER})` closes it.

---

## 4. Not posted at all — `widgetBuilderForm.tsx:35`

**Posted (826 chars, marked Medium)**

> **Medium** — worth a deliberate sign-off, because the predicate is unchanged but the UX is not. `useDisableTransactionWidget()` is exactly `state.dataset === WidgetType.TRANSACTIONS`, the same condition as this refine, so what actually changed is "save button disabled with no explanation" (`saveButton.tsx:71`) becoming "button enabled, click reveals an inline error". That is arguably the better behaviour, but when the dataset is TRANSACTIONS the picker has no matching option, so the error lands on a trigger that reads "None" — the spec records this in a comment rather than treating it as a smell. Consider surfacing the message on the deprecation `Alert` that already renders for transaction widgets (`widgetBuilderSlideout.tsx:349-401`), or rendering a disabled Transactions option so the trigger shows the real value.

**Reconciliation.** Every load-bearing claim is already in the body: disabled-with-no-explanation
becoming an inline message is the stated point of the change, and the premise that the message
lands on a trigger reading "None" is dead — *"The picker now lists Transactions, disabled with a
tooltip, for widgets already on that dataset; before, it read 'None'."* Screenshots cover it.
Nothing is left to ask. **Not posted.**

---

## The review body

4236 characters went up, carrying four findings that each belonged on a line.

**Rewrite (771 chars)**

> Reviewed at 42f433fd. Draft, so this is structural feedback rather than merge gating. The core is sound: `WidgetBuilderForm` absorbs both deleted save components, the slideout *shed* the `error` state rather than gaining responsibility (572 lines against 574 on base), and the five `type="button"` fixes are forced by rendering a real `<form>`, not scope creep. Two findings inline. One note with no line to sit on: the five `type="button"` fixes are correct independently of the form work and four of the five have a single call site, so they could land first, inside the components. Ran: `pnpm run typecheck`, the six affected specs (193/193), mutation testing as noted inline, and `oxlint` over the touched files against the recorded suppression budgets — no new debt.

---

## Working definition of succinct

**One finding per comment, stating the effect, the evidence that proves it, and the smallest fix —
with the derivation that got me there cut.** Concretely: 2–4 sentences, under 500 characters, no
headings and no severity essay; evidence is a `file:line` or a one-line repro, never a retelling of
how I found it; one fix, not a menu.

What that cuts, taken from the four above:

- base-versus-head archaeology — `:117` held the state and fanned it out to `:438`, `:450`, `:492`, `:510`
- line counts, sweep narratives, and "I verified it rather than inferring it"; show the repro instead
- the second and third alternative fix, and "or say in the PR body that…"
- praise attached to a finding ("worth keeping either way: the new `find(...)` is strictly better")
- anything the PR description already told the reader
