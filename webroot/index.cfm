<!DOCTYPE html>
<html>
<head><title>Lucee 7 ClaudeEngine temperature repro</title></head>
<body>
<h1>Lucee 7 ClaudeEngine temperature repro</h1>
<p>Both links run the <strong>identical</strong> calling code (no <code>temperature</code> argument).
Only the configured model differs.</p>
<ul>
    <li><a href="repro.cfm?engine=claudeEngine">repro.cfm?engine=claudeEngine</a>
        &mdash; model <code>claude-opus-4-8</code> &rarr; HTTP 400 <em>"temperature is deprecated for this model"</em> (the bug)</li>
    <li><a href="repro.cfm?engine=claudeEngineControl">repro.cfm?engine=claudeEngineControl</a>
        &mdash; model <code>claude-sonnet-4-6</code> &rarr; 200 (control: temperature-accepting model)</li>
</ul>

<h2>A <code>timeout</code> custom key is forwarded into the request body</h2>
<p>Identical to <code>claudeEngineControl</code> (the model that returns 200) plus a
<code>timeout</code> custom key. The engine forwards unconsumed <code>custom</code> keys
straight into the outbound request, so <code>timeout</code> reaches Anthropic and is rejected.</p>
<ul>
    <li><a href="repro.cfm?engine=claudeEngineTimeout">repro.cfm?engine=claudeEngineTimeout</a>
        &mdash; model <code>claude-sonnet-4-6</code> + <code>timeout</code> custom key &rarr; HTTP 400</li>
</ul>
</body>
</html>
