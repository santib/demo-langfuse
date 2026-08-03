# demo-langfuse

Demo Rails app for the Langfuse talk: [RubyLLM](https://rubyllm.com) chat persisted with ActiveRecord, traced with OpenTelemetry and exported to a local Langfuse.

## Setup

1. `cp .env.example .env` and fill in your RubyLLM provider key + Langfuse project keys (Settings → API Keys).
2. Run the app on a port other than Langfuse (which usually takes 3000):

```bash
PORT=3001 bin/dev
```

Visit http://localhost:3001 and start chatting.

## Observability

Every `chat.ask` is traced by `opentelemetry-instrumentation-ruby_llm` (with full message content) and exported via OTLP to `LANGFUSE_HOST/api/public/otel/v1/traces`:

- **Traces**: one per LLM call, with model, tokens, streaming, tool calls, input/output messages.
- **Sessions**: each chat maps to a Langfuse session (`langfuse.session.id` = `chat-<id>`).
- **Users**: each browser gets a `user-<hex>` identity (`langfuse.user.id`), stored on the chat. Use an incognito window to show a second user.
- **Environments**: `langfuse.environment` is set to the Rails env.
- **User feedback**: 👍/👎 under each answer posts a deterministic `user-feedback` score (BOOLEAN, 1/0) to the trace that produced it. The job stores the generation's `trace_id` on the message from an `after_message` callback — that callback runs inside the generation span, so no extra span is needed.

## Evaluation

Seed a dataset in Langfuse and run experiments against it:

```bash
bin/rails langfuse:seed_dataset
```

```bash
bin/rails "langfuse:experiment[baseline]"
```

The dataset (`math-tutor`) mixes math questions and off-topic ones. Each item's `expectedOutput` is `{ behavior, example }` — what the agent should do and a sample of a good answer, both for the judges to read. Its `metadata` carries what the code needs: `expected_answer` for the string match, `history` with the previous turns, `tool_results` with the recorded tool outputs, and `expected_tools`.

[`ExperimentRunner`](lib/experiment_runner.rb) opens one root span per item and stamps the `langfuse.experiment.*` attributes on it. In v4 that is all it takes: the OTLP ingestion builds the experiment from those attributes, so no REST call is involved (`POST /api/public/dataset-run-items` is deprecated). The experiment id is derived from the run name, so re-running a name updates the same experiment, and `item.root_observation_id` must be the span's own id or evaluators won't fire. The block it runs calls [`MathTutorAgent`](app/agents/math_tutor_agent.rb) — the very same agent the app serves — so the experiment measures production behaviour, not a copy of it. [`HistorySeeder`](lib/history_seeder.rb) replays the previous turns into the chat and [`ToolPlayback`](lib/tool_playback.rb) answers tool calls with the recorded outputs, so a run never hits the real tool. [`MathTutorScorer`](lib/math_tutor_scorer.rb) adds two code-side scores:

- `correct` — does the answer contain `metadata.expected_answer` (items that define one).
- `expected-tools` — did the agent call every tool the item expects.

Compare runs under Experiments (v4 replaced dataset runs with experiments).

For **LLM-as-a-Judge**, configure an evaluator in the Langfuse UI (Evaluations → LLM-as-a-Judge, e.g. correctness against `expected_output`) and target the dataset or live traces — no app code needed.
