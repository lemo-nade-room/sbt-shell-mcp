# Security and Request Validation

## Purpose

- Explain how request validation is composed in Swift MCP HTTP transports.
- Provide practical hardening steps for localhost and cloud deployments.
- Prevent common protocol and header-level security mistakes.

## When to Use

- Exposing MCP over HTTP(S).
- Customizing auth/origin/session validation.
- Defining pre-production security gates.

## Key Steps

- Start from `StandardValidationPipeline` defaults.
- Keep these validators unless a requirement demands change:
  - `OriginValidator`
  - `AcceptHeaderValidator`
  - `ContentTypeValidator`
  - `ProtocolVersionValidator`
  - `SessionValidator` (stateful only)
- Add custom auth validator for bearer/API-key if internet-facing.
- Deployment checks:
  - Invalid `Origin`/`Host` is rejected.
  - Missing/wrong `Content-Type` and `Accept` are rejected.
  - Unsupported protocol version returns `400`.
  - Stateful endpoints reject bad `Mcp-Session-Id`.

## Commands or Patterns

```swift
import Foundation
import MCP

struct BearerTokenValidator: HTTPRequestValidator {
    func validate(
        _ request: HTTPRequest,
        context: HTTPValidationContext
    ) -> HTTPResponse? {
        guard
            let expected = ProcessInfo.processInfo.environment["MCP_TOKEN"],
            request.header("Authorization") == "Bearer \(expected)"
        else {
            return .error(
                statusCode: 401,
                .invalidRequest("Missing or invalid bearer token"),
                sessionID: context.sessionID
            )
        }
        return nil
    }
}

let pipeline = StandardValidationPipeline(validators: [
    OriginValidator.localhost(port: 3001),
    AcceptHeaderValidator(mode: .sseRequired),
    ContentTypeValidator(),
    ProtocolVersionValidator(),
    SessionValidator(),
    BearerTokenValidator(),
])

let transport = StatefulHTTPServerTransport(validationPipeline: pipeline)
```

```bash
# Negative check example: wrong content type
curl -i http://localhost:3001/mcp -X POST \
  -H "Authorization: Bearer $MCP_TOKEN" \
  -H 'Content-Type: text/plain' \
  -H 'Accept: application/json' \
  --data 'not-json'
```

## Failure Modes

- Disabling origin protection for localhost deployments (DNS rebinding risk).
- Treating protocol version header as optional in strict interop environments.
- Forgetting auth validation when publishing public endpoints.
- Returning generic 500 instead of validation-specific status codes.

## Source Anchors

- /workspace/.tmp/swift-sdk/Sources/MCP/Base/Transports/HTTPServer/HTTPRequestValidation.swift
- /workspace/.tmp/swift-sdk/Sources/MCP/Base/Transports/HTTPServer/HTTPServerTypes.swift
