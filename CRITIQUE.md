# Codebase Critique

These all turned up while I was working on the three tickets rather than in a
separate pass over the codebase, so I have noted where each one came from. Some
are things I had to read past to do the ticket, some I only noticed because my
own change bumped into them.

Where a ticket already fixed something I have said so. The rest I left alone
because it sat outside what the ticket asked for, and folding unrelated changes
into a bug fix makes the fix harder to review.

The four I would look at first:

1. Two tests assert that invalid data is accepted, and they pass.
2. Editing an expense's category silently does nothing.
3. Deleting a category would delete every expense in it.
4. The API accepts negative amounts and empty descriptions.

## Validation

I was in `expense.rb` adding the date validation for BONUS-001 when I noticed
there were no others. `amount` and `description` have none at all, and the
`null: false` columns stop NULL but not `""` or `-100.00`. A negative amount
saves without complaint and then subtracts from the monthly total, so the figure
on the calendar is wrong with nothing to say why. Two lines seem to cover it:

```ruby
validates :description, presence: true
validates :amount, numericality: { greater_than: 0 }
```

I did not add them, since BONUS-001 was specifically about dates and I did not
want to widen that PR.

Reading through `spec/requests/api/expenses_spec.rb` to add my own request spec,
I found there are already tests for this and they assert the opposite. Lines
137-170 are a context named "with invalid parameters" whose two examples both
assert `change(Expense, :count).by(1)` and `have_http_status(:created)`. They
pass.

This was the one that surprised me most. A failing test at least tells you
something is wrong, but a green test named "invalid parameters" that asserts the
invalid thing was accepted seems to say the opposite, and the suite reports
itself as healthy either way. Anyone adding the two validations above would
watch these go red and might reasonably think they had caused it. I would want
to check the history before changing them, in case there was a reason, but I
think both should expect a 422 in the same PR that adds the validations.

## Editing an expense's category does nothing

I was in `services/api.ts` for FEATURE-001, adding the error handling that lets
the server's validation message reach the form, and `updateExpense` was right
below the function I was changing. It sends the category as a name (line 125),
and the controller permits `category_id` rather than `category`
(`app/controllers/api/expenses_controller.rb:56`), so strong parameters drop it
and the request still comes back 200.

I checked against the running app with one request that changed the description
and the category together, to be sure the whole update was not just being
ignored:

```
PUT  {"amount":"99.99","description":"description DID change","category":"Bills"}
200  {"amount":99.99,  "description":"description DID change","category":"Food"}
```

The description changed, the amount changed, the category did not. That is the
part that worries me: seeing one edit stick is a fair reason to assume the other
one did too. The modal closes, the list refreshes, and there is no error
anywhere.

The server log for that request says `Unpermitted parameter: :category` and then
`Completed 200 OK`, which it has presumably been doing all along. Reading up on
why nothing failed, `action_on_unpermitted_parameters` defaults to `:log`
outside production, and can be set to `:raise` per environment. Setting it that
way in test would turn this kind of mismatch into a failing spec rather than a
log line nobody reads. The fix itself is to send `category_id` from the form,
which also removes the extra request described further down.

## Deleting a category would take every expense with it

`app/models/category.rb` is the file I added the name validations to for
FEATURE-001, and line 2 declares `has_many :expenses, dependent: :destroy`.
Nothing triggers it today because the categories controller has no destroy
action, so I left it alone. But the rule is already written, and whoever adds
category deletion inherits it. A year of Food expenses would disappear because
someone tidied up the category list.

Looking through the association options, `dependent: :restrict_with_error` seems
like the safer default here. It refuses the delete and gives the controller a
message to show instead.

## Configuration

Most of this came from PR #1, where I was going through the Compose setup to get
the environment running.

`config/initializers/cors.rb:10` allows every origin with every method,
including DELETE, and there is no authentication anywhere in the API. Locally
that is convenient and I understand why it is there. Deployed as is, though, it
looks like any page on any site could delete a user's expenses with a single
fetch. An allowlist read from an environment variable would fix it.

`docker-compose.yml:70` sets `VITE_API_URL`, and `frontend/src/services/api.ts:7`
hardcodes `http://localhost:3000/api` without ever reading it. The variable is
already plumbed through, so it only needs `import.meta.env.VITE_API_URL`. As it
stands the frontend build cannot be pointed at anything but a local backend.

The last one I only hit because of my own change. Testing the date validation
from BONUS-001, I went looking for which clock it was actually comparing
against, and `config.time_zone` is still commented out
(`config/application.rb:24`), so `Date.current` runs in UTC while the frontend
builds today from the browser. In Manila that is UTC+8, which means between
midnight and 8am local the browser's today is the server's tomorrow, and someone
recording an expense at 1am would be told the date is in the future. I left it
out of that PR because setting an application time zone changes behaviour across
the whole app and seemed to deserve its own change, but it is a gap in what I
shipped and I would rather flag it.

## Tests

When I started FEATURE-001 I went looking for how to run the frontend tests and
there is no way to. `frontend/package.json` has `dev`, `build` and `preview`, no
runner and no test files, so every frontend change in this repo including mine
was checked by clicking through the app. The future date handling in
`useExpenseForm` is plain logic with no rendering involved and would be three
short tests under Vitest.

The backend side had not been working either, which I found out by trying to use
it. `FactoryBot::Syntax::Methods` was never included in `rails_helper.rb`, so
`create` and `build` were undefined inside specs, and both factories were broken
on top of that: `expenses` referenced a `payer_name` column that is not in the
schema, and `categories` used a fixed name that hits the unique index the second
time it is called. So the factories had presumably never been run.

The whole suite was one request spec with one failing example, and that example
compared a string to the number the controller renders (`eq("150.5")`), so it
had never passed. A suite that is always red stops telling you anything, and
here it was hiding the fact that none of the setup worked. Fixed in PR #3, which
took it to 35 examples and 0 failures.

## Smaller things

- Saving an expense costs two requests. I was editing `createExpense`
  (`api.ts:88`) for FEATURE-001 and it fetches every category just to turn a
  name into an id, then posts. If nothing matches it sends the expense with no
  category at all. The form already has the ids from `useCategories`, so it
  could send `category_id` directly.
- Pagination happens in the browser. I opened `CalendarExpenseTable.tsx` while
  checking whether the month filter change in BUG-001 affected the table. Lines
  19-34 fetch every expense for the month and slice ten at a time, and the
  endpoint takes no limit or offset. Fine for one month, but a year view would
  pull the whole table over the wire.
- An expense saved for a different month disappears. I ran into this testing the
  date validation with older dates. `HistoryPage` refetches the selected month,
  so a July expense recorded while looking at August saves correctly and then
  shows up nowhere, with nothing to confirm it worked.
- `api.ts:29` exports `fetchExpenses`, which nothing imports. `HistoryPage`
  defines its own local function with the same name, which I confused for it at
  first.
- `:unprocessable_entity` is deprecated in favour of `:unprocessable_content`
  and warns on every rspec run.
- `db/seeds.rb:149` sets `created_at: current_date`. This is why BUG-001 was
  invisible when clicking through the app: the two columns always agree in seed
  data, so ordering by the wrong one still looks correct. It only showed up once
  I wrote a spec that set them to different values.
- `Gemfile.lock` pins Rails 7.2.3. Worth checking where 7.2 sits in the security
  support window before this goes near production.
