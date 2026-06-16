<cfscript>
// Lucee 7 ClaudeEngine temperature reproduction endpoint.
//
// Identical calling code for every engine; only the engine name varies (URL param).
// No `temperature` argument is ever passed to createAISession().
setting requestTimeout=120 showdebugoutput=false;
getPageContext().getResponse().setContentType( "text/plain" );

// --- Register the AI engines into Lucee's NATIVE server config ----------------
// The `ai` block is part of Lucee's native CFConfig schema, which the Ortus
// commandbox-cfconfig importer drops on import. So we inject it at runtime with
// configImport(). The admin password ("lucee-repro") is set via .cfconfig.json
// (which Ortus DOES support). apikey uses the {env:..} placeholder -> resolved
// at runtime on every read.
aiConfig = {
    "ai":{
        "claudeEngine":{
            "class":"lucee.runtime.ai.anthropic.ClaudeEngine",
            "custom":{
                "apikey":"{env:ANTHROPIC_API_KEY}",
                "model":"claude-opus-4-8",
                "max_tokens":1024
            }
        },
        "claudeEngineControl":{
            "class":"lucee.runtime.ai.anthropic.ClaudeEngine",
            "custom":{
                "apikey":"{env:ANTHROPIC_API_KEY}",
                "model":"claude-sonnet-4-6",
                "max_tokens":1024
            }
        },
        // Identical to claudeEngineControl (a model that works) plus a `timeout`
        // custom key. The engine forwards unconsumed custom keys straight into the
        // request body, so `timeout` reaches Anthropic and is rejected.
        "claudeEngineTimeout":{
            "class":"lucee.runtime.ai.anthropic.ClaudeEngine",
            "custom":{
                "apikey":"{env:ANTHROPIC_API_KEY}",
                "model":"claude-sonnet-4-6",
                "max_tokens":1024,
                "timeout":5000
            }
        }
    }
};
configImport( path=aiConfig, type="server", password="lucee-repro" );

// --- Run the reproduction -----------------------------------------------------
engineName = structKeyExists( url, "engine" ) ? url.engine : "claudeEngine";

result = {
    "engine"     : engineName,
    "outcome"    : "",
    "httpStatus" : "",
    "answer"     : "",
    "errorType"  : "",
    "errorCode"  : "",
    "message"    : "",
    "detail"     : ""
};

try {
    // NOTE: no temperature argument.
    aiSession = createAISession(
        name          = engineName,
        systemMessage = "Reply with the single word: pong."
    );
    answer = inquiryAISession( session = aiSession, question = "ping" );

    result.outcome    = "SUCCESS";
    result.httpStatus = 200;
    result.answer     = answer;
}
catch ( any e ) {
    result.outcome   = "ERROR";
    result.errorType = e.type ?: "";
    result.errorCode = e.errorCode ?: "";
    result.message   = e.message ?: "";
    result.detail    = e.detail ?: "";
    // Lucee's AIUtil embeds the upstream HTTP status in the message as "; status-code:NNN".
    status = reMatch( "status-code:\s*-?\d+", result.message );
    result.httpStatus = arrayLen( status ) ? trim( listLast( status[ 1 ], ":" ) ) : "(see message)";
}

writeOutput( "=== repro.cfm ===" & chr(10) );
writeOutput( "calling code (no temperature passed):" & chr(10) );
writeOutput( "  session = createAISession( name=""" & engineName & """, systemMessage=""Reply with the single word: pong."" )" & chr(10) );
writeOutput( "  answer  = inquiryAISession( session=session, question=""ping"" )" & chr(10) );
writeOutput( chr(10) );
writeOutput( serializeJSON( var=result, compact=false ) );
</cfscript>
