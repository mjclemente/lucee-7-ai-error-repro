# Lucee 7 ClaudeEngine — `temperature` sent when caller omits it

Lucee's native `ClaudeEngine` (`lucee.runtime.ai.anthropic.ClaudeEngine`) sends a
`temperature` field in the request body to Anthropic's Messages API **even when the
caller passes no `temperature`** to `createAISession()` and none is set in the engine
config. This makes it impossible to call any model that rejects `temperature` (e.g.
`claude-opus-4-8`), which returns HTTP 400 `invalid_request_error`.

## Versions

- **Lucee `7.0.4.34`** (latest stable). The `ClaudeEngine` class ships in **Lucee
  core** (`core/src/main/java/lucee/runtime/ai/anthropic/`) — there is no separate AI
  `.lex` extension, so the Lucee version is the engine version.
- CommandBox (embedded server) + Java 11.

## Prerequisites

- [CommandBox](https://www.ortussolutions.com/products/commandbox)
- An Anthropic API key in `ANTHROPIC_API_KEY`

## Run

The API key is read at runtime from the **server process** environment, so export it
**before** starting the server:

```bash
export ANTHROPIC_API_KEY=sk-ant-...your-key...
box server start
```

Then open <http://localhost:8599/> or hit the endpoint directly:

```bash
curl -s "http://localhost:8599/repro.cfm?engine=claudeEngine"
```

## What the repro does

`repro.cfm` registers two engines into Lucee's native config (see *How config works*
below), then runs **identical** calling code against whichever engine the `engine` URL
param names — **never passing a `temperature` argument**:

```cfml
aiSession = createAISession( name=engineName, systemMessage="Reply with the single word: pong." );
answer    = inquiryAISession( session=aiSession, question="ping" );
```

| Engine | Model | Custom keys | Result |
| --- | --- | --- | --- |
| `claudeEngine` | `claude-opus-4-8` | — | **HTTP 400** — temperature rejected |
| `claudeEngineControl` | `claude-sonnet-4-6` | — | **200** — same code works on a temperature-accepting model |
| `claudeEngineTimeout` | `claude-sonnet-4-6` | `timeout` | **HTTP 400** — `timeout` rejected as an unexpected field |

`claudeEngineControl` isolates the temperature issue: the only difference from
`claudeEngine` is the model, proving the failure comes from the forced `temperature`
field, not the calling code. `claudeEngineTimeout` isolates the second issue below: it is
identical to `claudeEngineControl` apart from a `timeout` custom key.

## Expected vs actual (`claudeEngine`)

**Expected:** `200` with answer `pong`.

**Actual:**

```json
{
  "outcome": "ERROR",
  "message": "`temperature` is deprecated for this model.; type:invalid_request_error; code:; status-code:400",
  "httpStatus": "400",
  "errorType": "application",
  "engine": "claudeEngine"
}
```

## Second issue: a `timeout` custom key is forwarded into the request body

Adding a `timeout` custom key to an otherwise-working engine causes a 400. The engine
does not consume `timeout`, and unconsumed `custom` keys are merged straight into the
outbound request body, so `timeout` is sent to Anthropic and rejected.

`claudeEngineTimeout` is identical to the passing `claudeEngineControl` apart from
`"timeout": 5000`, which isolates `timeout` as the cause.

**Actual (`claudeEngineTimeout`):**

```json
{
  "outcome": "ERROR",
  "message": "timeout: Extra inputs are not permitted; type:invalid_request_error; code:; status-code:400",
  "httpStatus": "400",
  "errorType": "application",
  "engine": "claudeEngineTimeout"
}
```

## How config works (the CFConfig gotcha)

The `ai` block is part of **Lucee's native CFConfig schema**, which the Ortus
`commandbox-cfconfig` importer silently drops — so putting `ai` in `.cfconfig.json` is a
no-op. Instead:

- `.cfconfig.json` sets only the Lucee **admin password** (`lucee-repro`) — which Ortus
  *does* support.
- `repro.cfm` injects the `ai` engines into Lucee's native **server** config at runtime
  via [`configImport()`](https://docs.lucee.org/reference/functions/configimport.html),
  authenticating with that admin password.
